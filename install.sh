#!/usr/bin/env bash
# Project InfinityX Desktop - installer for the dotfiles (Hyprland config, matugen, kitty,
# fuzzel, uwsm) and the shell. Interactive, idempotent, never deletes or overwrites without
# a timestamped backup. It first detects what you run now (distribution, desktop, display manager,
# an existing Hyprland setup, GPU, audio, network, ...) and adapts; ./install.sh --check prints that
# report and changes nothing. See docs/installation.md. Tested on CachyOS and on a clean Arch Linux install; other setups are untested.
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

DRY_RUN=0
ASSUME_YES=0
NO_PACKAGES=0
HOME_DIR="$HOME"
LAYOUTS=""
WITH_LAPTOP=0
WITH_FASTFETCH=0
WITH_YDOTOOL=0
WITH_PLYMOUTH=0
NO_FILEMANAGER=0
NO_PHONEHUB=0
CHECK=0
CONFIG_ONLY=0
NO_LOG=0
HYPR_MODE_OPT=""
ORIG_ARGS="$*"
# Google Sans Flex (OFL). The file name in the Google Fonts repository has changed before, so the
# addresses are tried in order; GOOGLE_SANS_FLEX_URL, when set, is tried first.
GOOGLE_SANS_FLEX_URLS=(
    "https://github.com/google/fonts/raw/main/ofl/googlesansflex/GoogleSansFlex%5BROND%2Copsz%2Cslnt%2Cwdth%2Cwght%5D.ttf"
    "https://github.com/end-4/google-sans-flex/raw/main/GoogleSansFlex-VariableFont_GRAD%2CROND%2Copsz%2Cslnt%2Cwdth%2Cwght.ttf"
)
if [ -n "${GOOGLE_SANS_FLEX_URL:-}" ]; then GOOGLE_SANS_FLEX_URLS=("$GOOGLE_SANS_FLEX_URL" "${GOOGLE_SANS_FLEX_URLS[@]}"); fi
MIN_HYPRLAND="0.57"

usage() {
    cat <<'USAGE'
Usage: ./install.sh [options]

  --dry-run            print every action, change nothing
  --yes, -y            do not prompt; take the default answer of every question
  --no-packages        skip everything that installs software: system packages, the
                       Python venv and the font download
  --prefix-home DIR    install into DIR instead of your home (used for testing)
  --layouts LIST       extra keyboard layouts, comma separated XKB codes (e.g. ro,de);
                       "us" is always the first layout
  --with-laptop        offer the laptop extras (default answer: yes)
  --with-fastfetch     offer the fastfetch config (default answer: yes)
  --with-ydotool       offer enabling the ydotool user service (default answer: yes)
  --with-plymouth      offer the Plymouth boot theme (default answer: yes; needs sudo)
  --no-filemanager     do not build and install the project's File Manager
  --no-phonehub        do not build and install Phone Hub (the KDE Connect fork)
  --check              detect this system and print what the installer would do about each
                       finding; changes nothing (exit status 3 on an unsupported system)
  --hypr-mode MODE     what to do with an existing Hyprland config without asking: profile
                       (side-by-side, the safe default), replace (move it to the backup), abort
  --config-only        do not refuse an unsupported distribution: copy only the configuration
                       files, install no packages (at your own risk)
  --no-log             do not write the log file ~/.local/state/infinityx-desktop/install-<time>.log
  --help, -h           this help

Optional stages are OFF by default. With --yes they only run if you also pass the
matching --with-* option. The File Manager and Phone Hub are part of the desktop: they are
built unless you answer no or pass the matching --no-* option.
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --yes|-y) ASSUME_YES=1 ;;
        --no-packages) NO_PACKAGES=1 ;;
        --prefix-home)
            [ $# -ge 2 ] || { echo "error: --prefix-home needs a directory" >&2; exit 2; }
            HOME_DIR="$2"; shift ;;
        --layouts)
            [ $# -ge 2 ] || { echo "error: --layouts needs a list" >&2; exit 2; }
            LAYOUTS="$2"; shift ;;
        --with-laptop) WITH_LAPTOP=1 ;;
        --with-fastfetch) WITH_FASTFETCH=1 ;;
        --with-ydotool) WITH_YDOTOOL=1 ;;
        --with-plymouth) WITH_PLYMOUTH=1 ;;
        --no-filemanager) NO_FILEMANAGER=1 ;;
        --no-phonehub) NO_PHONEHUB=1 ;;
        --check) CHECK=1 ;;
        --config-only) CONFIG_ONLY=1; NO_PACKAGES=1 ;;
        --no-log) NO_LOG=1 ;;
        --hypr-mode)
            [ $# -ge 2 ] || { echo "error: --hypr-mode needs profile, replace or abort" >&2; exit 2; }
            case "$2" in profile|replace|abort) HYPR_MODE_OPT="$2" ;; *) echo "error: --hypr-mode must be profile, replace or abort" >&2; exit 2 ;; esac
            shift ;;
        --help|-h) usage; exit 0 ;;
        *) echo "error: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

HOME_DIR="$(realpath -m -- "$HOME_DIR")"
REAL_HOME="$(realpath -m -- "$HOME")"

# shellcheck source=lib/common.sh
. "$REPO_DIR/lib/common.sh"
# shellcheck source=lib/detect.sh
. "$REPO_DIR/lib/detect.sh"
# shellcheck source=lib/adapt.sh
. "$REPO_DIR/lib/adapt.sh"

INSTALLED=()
SKIPPED=()
WARNINGS=()
TMP_FILES=()
HYPR_READY=0                 # 1 when HYPR_DST holds this project's config (installed now or earlier)
LOGGING=0
LOG_FILE=""
LOG_PID=""
SESSION_ENTRY_STATE="none"   # none | installed | pending
cleanup() {
    local f
    for f in "${TMP_FILES[@]:-}"; do
        if [ -n "$f" ]; then rm -f -- "$f"; fi
    done
    finish_logging
    return 0
}

# Full log of a real run: ~/.local/state/infinityx-desktop/install-<time>.log. It holds what the
# installer printed (no environment, no passwords: sudo reads them from the terminal, not from
# this output). Escape codes are removed and your home folder is replaced by "~".
setup_logging() {
    if [ "$NO_LOG" -eq 1 ] || [ "$DRY_RUN" -eq 1 ] || [ "$CHECK" -eq 1 ]; then return 0; fi
    LOG_FILE="$STATE_DIR/install-$(date +%Y%m%d-%H%M%S)-$$.log"
    mkdir -p -- "$STATE_DIR"
    : > "$LOG_FILE"
    chmod 600 -- "$LOG_FILE" 2>/dev/null || true
    {
        echo "Project InfinityX Desktop install log, $(date -Is)"
        echo "Arguments: $ORIG_ARGS"
        echo "Detection overrides in use: $(env | grep -c '^IXD_FAKE_' || true)"
        echo
        print_report
    } >> "$LOG_FILE" 2>&1
    exec 3>&1 4>&2
    exec > >(tee -a -- "$LOG_FILE") 2>&1
    LOG_PID=$!
    LOGGING=1
    info "Log file: $LOG_FILE"
}

