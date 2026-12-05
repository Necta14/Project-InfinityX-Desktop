#!/usr/bin/env bash
# Detection helpers for install.sh. Source it, do not run it.
#
# Everything in here only READS: files under /etc, /usr/share, /sys, the user's home, `pacman -Qq`
# and (for the keyboard) `localectl status`. Nothing is created, changed or started.
#
# Testing hooks. Every value can be forced through an environment variable, so a report can be
# produced for a system that does not exist:
#   IXD_ROOT               prefix for every absolute system path (/etc, /usr, /sys); default empty
#   IXD_FAKE_CMDS          space separated command names that "exist"; when set, nothing else does
#   IXD_FAKE_PKGS          space separated installed package names; when set, pacman is not asked
#   IXD_FAKE_DISTRO        os-release ID (IXD_FAKE_DISTRO_LIKE for ID_LIKE, IXD_FAKE_DISTRO_NAME for the name)
#   IXD_FAKE_PACMAN        1 or 0
#   IXD_FAKE_INIT          systemd | openrc | runit | s6 | dinit | unknown
#   IXD_FAKE_DESKTOPS      installed desktops, e.g. "plasma gnome"
#   IXD_FAKE_DESKTOP       running desktop (plasma, gnome, hyprland, ... or none)
#   IXD_FAKE_SESSION_TYPE  wayland | x11 | tty
#   IXD_FAKE_DM            sddm | gdm | lightdm | greetd | ly | none
#   IXD_FAKE_HYPR_STATE    none | ours | switched | illogical-impulse | hyde | ml4w | omarchy | jakoolit |
#                          caelestia | other | handwritten
#   IXD_FAKE_CONFLICTS     space separated, e.g. "waybar dunst"
#   IXD_FAKE_AUR_HELPER    yay | paru | none
#   IXD_FAKE_GPU           space separated: intel amd nvidia
#   IXD_FAKE_CHASSIS       laptop | desktop
#   IXD_FAKE_HIDPI         yes | no | unknown
#   IXD_FAKE_SHELL         fish | zsh | bash | ...
#   IXD_FAKE_TERMINALS     space separated
#   IXD_FAKE_POLKIT        space separated agent package names, or empty
#   IXD_FAKE_PORTALS       space separated, e.g. "hyprland gtk kde"
#   IXD_FAKE_AUDIO         pipewire | pipewire-partial | pulseaudio | none
#   IXD_FAKE_NETWORK       space separated managers that are enabled: networkmanager iwd systemd-networkd connman
#   IXD_FAKE_BLUETOOTH     active | installed | none
#   IXD_FAKE_KEYBOARD      comma separated XKB layouts, e.g. us,ro
#   IXD_FAKE_KEYRINGS      space separated: gnome-keyring kwallet
#   IXD_FAKE_NVIDIA_MODESET  yes | no | unknown
#
# detect_all <home> fills the D_* variables below.

# shellcheck disable=SC2034  # the D_* variables are read by the scripts that source this file

IXD_ROOT="${IXD_ROOT:-}"
_IXD_PKGS=""

# Distributions that are Arch-based and use pacman. Anything else with ID_LIKE=arch is accepted too.
IXD_ARCH_IDS="arch cachyos endeavouros manjaro garuda artix arcolinux archcraft blackarch rebornos parabola steamos bluestar crystal archbang mabox"

# ---------------------------------------------------------------- tiny helpers
ixd_fake() {
    # ixd_fake NAME: print the value and succeed when NAME is set (even to an empty string)
    [ -n "${!1+x}" ] || return 1
    printf '%s' "${!1}"
}

ixd_cmd() {
    if [ -n "${IXD_FAKE_CMDS+x}" ]; then
        case " $IXD_FAKE_CMDS " in *" $1 "*) return 0 ;; esac
        return 1
    fi
    command -v "$1" >/dev/null 2>&1
}

ixd_load_packages() {
    if [ -n "${IXD_FAKE_PKGS+x}" ]; then
        # shellcheck disable=SC2086  # word splitting of the list is the point
        _IXD_PKGS=$(printf '%s\n' $IXD_FAKE_PKGS)
    elif ixd_cmd pacman; then
        _IXD_PKGS=$(pacman -Qq 2>/dev/null || true)
    else
        _IXD_PKGS=""
    fi
}

ixd_pkg() {
    case $'\n'"$_IXD_PKGS"$'\n' in *$'\n'"$1"$'\n'*) return 0 ;; esac
    return 1
}

# ixd_pkgs_present a b c -> prints the ones that are installed, space separated
ixd_pkgs_present() {
    local p out=""
    for p in "$@"; do
        if ixd_pkg "$p"; then out+="$p "; fi
    done
    printf '%s' "${out% }"
}

ixd_word_in() { case " $2 " in *" $1 "*) return 0 ;; esac; return 1; }

ixd_uniq_words() {
    local w out=""
    for w in "$@"; do
        if ! ixd_word_in "$w" "$out"; then out+="$w "; fi
    done
    printf '%s' "${out% }"
}

# ixd_service_enabled <name> : is the service enabled (systemd wants-symlink, OpenRC, runit, dinit)?
ixd_service_enabled() {
    local n=$1 r=$IXD_ROOT d
    for d in multi-user.target.wants graphical.target.wants network-online.target.wants bluetooth.target.wants sysinit.target.wants; do
        if [ -e "$r/etc/systemd/system/$d/$n.service" ] || [ -L "$r/etc/systemd/system/$d/$n.service" ]; then return 0; fi
    done
    for d in "$r/etc/runlevels/default/$n" "$r/etc/runit/runsvdir/default/$n" "$r/etc/dinit.d/boot.d/$n"; do
        if [ -e "$d" ] || [ -L "$d" ]; then return 0; fi
    done
    return 1
}

# ---------------------------------------------------------------- distribution, init
detect_os() {
    # prints: id|id_like|pretty_name
    local id="unknown" like="" name="" f
    if ixd_fake IXD_FAKE_DISTRO >/dev/null; then
        id=$(ixd_fake IXD_FAKE_DISTRO)
        like=$(ixd_fake IXD_FAKE_DISTRO_LIKE || true)
        name=$(ixd_fake IXD_FAKE_DISTRO_NAME || true)
        printf '%s|%s|%s' "$id" "$like" "${name:-$id}"
        return 0
    fi
    for f in "$IXD_ROOT/etc/os-release" "$IXD_ROOT/usr/lib/os-release"; do
        if [ -r "$f" ]; then
            id=$(. "$f"; printf '%s' "${ID:-unknown}")
            like=$(. "$f"; printf '%s' "${ID_LIKE:-}")
            name=$(. "$f"; printf '%s' "${PRETTY_NAME:-${NAME:-$id}}")
            break
        fi
    done
    printf '%s|%s|%s' "$id" "$like" "${name:-$id}"
}

# detect_family <id> <like>: arch | other
detect_family() {
    local id=$1 like=$2 l
    if ixd_word_in "$id" "$IXD_ARCH_IDS"; then echo arch; return 0; fi
    for l in $like; do
        if [ "$l" = arch ]; then echo arch; return 0; fi
    done
    echo other
}

detect_pacman() {
    local v
    if v=$(ixd_fake IXD_FAKE_PACMAN); then
        if [ "$v" = 1 ]; then echo 1; else echo 0; fi
        return 0
    fi
    if ixd_cmd pacman; then echo 1; else echo 0; fi
}

detect_init() {
    ixd_fake IXD_FAKE_INIT && return 0
    local r=$IXD_ROOT
    if [ -d "$r/run/systemd/system" ]; then printf 'systemd'
    elif [ -d "$r/run/openrc" ] || [ -d "$r/etc/runlevels" ]; then printf 'openrc'
    elif [ -d "$r/run/runit" ] || [ -d "$r/etc/runit" ]; then printf 'runit'
    elif [ -d "$r/run/s6" ] || [ -d "$r/etc/s6" ]; then printf 's6'
    elif [ -d "$r/etc/dinit.d" ]; then printf 'dinit'
    else printf 'unknown'
    fi
}