finish_logging() {
    if [ "$LOGGING" -ne 1 ]; then return 0; fi
    LOGGING=0
    exec >&3 2>&4 3>&- 4>&-
    wait "$LOG_PID" 2>/dev/null || true
    local h1 h2
    h1=$(printf '%s' "$HOME_DIR" | sed 's/[][\.*^$|]/\\&/g')
    h2=$(printf '%s' "$REAL_HOME" | sed 's/[][\.*^$|]/\\&/g')
    sed -i -e 's/\x1b\[[0-9;]*m//g' -e "s|$h1|~|g" -e "s|$h2|~|g" "$LOG_FILE" 2>/dev/null || true
    echo "Log file: ${LOG_FILE/#$HOME_DIR/\~}"
}
trap cleanup EXIT

add_installed() { INSTALLED+=("$1"); }
add_skipped()   { SKIPPED+=("$1"); }
add_warning()   { WARNINGS+=("$1"); warn "$1"; }

# ---------------------------------------------------------------- preflight
preflight() {
    if [ "$(id -u)" -eq 0 ] && [ "$CHECK" -eq 0 ]; then
        die "do not run this installer as root. It asks for administrator rights only where needed."
    fi
    local need=(hypr config/matugen config/kitty config/fuzzel config/uwsm packages/required.txt
                packages/recommended.txt packages/optional.txt packages/aur.txt
                packages/python-requirements.txt lib/common.sh lib/detect.sh lib/adapt.sh
                extras/session/infinityx-session)
    local n
    for n in "${need[@]}"; do
        [ -e "$REPO_DIR/$n" ] || die "incomplete checkout: $REPO_DIR/$n is missing"
    done
    if [ "$CHECK" -eq 0 ] && { [ ! -d "$REPO_DIR/shell" ] || [ -z "$(find "$REPO_DIR/shell" -mindepth 1 ! -name README.md -print -quit)" ]; }; then
        err "the shell/ folder of this repository is empty."
        err "The shell is added to shell/ by the release build. Use a release archive, or copy the"
        err "shell sources into $REPO_DIR/shell and run the installer again. Nothing was changed."
        exit 1
    fi
    if [ "$DRY_RUN" -eq 0 ] && [ "$CHECK" -eq 0 ]; then mkdir -p -- "$HOME_DIR"; fi
    if [ -n "$LAYOUTS" ] && ! printf '%s' "$LAYOUTS" | grep -Eq '^[a-z]{2,10}(,[a-z]{2,10})*$'; then
        die "--layouts must look like: ro,de (lowercase XKB codes separated by commas)"
    fi
    load_manifest
}

# ---------------------------------------------------------------- package lists
parse_list() {
    # prints package names from a list file, one per line
    sed -e 's/[[:space:]]*#.*$//' -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' "$1" | grep -v '^$' || true
}

parse_groups() {
    # prints "group<TAB>package" lines; the group is the last "# ..." line before the package
    awk '/^[[:space:]]*#/{g=$0; sub(/^[[:space:]]*#[[:space:]]*/,"",g); next} /^[[:space:]]*$/{next} {sub(/[[:space:]]*#.*$/,""); print g "\t" $1}' "$1"
}

in_aur_list() { parse_list "$REPO_DIR/packages/aur.txt" | grep -Fxq -- "$1"; }

# ---------------------------------------------------------------- stage 1: system gate
stage_distro() {
    step "1. Distribution check"
    info "Detected: $D_OS_NAME ($D_OS_ID), family $D_FAMILY, init $D_INIT"
    if [ "$SUPPORTED" -eq 1 ]; then
        ok "pacman found: Arch-based system."
        case "$D_OS_ID" in
            cachyos|arch) ;;
            *) warn "only CachyOS and Arch Linux have been tested so far; $D_OS_ID is untested." ;;
        esac
        return 0
    fi
    if [ "$CONFIG_ONLY" -eq 1 ]; then
        add_warning "$UNSUPPORTED_REASON Continuing with configuration files only (--config-only); no packages are installed."
        return 0
    fi
    err "$UNSUPPORTED_REASON"
    err "Nothing was changed. If you know what you are doing, --config-only copies only the configuration files."
    exit 1
}

# ---------------------------------------------------------------- stage 2: packages
detect_helper() {
    if command -v yay >/dev/null 2>&1; then echo yay
    elif command -v paru >/dev/null 2>&1; then echo paru
    fi
}

# install_package_list <label> <file> [group-mode]
install_package_list() {
    local label=$1 file=$2 name
    local repo=() aur=() missing=() have=0 skipped_here=()
    while IFS= read -r name; do
        [ -n "$name" ] || continue
        if [ -n "${PKG_SKIP[$name]:-}" ]; then skipped_here+=("$name"); continue; fi
        if pacman -T "$name" >/dev/null 2>&1; then have=$((have + 1)); continue; fi
        if pacman -Si "$name" >/dev/null 2>&1; then repo+=("$name")
        elif in_aur_list "$name"; then aur+=("$name")
        else missing+=("$name"); fi
    done < <(parse_list "$file")
    info "$label: $have already installed, ${#repo[@]} from the repositories, ${#aur[@]} from the AUR, ${#missing[@]} unavailable, ${#skipped_here[@]} left out for this system."
    local sk
    for sk in "${skipped_here[@]:-}"; do
        [ -n "$sk" ] || continue
        note "left out: $sk  (${PKG_SKIP[$sk]})"
        add_skipped "package $sk (${PKG_SKIP[$sk]})"
    done
    if [ "${#missing[@]}" -gt 0 ]; then
        add_warning "not found in the repositories and not listed as AUR packages (skipped): ${missing[*]}"
    fi
    if [ "${#repo[@]}" -eq 0 ] && [ "${#aur[@]}" -eq 0 ]; then return 0; fi

    if [ "${#repo[@]}" -gt 0 ]; then
        info "Repository packages (this runs sudo through pacman):"
        show_cmd sudo pacman -S --needed -- "${repo[@]}"
        if [ "$DRY_RUN" -eq 1 ]; then
            dry "would ask: install these repository packages?"
        elif ask "Install these repository packages now?" y; then
            sudo pacman -S --needed -- "${repo[@]}" && add_installed "$label packages (repositories): ${repo[*]}" \
                || add_warning "pacman failed for $label packages; continue manually (see docs/installation.md)"
        else
            add_skipped "$label repository packages: ${repo[*]}"
        fi
    fi
    if [ "${#aur[@]}" -gt 0 ]; then
        local helper
        helper=$(detect_helper)
        if [ -z "$helper" ]; then
            add_warning "no AUR helper (yay or paru) found. These AUR packages were NOT installed: ${aur[*]}"
            note "Install a helper yourself, then run: yay -S --needed -- ${aur[*]}"
            add_skipped "$label AUR packages: ${aur[*]}"
        else
            info "AUR packages via $helper (it asks for sudo itself):"
            show_cmd "$helper" -S --needed -- "${aur[@]}"
            if [ "$DRY_RUN" -eq 1 ]; then
                dry "would ask: install these AUR packages?"
            elif ask "Build and install these AUR packages now?" y; then
                "$helper" -S --needed -- "${aur[@]}" && add_installed "$label packages (AUR): ${aur[*]}" \
                    || add_warning "$helper failed for some $label AUR packages; continue manually"
            else
                add_skipped "$label AUR packages: ${aur[*]}"
            fi
        fi
    fi
}