# ---------------------------------------------------------------- desktops, session, display manager
# ixd_norm_de <token>: canonical desktop name, or other:<token>
ixd_norm_de() {
    local t
    t=$(printf '%s' "$1" | tr 'A-Z' 'a-z')
    case "$t" in
        *plasma*|kde|kde-plasma) echo plasma ;;
        gnome*) echo gnome ;;
        hyprland*) echo hyprland ;;
        sway*) echo sway ;;
        niri*) echo niri ;;
        cosmic*) echo cosmic ;;
        xfce*) echo xfce ;;
        x-cinnamon|cinnamon*) echo cinnamon ;;
        mate*) echo mate ;;
        lxqt*) echo lxqt ;;
        budgie*) echo budgie ;;
        i3*) echo i3 ;;
        '') echo "" ;;
        *) echo "other:$t" ;;
    esac
}

detect_desktops_installed() {
    ixd_fake IXD_FAKE_DESKTOPS && return 0
    local f b d out=()
    for f in "$IXD_ROOT"/usr/share/wayland-sessions/*.desktop "$IXD_ROOT"/usr/share/xsessions/*.desktop; do
        [ -e "$f" ] || continue
        b=${f##*/}; b=${b%.desktop}
        d=$(ixd_norm_de "$b")
        case "$d" in ''|other:*) continue ;; esac
        out+=("$d")
    done
    local pair
    for pair in plasma-desktop:plasma plasma-workspace:plasma gnome-shell:gnome hyprland:hyprland sway:sway niri:niri \
                cosmic-session:cosmic xfce4-session:xfce cinnamon:cinnamon mate-session-manager:mate \
                lxqt-session:lxqt budgie-desktop:budgie i3-wm:i3; do
        if ixd_pkg "${pair%%:*}"; then out+=("${pair##*:}"); fi
    done
    ixd_uniq_words "${out[@]:-}"
}

# the raw session entry names, for the report
detect_session_entries() {
    local f b out=""
    for f in "$IXD_ROOT"/usr/share/wayland-sessions/*.desktop; do
        [ -e "$f" ] || continue
        b=${f##*/}; out+="${b%.desktop} "
    done
    printf '%s' "${out% }"
}

detect_desktop_running() {
    ixd_fake IXD_FAKE_DESKTOP && return 0
    local tok d first=""
    local IFS=:
    for tok in ${XDG_CURRENT_DESKTOP:-} ${XDG_SESSION_DESKTOP:-} ${DESKTOP_SESSION:-}; do
        [ -n "$tok" ] || continue
        d=$(ixd_norm_de "$tok")
        case "$d" in
            '') continue ;;
            other:*) [ -n "$first" ] || first=$d ;;
            *) printf '%s' "$d"; return 0 ;;
        esac
    done
    if [ -n "$first" ]; then printf '%s' "$first"; else printf 'none'; fi
}

detect_session_type() {
    ixd_fake IXD_FAKE_SESSION_TYPE && return 0
    printf '%s' "${XDG_SESSION_TYPE:-unknown}"
}

detect_dm() {
    ixd_fake IXD_FAKE_DM && return 0
    local link="$IXD_ROOT/etc/systemd/system/display-manager.service" t d
    if [ -L "$link" ]; then
        t=$(readlink -- "$link" 2>/dev/null || true)
        t=${t##*/}; t=${t%.service}; t=${t%%@*}
        case "$t" in
            sddm|gdm|lightdm|greetd|ly|lxdm|slim|xdm|cosmic-greeter) printf '%s' "$t" ;;
            plasma-login*|plasmalogin*) printf 'plasma-login-manager' ;;
            '') printf 'unknown' ;;
            *) printf '%s' "$t" ;;
        esac
        return 0
    fi
    # other init systems: look for an enabled service with a well-known name
    for d in sddm gdm lightdm greetd ly lxdm; do
        if ixd_service_enabled "$d"; then printf '%s' "$d"; return 0; fi
    done
    printf 'none'
}