ask_adaptation_questions() {
    if [ "$Q_KEYRING" -eq 1 ]; then
        info "Keyring: you use KDE Wallet. The Hyprland config starts gnome-keyring-daemon, and running two"
        info "services for the secret service can lose or duplicate saved passwords, so gnome-keyring is not"
        info "installed unless you say yes. Without it, apps in the Hyprland session use KDE Wallet if it is running."
        if ask "Install gnome-keyring as well?" n; then adapt_apply_keyring_yes; Q_KEYRING=0; fi
    fi
    if [ "$Q_PIPEWIRE" -eq 1 ]; then
        info "Audio: you use PulseAudio. The shell's volume and media widgets need PipeWire. Replacing PulseAudio"
        info "with pipewire-pulse changes the sound server of ALL your sessions (pacman will ask to remove pulseaudio)."
        if ask "Install PipeWire (and replace PulseAudio)?" n; then adapt_apply_pipewire_yes; Q_PIPEWIRE=0; fi
    fi
}

stage_packages() {
    step "2. Packages"
    if [ "$NO_PACKAGES" -eq 1 ]; then
        info "Skipped (--no-packages or no pacman). Install the lists in packages/ yourself."
        add_skipped "packages, Python venv and fonts download (--no-packages)"
        return 0
    fi
    ask_adaptation_questions
    info "Required packages (the desktop does not work without them):"
    install_package_list "required" "$REPO_DIR/packages/required.txt"
    if [ "${#PKG_ADD[@]}" -gt 0 ]; then
        local why tmpadd
        for why in "${PKG_ADD_WHY[@]}"; do note "added for this system: $why"; done
        tmpadd=$(mktemp); TMP_FILES+=("$tmpadd")
        printf '%s\n' "${PKG_ADD[@]}" > "$tmpadd"
        install_package_list "system-specific" "$tmpadd"
    fi

    if ask "Install the recommended packages (look, settings pages, media tools)?" y; then
        install_package_list "recommended" "$REPO_DIR/packages/recommended.txt"
    else
        add_skipped "recommended packages"
    fi

    if [ "$ASSUME_YES" -eq 1 ]; then
        add_skipped "optional packages (interactive only)"
        return 0
    fi
    info "Optional packages, one feature per group:"
    local group name last="" names=()
    while IFS=$'\t' read -r group name; do
        if [ "$group" != "$last" ] && [ -n "$last" ]; then
            offer_optional_group "$last" "${names[@]}"
            names=()
        fi
        last=$group
        names+=("$name")
    done < <(parse_groups "$REPO_DIR/packages/optional.txt")
    if [ -n "$last" ]; then offer_optional_group "$last" "${names[@]}"; fi
    return 0
}

offer_optional_group() {
    local group=$1; shift
    case "$group" in
        Boot\ splash*) note "skipping '$group': use the Plymouth stage below"; return 0 ;;
    esac
    if ask "  Optional: $group ($*)?" n; then
        local tmp
        tmp=$(mktemp); TMP_FILES+=("$tmp")
        printf '%s\n' "$@" > "$tmp"
        install_package_list "optional ($group)" "$tmp"
    fi
}

# ---------------------------------------------------------------- stage 3: python venv
stage_venv() {
    step "3. Python virtual environment"
    local venv="$STATE_HOME/quickshell/.venv"
    if [ "$NO_PACKAGES" -eq 1 ]; then info "Skipped (--no-packages)."; return 0; fi
    if ! command -v uv >/dev/null 2>&1; then
        add_warning "uv is not installed, the Python venv was not created (install the 'uv' package, then re-run)."
        add_skipped "Python venv"
        return 0
    fi
    info "Path the shell expects (ILLOGICAL_IMPULSE_VIRTUAL_ENV in hypr/hyprland/env.lua): $venv"
    local req="$REPO_DIR/packages/python-requirements.txt"
    if [ -x "$venv/bin/python" ]; then
        info "A venv already exists there."
        local vdef=y
        case "$D_HYPR_STATE" in illogical-impulse|hyde|ml4w|omarchy|jakoolit|caelestia|other|handwritten)
            vdef=n; info "This venv may belong to your current setup (the same path is used by upstream illogical-impulse); adding packages to it is optional." ;;
        esac
        if ! ask "Update its packages from packages/python-requirements.txt?" "$vdef"; then
            add_skipped "Python venv update"; return 0
        fi
    else
        if ! ask "Create the venv with uv and install the Python packages (needs network)?" y; then
            add_skipped "Python venv"; return 0
        fi
        make_dir "$(dirname -- "$venv")"
        if [ "$DRY_RUN" -eq 1 ]; then
            show_cmd uv venv --python 3.12 "$venv"
        else
            uv venv --python 3.12 "$venv" || { add_warning "uv venv failed"; return 0; }
            manifest_add venv "$venv"
        fi
    fi
    show_cmd uv pip install --python "$venv/bin/python" -r "$req"
    if [ "$DRY_RUN" -eq 1 ]; then return 0; fi
    if uv pip install --python "$venv/bin/python" -r "$req"; then
        add_installed "Python venv: $venv"
        return 0
    fi
    warn "installing the whole list failed; trying package by package"
    local p failed=()
    while IFS= read -r p; do
        uv pip install --python "$venv/bin/python" "$p" || failed+=("$p")
    done < <(parse_list "$req")
    if [ "${#failed[@]}" -gt 0 ]; then
        add_warning "these Python packages failed to install: ${failed[*]} (pygobject needs the build packages from recommended.txt)"
    fi
    add_installed "Python venv: $venv (partial)"
}