# ---------------------------------------------------------------- existing Hyprland setup
# detect_hypr_state <home>
detect_hypr_state() {
    ixd_fake IXD_FAKE_HYPR_STATE && return 0
    local home=$1 cfg="$1/.config/hypr" prof="$1/.config/hypr-infinityx" tgt
    if [ -L "$cfg" ]; then
        tgt=$(readlink -f -- "$cfg" 2>/dev/null || true)
        if [ -n "$tgt" ] && [ "$tgt" = "$(readlink -m -- "$prof")" ]; then printf 'switched'; return 0; fi
    fi
    if [ ! -e "$cfg" ] && [ ! -L "$cfg" ]; then printf 'none'; return 0; fi
    if [ -f "$cfg/.infinityx-desktop" ]; then printf 'ours'; return 0; fi
    # Other dotfiles sets. Only markers that are specific to each project are used.
    if [ -e "$home/.config/caelestia" ] || [ -e "$home/.config/quickshell/caelestia" ]; then printf 'caelestia'; return 0; fi
    if [ -e "$home/.config/hyde" ] || [ -e "$home/.local/share/hyde" ]; then printf 'hyde'; return 0; fi
    if [ -e "$home/.config/ml4w" ] || [ -e "$home/.mydotfiles" ]; then printf 'ml4w'; return 0; fi
    if [ -e "$home/.local/share/omarchy" ] || [ -e "$home/.config/omarchy" ]; then printf 'omarchy'; return 0; fi
    if [ -d "$cfg/UserConfigs" ]; then printf 'jakoolit'; return 0; fi
    # Upstream end-4 / illogical-impulse: its config folder, its Quickshell config, or its layout
    # (hypr/hyprland/ and hypr/custom/ side by side).
    if [ -e "$home/.config/illogical-impulse" ] || [ -d "$home/.config/quickshell/ii" ] \
       || { [ -d "$cfg/hyprland" ] && [ -d "$cfg/custom" ]; }; then
        printf 'illogical-impulse'; return 0
    fi
    # Anything else: a small hand-written config (files plus at most a scripts folder), or a larger set.
    local d n=0
    for d in "$cfg"/*/; do
        [ -d "$d" ] || continue
        case "${d%/}" in */scripts|*/themes) continue ;; esac
        n=$((n + 1))
    done
    if [ "$n" -eq 0 ]; then printf 'handwritten'; else printf 'other'; fi
}

# detect_hypr_format <home>: lua | conf | both | none
detect_hypr_format() {
    local cfg="$1/.config/hypr" l=0 c=0
    [ -f "$cfg/hyprland.lua" ] && l=1
    [ -f "$cfg/hyprland.conf" ] && c=1
    if [ "$l" -eq 1 ] && [ "$c" -eq 1 ]; then echo both
    elif [ "$l" -eq 1 ]; then echo lua
    elif [ "$c" -eq 1 ]; then echo conf
    else echo none; fi
}

# detect_profile_state <home>: ours | foreign | none  (the side-by-side folder ~/.config/hypr-infinityx)
detect_profile_state() {
    local p="$1/.config/hypr-infinityx"
    if [ ! -e "$p" ] && [ ! -L "$p" ]; then echo none
    elif [ -f "$p/.infinityx-desktop" ]; then echo ours
    else echo foreign; fi
}