# ---------------------------------------------------------------- stage 4: fonts
stage_fonts() {
    step "4. Fonts (Google Sans Flex)"
    if [ "$NO_PACKAGES" -eq 1 ]; then info "Skipped (--no-packages)."; return 0; fi
    local dir="$DATA_HOME/fonts/google-sans-flex" file
    file="$dir/GoogleSansFlex.ttf"
    if [ -e "$file" ]; then info "Already present: $file"; return 0; fi
    info "The shell's main font, Google Sans Flex, has no distribution package. It is licensed under the"
    info "SIL Open Font License 1.1 (OFL) and can be downloaded freely from the Google Fonts repository."
    info "URL: ${GOOGLE_SANS_FLEX_URLS[0]}"
    info "Destination: $file"
    if ! command -v curl >/dev/null 2>&1; then add_warning "curl missing, font not downloaded"; return 0; fi
    if ! ask "Download Google Sans Flex now?" y; then add_skipped "Google Sans Flex font"; return 0; fi
    if [ "$DRY_RUN" -eq 1 ]; then
        dry "curl -fL --proto '=https' -o <temp> <url>; copy to $file; fc-cache"
        return 0
    fi
    local tmp magic url got=0
    tmp=$(mktemp); TMP_FILES+=("$tmp")
    for url in "${GOOGLE_SANS_FLEX_URLS[@]}"; do
        if ! curl -fL --proto '=https' --tlsv1.2 -o "$tmp" -- "$url"; then
            note "not available: $url"
            continue
        fi
        magic=$(head -c 4 "$tmp" | od -An -tx1 | tr -d ' \n')
        case "$magic" in
            00010000|74727565|4f54544f) got=1; break ;;
            *) note "not a font file: $url" ;;
        esac
    done
    if [ "$got" -eq 0 ]; then
        add_warning "font download failed. Get Google Sans Flex from https://fonts.google.com/specimen/Google+Sans+Flex and put the .ttf in $dir"
        add_skipped "Google Sans Flex font"
        return 0
    fi
    chmod 644 -- "$tmp"
    place_file "$tmp" "$file"
    if command -v fc-cache >/dev/null 2>&1; then fc-cache -f "$dir" >/dev/null 2>&1 || true; fi
    add_installed "font: Google Sans Flex (OFL) -> $file"
}