# detect_conflicts <home>: other bars, shells and notification daemons started by the existing
# Hyprland config (uncommented exec lines) or enabled as user services. Space separated.
detect_conflicts() {
    ixd_fake IXD_FAKE_CONFLICTS && return 0
    local home=$1 cfg="$1/.config/hypr/" lines="" out="" t u w names
    if [ -d "$cfg" ] && [ ! -f "$cfg/.infinityx-desktop" ]; then
        lines=$(grep -rIhE --include='*.conf' --include='*.lua' -e '(exec-once|exec|exec_cmd|exec_once|spawn)' -- "$cfg" 2>/dev/null \
                | grep -vE '^[[:space:]]*(#|--)' || true)
    fi
    if [ -n "$lines" ]; then
        for t in waybar ags eww swaync dunst mako hyprpanel nwg-panel; do
            if printf '%s\n' "$lines" | grep -Eq "(^|[^[:alnum:]_-])$t([^[:alnum:]_-]|\$)"; then out+="$t "; fi
        done
        names=$(printf '%s\n' "$lines" | grep -v infinityx \
                | sed -nE 's/.*(qs|quickshell)[[:space:]]+(-c|--config)[[:space:]]+"?([[:alnum:]_.-]+)"?.*/\3/p' | sort -u | paste -sd, - || true)
        if [ -n "$names" ]; then out+="quickshell:$names "; fi
    fi
    for w in "$home"/.config/systemd/user/*.wants; do
        [ -d "$w" ] || continue
        for u in waybar swaync dunst mako hyprpanel ags eww; do
            if [ -e "$w/$u.service" ] || [ -L "$w/$u.service" ]; then out+="$u(service) "; fi
        done
    done
    ixd_uniq_words $out
}

# ---------------------------------------------------------------- software and hardware
detect_aur_helper() {
    ixd_fake IXD_FAKE_AUR_HELPER && return 0
    if ixd_cmd yay; then printf 'yay'
    elif ixd_cmd paru; then printf 'paru'
    else printf 'none'; fi
}

detect_gpus() {
    ixd_fake IXD_FAKE_GPU && return 0
    local v id out=""
    for v in "$IXD_ROOT"/sys/class/drm/card[0-9]*/device/vendor; do
        [ -r "$v" ] || continue
        id=$(cat -- "$v" 2>/dev/null || true)
        case "$id" in
            0x8086) out+="intel " ;;
            0x1002) out+="amd " ;;
            0x10de) out+="nvidia " ;;
            0x1af4|0x15ad|0x1234) out+="virtual " ;;
            *) out+="other " ;;
        esac
    done
    ixd_uniq_words $out
}

detect_nvidia_modeset() {
    ixd_fake IXD_FAKE_NVIDIA_MODESET && return 0
    local f="$IXD_ROOT/sys/module/nvidia_drm/parameters/modeset" c="$IXD_ROOT/proc/cmdline"
    if [ -r "$f" ]; then
        case "$(cat -- "$f" 2>/dev/null)" in Y|y|1) echo yes ;; *) echo no ;; esac
        return 0
    fi
    if [ -r "$c" ] && grep -qE 'nvidia[-_]drm\.modeset=1' "$c" 2>/dev/null; then echo yes; return 0; fi
    echo unknown
}

detect_chassis() {
    ixd_fake IXD_FAKE_CHASSIS && return 0
    local t d
    for t in "$IXD_ROOT"/sys/class/power_supply/*/type; do
        [ -r "$t" ] || continue
        [ "$(cat -- "$t" 2>/dev/null)" = Battery ] || continue
        d=${t%/type}
        # batteries of mice and headsets have scope=Device; they do not make the machine a laptop
        if [ -r "$d/scope" ] && [ "$(cat -- "$d/scope" 2>/dev/null)" = Device ]; then continue; fi
        printf 'laptop'; return 0
    done
    printf 'desktop'
}

# HiDPI hint: only from the preferred (first listed) mode of a connected output; "unknown" otherwise.
detect_hidpi() {
    ixd_fake IXD_FAKE_HIDPI && return 0
    local s dir m w
    for s in "$IXD_ROOT"/sys/class/drm/card[0-9]*-*/status; do
        [ -r "$s" ] || continue
        [ "$(cat -- "$s" 2>/dev/null)" = connected ] || continue
        dir=${s%/status}
        [ -r "$dir/modes" ] || continue
        m=$(head -n1 -- "$dir/modes" 2>/dev/null || true)
        w=${m%%x*}
        case "$w" in ''|*[!0-9]*) continue ;; esac
        if [ "$w" -ge 2560 ]; then printf 'yes (%s)' "$m"; return 0; fi
        printf 'no'; return 0
    done
    printf 'unknown'
}

detect_login_shell() {
    ixd_fake IXD_FAKE_SHELL && return 0
    local s=""
    if ixd_cmd getent; then s=$(getent passwd "$(id -un)" 2>/dev/null | cut -d: -f7 || true); fi
    [ -n "$s" ] || s=${SHELL:-}
    if [ -n "$s" ]; then printf '%s' "${s##*/}"; else printf 'unknown'; fi
}

detect_terminals() {
    ixd_fake IXD_FAKE_TERMINALS && return 0
    local t out=""
    for t in kitty foot alacritty wezterm ghostty konsole gnome-terminal kgx ptyxis xfce4-terminal tilix terminator xterm; do
        if ixd_cmd "$t"; then out+="$t "; fi
    done
    printf '%s' "${out% }"
}

detect_polkit_agents() {
    ixd_fake IXD_FAKE_POLKIT && return 0
    ixd_pkgs_present polkit-kde-agent polkit-gnome hyprpolkitagent lxqt-policykit mate-polkit xfce-polkit
}

detect_portals() {
    ixd_fake IXD_FAKE_PORTALS && return 0
    local p out=""
    for p in hyprland kde gtk gnome wlr cosmic lxqt; do
        if ixd_pkg "xdg-desktop-portal-$p"; then out+="$p "; fi
    done
    printf '%s' "${out% }"
}

detect_audio() {
    ixd_fake IXD_FAKE_AUDIO && return 0
    if ixd_pkg pulseaudio; then printf 'pulseaudio'
    elif ixd_pkg pipewire-pulse && ixd_pkg wireplumber; then printf 'pipewire'
    elif ixd_pkg pipewire || ixd_pkg pipewire-pulse; then printf 'pipewire-partial'
    else printf 'none'; fi
}

# enabled network managers (service enabled), space separated; "none" if no known one is enabled
detect_network() {
    ixd_fake IXD_FAKE_NETWORK && return 0
    local out="" n
    if ixd_service_enabled NetworkManager; then out+="networkmanager "; fi
    if ixd_service_enabled iwd; then out+="iwd "; fi
    if ixd_service_enabled systemd-networkd; then out+="systemd-networkd "; fi
    if ixd_service_enabled connman; then out+="connman "; fi
    if ixd_service_enabled dhcpcd; then out+="dhcpcd "; fi
    n=${out% }
    printf '%s' "${n:-none}"
}

detect_bluetooth() {
    ixd_fake IXD_FAKE_BLUETOOTH && return 0
    if ! ixd_pkg bluez; then printf 'none'
    elif ixd_service_enabled bluetooth; then printf 'active'
    else printf 'installed'; fi
}

# ixd_repo_has <pkg>: is it available from the configured repositories? (read-only `pacman -Si`)
# In a faked system IXD_FAKE_REPO (space separated) decides; without it everything is "available".
ixd_repo_has() {
    if [ -n "${IXD_FAKE_REPO+x}" ]; then ixd_word_in "$1" "$IXD_FAKE_REPO"; return; fi
    if [ -n "${IXD_FAKE_PKGS+x}" ]; then return 0; fi
    ixd_cmd pacman && pacman -Si -- "$1" >/dev/null 2>&1
}

detect_keyrings() {
    ixd_fake IXD_FAKE_KEYRINGS && return 0
    local out=""
    if ixd_pkg gnome-keyring; then out+="gnome-keyring "; fi
    if ixd_pkg kwallet-pam || ixd_pkg kwalletmanager || ixd_pkg ksecretd; then out+="kwallet "; fi
    printf '%s' "${out% }"
}

# ixd_norm_layouts "us,ro+std, de(nodeadkeys)" -> "us,ro,de"
ixd_norm_layouts() {
    local item out="" l
    local IFS=,
    for item in $1; do
        l=$(printf '%s' "$item" | tr -d ' ' | sed -E 's/[+(].*$//' | tr 'A-Z' 'a-z')
        printf '%s' "$l" | grep -Eq '^[a-z]{2,10}$' || continue
        case ",$out," in *",$l,"*) continue ;; esac
        out+="${out:+,}$l"
    done
    printf '%s' "$out"
}