# ---------------------------------------------------------------- stage 5: configs
hypr_policy() {
    # user-owned and generated files are never overwritten once they exist
    case "$1" in
        README.md) echo skip ;;
        custom/*|hyprland/colors.lua|hyprlock/colors.conf|hyprland/shellOverrides/main.lua) echo keep ;;
        *) echo always ;;
    esac
}
kitty_policy()  { case "$1" in infinityx-opacity.conf) echo keep ;; *) echo always ;; esac; }
fuzzel_policy() { case "$1" in fuzzel_theme.ini) echo keep ;; *) echo always ;; esac; }

install_hypr() {
    local dst="$HYPR_DST" marker
    marker="$dst/.infinityx-desktop"
    if [ -e "$dst" ] || [ -L "$dst" ]; then
        if [ -f "$marker" ]; then
            info "Updating the Hyprland config installed earlier (changed files are backed up)."
        else
            info "An existing $dst was found and will be moved to the backup folder first."
            backup_item "$dst"
        fi
    fi
    make_dir "$dst"
    place_tree "$REPO_DIR/hypr" "$dst" hypr_policy
    # the scripts must stay executable
    local f
    if [ "$DRY_RUN" -eq 0 ]; then
        for f in "$dst"/hyprland/scripts/*.sh "$dst"/hyprland/scripts/ai/*.sh "$dst"/hyprlock/*.sh "$dst"/custom/scripts/*.sh; do
            [ -f "$f" ] && chmod +x -- "$f"
        done
    fi
    place_content "$marker" "Installed by Project InfinityX Desktop install.sh. Do not remove: it tells the installer this folder is its own."
    make_dir "$STATE_HOME/quickshell/user/generated"
    HYPR_READY=1
    add_installed "Hyprland config -> $dst"
}

# In profile mode the files shared with your own desktop (kitty, fuzzel, the uwsm environment) are not
# replaced by default when they already exist.
shared_default() {
    # shared_default <path> -> y or n
    if [ "$HYPR_MODE" = profile ] && { [ -e "$1" ] || [ -L "$1" ]; }; then echo n; else echo y; fi
}

stage_configs() {
    step "5. Configuration files"
    info "Existing files are backed up to: $BACKUP_DIR"
    if [ "$HYPR_MODE" = profile ]; then
        info "Profile mode: the Hyprland config goes to $HYPR_DST; $CONFIG_HOME/hypr is not modified."
    fi
    if ask "Install the Hyprland config to $HYPR_DST ?" y; then install_hypr; else add_skipped "Hyprland config"; fi
    if ask "Install the matugen config and templates to $CONFIG_HOME/matugen ?" "$(shared_default "$CONFIG_HOME/matugen/config.toml")"; then
        place_tree "$REPO_DIR/config/matugen" "$CONFIG_HOME/matugen"
        add_installed "matugen config -> $CONFIG_HOME/matugen"
    else add_skipped "matugen config"; fi
    if ask "Install the kitty config to $CONFIG_HOME/kitty ?" "$(shared_default "$CONFIG_HOME/kitty/kitty.conf")"; then
        place_tree "$REPO_DIR/config/kitty" "$CONFIG_HOME/kitty" kitty_policy
        add_installed "kitty config -> $CONFIG_HOME/kitty"
    else add_skipped "kitty config"; fi
    if ask "Install the fuzzel config to $CONFIG_HOME/fuzzel ?" "$(shared_default "$CONFIG_HOME/fuzzel/fuzzel.ini")"; then
        place_tree "$REPO_DIR/config/fuzzel" "$CONFIG_HOME/fuzzel" fuzzel_policy
        add_installed "fuzzel config -> $CONFIG_HOME/fuzzel"
    else add_skipped "fuzzel config"; fi
    if [ "$HYPR_MODE" = profile ]; then
        # The environment file of the profile: read by infinityx-session, so other sessions are not affected.
        if [ "$D_INIT" != systemd ]; then info "Not using uwsm on this system: the environment is still applied by infinityx-session."; fi
        place_file "$REPO_DIR/config/uwsm/env" "$HYPR_DST/session-env"
        add_installed "session environment -> $HYPR_DST/session-env (your own uwsm env is not touched)"
    elif [ "$D_INIT" != systemd ]; then
        add_skipped "uwsm env (this system does not use systemd/uwsm; set the cursor and Qt variables in your own session start)"
    elif ask "Install the session environment file $CONFIG_HOME/uwsm/env ?" "$(shared_default "$CONFIG_HOME/uwsm/env")"; then
        place_tree "$REPO_DIR/config/uwsm" "$CONFIG_HOME/uwsm"
        add_installed "uwsm env -> $CONFIG_HOME/uwsm/env"
    else add_skipped "uwsm env"; fi
}

# ---------------------------------------------------------------- stage 6: shell
stage_shell() {
    step "6. The shell"
    local dst="$CONFIG_HOME/quickshell/infinityx"
    info "Source: $REPO_DIR/shell  ->  $dst"
    if ! ask "Install the shell?" y; then add_skipped "shell"; return 0; fi
    place_dir "$REPO_DIR/shell" "$dst"
    add_installed "shell -> $dst"
    install_launchers "$dst"
}

# Menu entries for the Settings app and the update page, so launchers and "open with" lists find them
install_launchers() {
    local shell_dir=$1 entry
    place_file "$REPO_DIR/extras/icons/infinityx.svg" "$DATA_HOME/icons/hicolor/scalable/apps/infinityx.svg"
    for entry in infinityx-settings infinityx-software-update; do
        place_content "$DATA_HOME/applications/$entry.desktop" \
            "$(sed "s|@SHELL_DIR@|$shell_dir|g" "$REPO_DIR/extras/launchers/$entry.desktop")"
    done
    add_installed "menu entries: InfinityX Settings, Software Update"
}

# ---------------------------------------------------------------- stage 9: the project's applications
# They run last: everything else is already in place if a long build is interrupted.
# Both are separate repositories with an Arch package recipe (packaging/arch). They are built from
# source with makepkg and installed as normal pacman packages, so pacman can update or remove them.
APPS_RAW="${IXD_APPS_RAW:-https://raw.githubusercontent.com}"

apps_possible() {
    if [ "$NO_PACKAGES" -eq 1 ] || [ "$D_PACMAN" != 1 ]; then
        info "Skipped (--no-packages or no pacman)."; return 1
    fi
    if [ "$HOME_DIR" != "$REAL_HOME" ]; then
        info "Test install into another home: system packages are not built."; return 1
    fi
    return 0
}

# build_app <label> <package> <owner/repository> <recipe file>...
build_app() {
    local label=$1 pkg=$2 repo=$3; shift 3
    local dir="${XDG_CACHE_HOME:-$REAL_HOME/.cache}/infinityx-desktop/build/$pkg" f args=(-si --needed)
    [ "$ASSUME_YES" -eq 1 ] && args+=(--noconfirm)
    case "$dir" in *\ *) add_warning "$label: the cache folder path contains a space, which its build cannot handle ($dir)"; return 1 ;; esac
    info "Recipe: $APPS_RAW/$repo/main/packaging/arch/  ->  $dir"
    show_cmd makepkg "${args[@]}"
    if [ "$DRY_RUN" -eq 1 ]; then return 0; fi
    local need=() tool
    for tool in git curl makepkg fakeroot gcc; do command -v "$tool" >/dev/null 2>&1 || need+=("$tool"); done
    if [ "${#need[@]}" -gt 0 ]; then
        info "Build tools missing (${need[*]}): they come with the base-devel group, git and curl."
        show_cmd sudo pacman -S --needed base-devel git curl
        if ! ask "Install them now?" y || ! sudo pacman -S --needed base-devel git curl; then
            add_warning "$label was not built: the build tools are missing"
            return 1
        fi
    fi
    mkdir -p -- "$dir"
    for f in "$@"; do
        if ! curl -fsSL --proto '=https' --tlsv1.2 -o "$dir/$f" -- "$APPS_RAW/$repo/main/packaging/arch/$f"; then
            add_warning "$label: could not download $f from $APPS_RAW/$repo"
            return 1
        fi
    done
    if (cd "$dir" && makepkg "${args[@]}"); then
        manifest_add system "package $pkg was installed; remove it with: sudo pacman -R $pkg"
        add_installed "$label (package $pkg, built with makepkg)"
        return 0
    fi
    add_warning "$label: the build or the installation failed. Retry by hand: cd $dir && makepkg -si"
    return 1
}

stage_filemanager() {
    step "9a. File Manager (built from source)"
    if [ "$NO_FILEMANAGER" -eq 1 ]; then add_skipped "File Manager (--no-filemanager)"; return 0; fi
    if ! apps_possible; then add_skipped "File Manager"; return 0; fi
    info "The project's own file manager: tabs, split view, a Dropzone and the Open/Save dialogs."
    info "It is compiled on this machine (a few minutes, about 2 GB of free memory) and installed as"
    info "the pacman package 'infinityx-filemanager'. Your current file manager stays installed."
    if pacman -Qq infinityx-filemanager >/dev/null 2>&1; then
        if ! ask "It is already installed. Rebuild it to get the latest version?" n; then
            add_skipped "File Manager (already installed)"; return 0
        fi
    elif ! ask "Build and install the File Manager?" y; then
        add_skipped "File Manager"; return 0
    fi
    build_app "File Manager" infinityx-filemanager Necta14/Project-InfinityX-Desktop-FileManager PKGBUILD || return 0
    if [ "$DRY_RUN" -eq 1 ] || ! command -v xdg-mime >/dev/null 2>&1; then return 0; fi
    if ask "Open folders with the File Manager by default?" y; then
        backup_item "$CONFIG_HOME/mimeapps.list"
        if xdg-mime default org.infinityx.filemanager.desktop inode/directory; then
            manifest_add decision default-file-manager "org.infinityx.filemanager.desktop (set with xdg-mime; your previous mimeapps.list is in the backup)"
            add_installed "default file manager: File Manager"
        else
            add_warning "xdg-mime could not set the default file manager"
        fi
    fi
}

stage_phonehub() {
    step "9b. Phone Hub (built from source)"
    if [ "$NO_PHONEHUB" -eq 1 ]; then add_skipped "Phone Hub (--no-phonehub)"; return 0; fi
    if ! apps_possible; then add_skipped "Phone Hub"; return 0; fi
    info "Phone Hub is a fork of KDE Connect: notifications, files, phone apps in windows, the phone as a"
    info "second screen. It is compiled on this machine (10 minutes or more) and installed as the pacman"
    info "package 'phonehub'. The phone needs the Phone Hub app; see the README of the repository:"
    info "https://github.com/Necta14/Project-InfinityX-Desktop-PhoneHub"
    local def=y
    if pacman -Qq phonehub >/dev/null 2>&1; then
        if ! ask "It is already installed. Rebuild it to get the latest version?" n; then
            add_skipped "Phone Hub (already installed)"; return 0
        fi
    else
        if pacman -Qq kdeconnect >/dev/null 2>&1; then
            info "KDE Connect is installed. The 'phonehub' package replaces it (pacman asks before removing it);"
            info "your pairings are kept. Answer no to keep KDE Connect as it is."
            def=n
        fi
        if ! ask "Build and install Phone Hub?" "$def"; then add_skipped "Phone Hub"; return 0; fi
    fi
    build_app "Phone Hub" phonehub Necta14/Project-InfinityX-Desktop-PhoneHub PKGBUILD phonehub.install || return 0
}

# ---------------------------------------------------------------- stage 7: keyboard layouts
# the layout and laptop stages write into the Hyprland config; never into a folder that is not ours
hypr_target_ready() {
    if [ "$HYPR_READY" -eq 1 ] || [ -f "$HYPR_DST/.infinityx-desktop" ]; then return 0; fi
    return 1
}

stage_layouts() {
    step "7. Keyboard layouts"
    if ! hypr_target_ready; then
        info "The Hyprland config was not installed, so $HYPR_DST is not changed."
        add_skipped "keyboard layouts (Hyprland config not installed)"
        return 0
    fi
    info "The default layout is 'us'. Layouts are written to $HYPR_DST/custom/general.lua"
    info "and switched with Super+Space."
    local list="" detected="$D_KEYBOARD" ans=""
    if [ -n "$LAYOUTS" ]; then
        # explicit --layouts: "us" first, then the extras
        list="us,$(printf '%s' "$LAYOUTS" | tr ',' '\n' | grep -vx us | paste -sd, - || true)"
    elif [ -n "$detected" ]; then
        info "Detected on this system: $detected (the first one is the default)."
        if [ "$ASSUME_YES" -eq 1 ]; then
            list=$detected
            info "Using the detected layouts (--yes)."
        else
            printf 'Keyboard layouts, comma separated, first = default [Enter = %s, - = only us]: ' "$detected"
            read -r ans || ans=""
            ans=$(printf '%s' "$ans" | tr -d ' ')
            case "$ans" in
                "") list=$detected ;;
                -) list=us ;;
                *) list=$ans ;;
            esac
        fi
    elif [ "$ASSUME_YES" -eq 0 ]; then
        printf 'Extra layouts (XKB codes separated by commas, e.g. ro,de; empty = only us): '
        read -r ans || ans=""
        ans=$(printf '%s' "$ans" | tr -d ' ')
        if [ -n "$ans" ]; then list="us,$(printf '%s' "$ans" | tr ',' '\n' | grep -vx us | paste -sd, - || true)"; fi
    fi
    list=${list%,}
    if [ -n "$list" ] && ! printf '%s' "$list" | grep -Eq '^[a-z]{2,10}(,[a-z]{2,10})*$'; then
        add_warning "invalid layout list '$list' ignored (use e.g. ro,de)"
        list=""
    fi
    if [ -z "$list" ] || [ "$list" = us ]; then add_skipped "keyboard layouts (only us)"; return 0; fi
    LAYOUTS=$list
    local block
    block=$(printf 'hl.config({\n    input = {\n        kb_layout = "%s",\n        kb_options = "grp:win_space_toggle",\n    },\n})' "$list")
    set_block "$HYPR_DST/custom/general.lua" "keyboard layouts" "$block"
    add_installed "keyboard layouts: $list (Super+Space toggles)"
    manifest_add decision keyboard-layouts "$list"
}

# ---------------------------------------------------------------- stage 8: optional
stage_laptop() {
    step "8a. Laptop extras (optional)"
    if ! hypr_target_ready; then
        info "The Hyprland config was not installed, so $HYPR_DST is not changed."
        add_skipped "laptop extras (Hyprland config not installed)"
        return 0
    fi
    local def=n
    if [ "$WITH_LAPTOP" -eq 1 ] || [ "$D_CHASSIS" = laptop ]; then def=y; fi
    if [ "$LAPTOP_ASK" -eq 0 ]; then
        info "No battery found: this is a desktop PC, the question is skipped (use --with-laptop to be asked)."
        add_skipped "laptop extras (desktop PC)"
        return 0
    fi
    info "Adds a Do Not Disturb key bind and lid-switch handling (see extras/laptop/README.md)."
    if ! ask "Install the laptop extras?" "$def"; then add_skipped "laptop extras"; return 0; fi
    local dst="$HYPR_DST/custom"
    place_file "$REPO_DIR/extras/laptop/laptop.lua" "$dst/laptop.lua"
    place_file "$REPO_DIR/extras/laptop/lid.sh" "$dst/scripts/lid.sh"
    if [ "$DRY_RUN" -eq 0 ]; then chmod +x -- "$dst/scripts/lid.sh"; fi
    set_block "$dst/keybinds.lua" "laptop extras" 'require("custom.laptop")'
    add_installed "laptop extras -> $dst/laptop.lua"
}

stage_fastfetch() {
    step "8b. fastfetch config (optional)"
    local def=n; [ "$WITH_FASTFETCH" -eq 1 ] && def=y
    if ! ask "Install the fastfetch config to $CONFIG_HOME/fastfetch ?" "$def"; then add_skipped "fastfetch config"; return 0; fi
    local f
    while IFS= read -r -d '' f; do
        case "${f##*/}" in README.md) continue ;; esac
        place_file "$f" "$CONFIG_HOME/fastfetch/${f#"$REPO_DIR/fastfetch/"}"
    done < <(find "$REPO_DIR/fastfetch" -type f -print0 | LC_ALL=C sort -z)
    add_installed "fastfetch config -> $CONFIG_HOME/fastfetch"
    command -v fastfetch >/dev/null 2>&1 || add_warning "the fastfetch package is not installed (it is in packages/optional.txt)"
}

stage_ydotool() {
    step "8c. ydotool user service (optional)"
    local def=n; [ "$WITH_YDOTOOL" -eq 1 ] && def=y
    info "Needed by the on-screen keyboard. Enables the ydotool user service of the 'ydotool' package."
    if ! ask "Enable ydotool.service for your user?" "$def"; then add_skipped "ydotool service"; return 0; fi
    if [ "$D_INIT" != systemd ]; then
        add_warning "this system does not use systemd: ydotool.service was not enabled. Start ydotoold with your init system or from the Hyprland autostart."
        add_skipped "ydotool service (no systemd)"
        return 0
    fi
    if [ "$HOME_DIR" != "$REAL_HOME" ]; then
        info "Test install into another home: not touching your real user services."
        add_skipped "ydotool service (test prefix)"
        return 0
    fi
    show_cmd systemctl --user enable --now ydotool.service
    if [ "$DRY_RUN" -eq 1 ]; then return 0; fi
    if ! command -v systemctl >/dev/null 2>&1 || ! systemctl --user cat ydotool.service >/dev/null 2>&1; then
        add_warning "ydotool.service not found: install the 'ydotool' package first"
        add_skipped "ydotool service"
        return 0
    fi
    if systemctl --user enable --now ydotool.service; then
        manifest_add service ydotool.service
        add_installed "systemd user service: ydotool.service (may need /dev/uinput access, see docs)"
    else
        add_warning "could not enable ydotool.service"
    fi
}