# detect_keyboard <home> <running desktop>: XKB layouts currently configured, comma separated, or empty
detect_keyboard() {
    if ixd_fake IXD_FAKE_KEYBOARD; then return 0; fi
    local home=$1 de=$2 raw="" f
    f="$home/.config/kxkbrc"
    if [ "$de" = plasma ] && [ -r "$f" ]; then
        raw=$(sed -nE 's/^LayoutList=(.*)$/\1/p' "$f" 2>/dev/null | head -n1 || true)
    fi
    if [ -z "$raw" ] && [ "$de" = gnome ] && ixd_cmd gsettings; then
        raw=$(timeout 3 gsettings get org.gnome.desktop.input-sources sources 2>/dev/null \
              | grep -oE "'xkb', '[^']+'" | sed -E "s/'xkb', '([^']+)'/\1/" | paste -sd, - || true)
    fi
    if [ -z "$raw" ] && ixd_cmd localectl; then
        raw=$(timeout 3 localectl status 2>/dev/null | sed -nE 's/^[[:space:]]*X11 Layout:[[:space:]]*(.*)$/\1/p' | head -n1 || true)
        case "$raw" in n/a) raw="" ;; esac
    fi
    if [ -z "$raw" ] && [ -r "$IXD_ROOT/etc/X11/xorg.conf.d/00-keyboard.conf" ]; then
        raw=$(sed -nE 's/^[[:space:]]*Option[[:space:]]+"XkbLayout"[[:space:]]+"([^"]*)".*$/\1/p' \
              "$IXD_ROOT/etc/X11/xorg.conf.d/00-keyboard.conf" | head -n1 || true)
    fi
    ixd_norm_layouts "$raw"
}

# ---------------------------------------------------------------- everything at once
# detect_all <home>
detect_all() {
    local home=$1 os
    ixd_load_packages
    os=$(detect_os)
    D_OS_ID=${os%%|*}
    os=${os#*|}
    D_OS_LIKE=${os%%|*}
    D_OS_NAME=${os#*|}
    D_FAMILY=$(detect_family "$D_OS_ID" "$D_OS_LIKE")
    D_PACMAN=$(detect_pacman)
    D_INIT=$(detect_init)
    D_DESKTOPS=$(detect_desktops_installed)
    D_SESSIONS=$(detect_session_entries)
    D_RUNNING=$(detect_desktop_running)
    D_SESSION_TYPE=$(detect_session_type)
    D_DM=$(detect_dm)
    D_HYPR_STATE=$(detect_hypr_state "$home")
    D_HYPR_FORMAT=$(detect_hypr_format "$home")
    D_HYPR_IS_LINK=0
    [ -L "$home/.config/hypr" ] && D_HYPR_IS_LINK=1
    D_HYPR_LINK_TARGET=""
    if [ "$D_HYPR_IS_LINK" -eq 1 ]; then D_HYPR_LINK_TARGET=$(readlink -- "$home/.config/hypr" 2>/dev/null || true); fi
    D_PROFILE_STATE=$(detect_profile_state "$home")
    D_QS_INFINITYX=0
    [ -e "$home/.config/quickshell/infinityx" ] && D_QS_INFINITYX=1
    D_CONFLICTS=$(detect_conflicts "$home")
    D_AUR_HELPER=$(detect_aur_helper)
    D_GPUS=$(detect_gpus)
    D_NVIDIA_MODESET=unknown
    if ixd_word_in nvidia "$D_GPUS"; then D_NVIDIA_MODESET=$(detect_nvidia_modeset); fi
    D_CHASSIS=$(detect_chassis)
    D_HIDPI=$(detect_hidpi)
    D_LOGIN_SHELL=$(detect_login_shell)
    D_TERMINALS=$(detect_terminals)
    D_POLKIT=$(detect_polkit_agents)
    D_PORTALS=$(detect_portals)
    D_PORTAL_BASE=0
    ixd_pkg xdg-desktop-portal && D_PORTAL_BASE=1
    D_AUDIO=$(detect_audio)
    D_NETWORK=$(detect_network)
    D_NM_INSTALLED=0
    ixd_pkg networkmanager && D_NM_INSTALLED=1
    D_BLUETOOTH=$(detect_bluetooth)
    D_KEYRINGS=$(detect_keyrings)
    D_KEYBOARD=$(detect_keyboard "$home" "$D_RUNNING")
    D_HYPRLAND_PKG=0
    ixd_pkg hyprland && D_HYPRLAND_PKG=1
    D_UWSM_PKG=0
    ixd_pkg uwsm && D_UWSM_PKG=1
    D_HAS_PLASMA=0
    if ixd_word_in plasma "$D_DESKTOPS" || [ "$D_RUNNING" = plasma ]; then D_HAS_PLASMA=1; fi
    D_HAS_GNOME=0
    if ixd_word_in gnome "$D_DESKTOPS" || [ "$D_RUNNING" = gnome ]; then D_HAS_GNOME=1; fi
    return 0
}