stage_plymouth() {
    step "8d. Plymouth boot theme (optional, OFF by default)"
    local def=n; [ "$WITH_PLYMOUTH" -eq 1 ] && def=y
    info "WARNING: this step changes the initramfs and needs a kernel command line change;"
    info "         it needs administrator rights. Read plymouth/README.md first."
    if ! ask "Install the Plymouth boot theme?" "$def"; then add_skipped "Plymouth boot theme"; return 0; fi
    local frames="$REPO_DIR/plymouth/frames"
    if [ -z "$(find "$frames" -maxdepth 1 -name '*.png' -print -quit 2>/dev/null)" ]; then
        add_warning "Plymouth step skipped: the animation frames folder ($frames) is absent or has no PNG files. The frames belong to the Project Infinity X ROM and are only included if their owners allow it."
        add_skipped "Plymouth boot theme (no frames)"
        return 0
    fi
    if ! command -v plymouth-set-default-theme >/dev/null 2>&1; then
        add_warning "Plymouth step skipped: the 'plymouth' package is not installed"
        add_skipped "Plymouth boot theme (plymouth missing)"
        return 0
    fi
    if [ "$HOME_DIR" != "$REAL_HOME" ]; then
        info "Test install into another home: not touching system files."
        add_skipped "Plymouth boot theme (test prefix)"
        return 0
    fi
    local theme=/usr/share/plymouth/themes/infinityx
    info "Commands that will run (each uses sudo):"
    show_cmd sudo install -d "$theme"
    show_cmd sudo cp -- "$REPO_DIR/plymouth/infinityx.plymouth" "$REPO_DIR/plymouth/infinityx.script" "$theme/"
    show_cmd sudo cp -- "$frames"/*.png "$theme/"
    show_cmd sudo plymouth-set-default-theme -R infinityx
    if [ "$DRY_RUN" -eq 1 ]; then return 0; fi
    if ! grep -qE '^HOOKS=.*plymouth' /etc/mkinitcpio.conf 2>/dev/null; then
        add_warning "the 'plymouth' hook is not in HOOKS of /etc/mkinitcpio.conf; add it before 'encrypt'/'filesystems' by hand, then run 'sudo mkinitcpio -P'"
    fi
    if ! ask "Run these commands now?" n; then add_skipped "Plymouth boot theme (declined)"; return 0; fi
    sudo install -d "$theme"
    sudo cp -- "$REPO_DIR/plymouth/infinityx.plymouth" "$REPO_DIR/plymouth/infinityx.script" "$theme/"
    sudo cp -- "$frames"/*.png "$theme/"
    sudo plymouth-set-default-theme -R infinityx
    manifest_add system "plymouth theme installed in $theme; revert with: sudo plymouth-set-default-theme -R <old theme> and remove $theme"
    if ! grep -qw splash /proc/cmdline; then
        add_warning "'splash' is not on the kernel command line. Add 'quiet splash' in your bootloader configuration yourself (the installer does not edit it)."
    fi
    add_installed "Plymouth boot theme -> $theme"
}

# ---------------------------------------------------------------- final checks and summary
check_hyprland_version() {
    local v
    command -v Hyprland >/dev/null 2>&1 || return 0
    v=$(Hyprland --version 2>/dev/null | grep -Eo '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n1 || true)
    [ -n "$v" ] || return 0
    if [ "$(printf '%s\n%s\n' "$MIN_HYPRLAND" "$v" | sort -V | head -n1)" != "$MIN_HYPRLAND" ]; then
        add_warning "Hyprland $v is older than $MIN_HYPRLAND; the Lua config needs $MIN_HYPRLAND or newer."
    fi
}

print_list() {
    local title=$1; shift
    printf '\n%s%s%s\n' "$C_BOLD" "$title" "$C_OFF"
    if [ "$#" -eq 0 ]; then echo "  (none)"; return 0; fi
    local x; for x in "$@"; do printf '  - %s\n' "$x"; done
}

SESSION_SYS_DIR="${IXD_ROOT}/usr/share/wayland-sessions"
SESSION_DESKTOP_NAME="infinityx.desktop"

# ---------------------------------------------------------------- the question about an existing config
choose_hypr_mode() {
    case "$HYPR_MODE" in
        blocked)
            err "~/.config/hypr currently points to the Project InfinityX profile (a session is running, or it did not restore)."
            err "Log out of that session, or run: infinityx-session --restore   then run the installer again. Nothing was changed."
            exit 1 ;;
        abort)
            info "Aborted by --hypr-mode abort. Nothing was changed."
            exit 0 ;;
        ask)
            step "Existing Hyprland configuration"
            info "Found in $CONFIG_HOME/hypr: $D_HYPR_STATE ($D_HYPR_FORMAT). It will not be touched unless you choose b."
            ask_choice "How should the new configuration be installed?" a \
                "a:side-by-side profile in $PROFILE_DIR with its own session entry \"Project InfinityX\" (safest)" \
                "b:replace: move $CONFIG_HOME/hypr to the backup folder and install there" \
                "c:abort, change nothing"
            case "$CHOICE" in
                a) HYPR_MODE=profile ;;
                b) HYPR_MODE=replace ;;
                *) info "Aborted. Nothing was changed."; exit 0 ;;
            esac ;;
    esac
    adapt_set_dst
}

record_decisions() {
    manifest_add decision hypr-mode "$HYPR_MODE"
    manifest_add decision hypr-config "$HYPR_DST"
    manifest_add decision detected-state "distro=$D_OS_ID desktop=$D_RUNNING dm=$D_DM hypr-before=$D_HYPR_STATE init=$D_INIT"
}

# ---------------------------------------------------------------- stage 6b: session entry (profile mode)
desktop_exec_ok() {
    # only plain paths are written into the .desktop file (no quoting rules to get wrong)
    case "$1" in *[\\\"\`\$%]*) return 1 ;; esac
    return 0
}

stage_session() {
    if [ "$HYPR_MODE" != profile ]; then return 0; fi
    step "6b. Session entry (side-by-side profile)"
    local launcher="$HOME_DIR/.local/bin/infinityx-session" desk="$STATE_DIR/$SESSION_DESKTOP_NAME"
    local target="$SESSION_SYS_DIR/$SESSION_DESKTOP_NAME" content exec_line
    info "The launcher points $CONFIG_HOME/hypr at the profile while the session runs and restores your"
    info "own configuration when it ends. It is a plain script you can read: $launcher"
    place_file "$REPO_DIR/extras/session/infinityx-session" "$launcher"
    if [ "$DRY_RUN" -eq 0 ]; then chmod +x -- "$launcher"; fi
    add_installed "session launcher -> $launcher"
    if ! desktop_exec_ok "$launcher"; then
        add_warning "the launcher path contains a character that cannot be written safely into a session file; no session entry was generated. Start the session from a text console with: $launcher"
        SESSION_ENTRY_STATE=none
        return 0
    fi
    exec_line=$launcher
    case "$exec_line" in *" "*) exec_line="\"$exec_line\"" ;; esac
    content=$(printf '[Desktop Entry]\nName=Project InfinityX\nComment=Project InfinityX Desktop (Hyprland with its own configuration)\nExec=%s\nType=Application\nDesktopNames=Hyprland' "$exec_line")
    place_content "$desk" "$content"
    local cmd=(sudo install -Dm644 -- "$desk" "$target")
    if [ -f "$target" ] && cmp -s -- "$desk" "$target"; then
        info "The session entry is already installed: $target"
        SESSION_ENTRY_STATE=installed
        return 0
    fi
    info "The login screen can only list sessions from a system folder, so installing the entry needs"
    info "administrator rights. The exact command (the installer never runs sudo without asking):"
    show_cmd "${cmd[@]}"
    SESSION_ENTRY_STATE=pending
    if [ "$DRY_RUN" -eq 1 ]; then dry "would ask: run this command now?"; return 0; fi
    if [ "$HOME_DIR" != "$REAL_HOME" ]; then
        info "Test install into another home: not touching system files."
        return 0
    fi
    if [ "$ASSUME_YES" -eq 1 ]; then
        info "--yes: sudo is not run for you. Run the command above when you want the entry in your login screen."
        add_skipped "session entry in $SESSION_SYS_DIR (run the sudo command shown above)"
        return 0
    fi
    if ask "Run this command now?" y; then
        if "${cmd[@]}"; then
            manifest_add sysfile "$target" "$(sha_of "$target")"
            SESSION_ENTRY_STATE=installed
            add_installed "session entry -> $target (uninstall.sh asks before removing it)"
        else
            add_warning "the sudo command failed; run it yourself: sudo install -Dm644 -- \"$desk\" \"$target\""
        fi
    else
        add_skipped "session entry in $SESSION_SYS_DIR (run the sudo command shown above)"
    fi
}

summary() {
    step "Summary"
    if [ "$DRY_RUN" -eq 1 ]; then info "DRY RUN: nothing was changed. The lists below show what would happen."; fi
    print_list "Installed:" "${INSTALLED[@]}"
    print_list "Skipped:" "${SKIPPED[@]}"
    print_list "Warnings:" "${WARNINGS[@]}"
    printf '\nFiles written: %d, unchanged: %d, kept (yours): %d, backed up: %d\n' \
        "$COUNT_PLACED" "$COUNT_UNCHANGED" "$COUNT_KEPT" "$COUNT_BACKED"
    if [ "$BACKUP_USED" -eq 1 ]; then
        echo "Backups: $BACKUP_DIR"
    else
        echo "Backups: none were needed."
    fi
    echo "Manifest: $MANIFEST"
    printf '\nHow to start:\n'
    local entry
    entry=$(session_entry_name)
    case "$HYPR_MODE" in
        profile)
            if [ "$SESSION_ENTRY_STATE" = pending ]; then
                echo "  0. The login-screen entry is not installed yet. Run once:"
                echo "       sudo install -Dm644 -- \"$STATE_DIR/$SESSION_DESKTOP_NAME\" \"$SESSION_SYS_DIR/$SESSION_DESKTOP_NAME\""
                echo "     Until then, from a text console: $HOME_DIR/.local/bin/infinityx-session"
            fi
            echo "  1. Log out. Your own desktop and your own ~/.config/hypr are untouched."
            echo "  - Pick the session: $(dm_pick_text "$D_DM" "$entry")"
            echo "  - If a session ever ends abnormally and your ~/.config/hypr looks wrong: infinityx-session --restore" ;;
        *)
            echo "  1. Log out. $(dm_pick_text "$D_DM" "$entry")"
            echo "     From a text console: $(session_start_command)" ;;
    esac
    cat <<NEXT
  2. Log in. The shell starts with the session. Set a wallpaper first (Super+Ctrl+T) so the
     colours are generated, then open Settings (Super+I).
  3. To undo: ./uninstall.sh (restores the backups listed above).
Documentation: docs/installation.md, first-test checklist: docs/testing.md
NEXT
    if [ "$HOME_DIR" != "$REAL_HOME" ]; then echo "(Installed into the test home $HOME_DIR, not your real home.)"; fi
}

main() {
    preflight
    detect_all "$HOME_DIR"
    adapt_plan
    if [ "$CHECK" -eq 1 ]; then
        info "Project InfinityX Desktop installer: --check (this report changes nothing)"
        info "Target home: $HOME_DIR    Repository: $REPO_DIR"
        print_report
        if [ "$SUPPORTED" -eq 0 ] && [ "$CONFIG_ONLY" -eq 0 ]; then exit 3; fi
        exit 0
    fi
    info "Project InfinityX Desktop installer"
    info "Target home: $HOME_DIR    Repository: $REPO_DIR"
    if [ "$DRY_RUN" -eq 1 ]; then info "DRY RUN: nothing will be changed."; fi
    info "Tested on CachyOS and on a clean Arch Linux install; other setups are untested."
    print_report
    if [ "$SUPPORTED" -eq 0 ] && [ "$CONFIG_ONLY" -eq 0 ]; then
        err "$UNSUPPORTED_REASON"
        err "Nothing was changed. (--config-only copies only the configuration files, without packages.)"
        exit 1
    fi
    choose_hypr_mode
    if [ "$DRY_RUN" -eq 0 ]; then
        make_dir "$STATE_DIR"
        manifest_add run "$RUN_ID" "$(date -Is)"
        record_decisions
        setup_logging
    fi
    stage_distro
    stage_packages
    stage_venv
    stage_fonts
    stage_configs
    stage_shell
    stage_session
    stage_layouts
    stage_laptop
    stage_fastfetch
    stage_ydotool
    stage_plymouth
    stage_filemanager
    stage_phonehub
    check_hyprland_version
    summary
}

main
