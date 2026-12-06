#!/usr/bin/env bash
# Adaptation rules and the --check report for install.sh. Source it after lib/common.sh and lib/detect.sh.
#
#   adapt_plan     turns the D_* findings into decisions (package skips and additions, default answers,
#                  the Hyprland mode). Reads only; changes nothing.
#   print_report   prints what was found and, for each finding, what the installer will do about it.
#
# Variables the caller provides: REPO_DIR HOME_DIR CONFIG_HOME STATE_DIR ASSUME_YES NO_PACKAGES
#   HYPR_MODE_OPT (empty, profile, replace or abort)   CONFIG_ONLY (0/1)   WITH_LAPTOP (0/1)

# shellcheck disable=SC2034  # the variables are read by install.sh

declare -A PKG_SKIP=()      # package -> reason it is not installed on this system
PKG_ADD=()                  # packages added because of this system
PKG_ADD_WHY=()              # one line per addition
Q_KEYRING=0                 # ask whether to install gnome-keyring next to KDE Wallet
Q_PIPEWIRE=0                # ask whether to replace PulseAudio with PipeWire
HYPR_MODE=fresh             # fresh | update | profile | replace | abort | blocked | ask
HYPR_ASK=0
SUPPORTED=1
UNSUPPORTED_REASON=""
PROFILE_DIR=""
HYPR_DST=""
LAPTOP_ASK=1

de_label() {
    case "$1" in
        plasma) echo "KDE Plasma" ;;
        gnome) echo "GNOME" ;;
        hyprland) echo "Hyprland" ;;
        sway) echo "Sway" ;;
        niri) echo "niri" ;;
        cosmic) echo "COSMIC" ;;
        xfce) echo "Xfce" ;;
        cinnamon) echo "Cinnamon" ;;
        mate) echo "MATE" ;;
        lxqt) echo "LXQt" ;;
        budgie) echo "Budgie" ;;
        i3) echo "i3 (X11)" ;;
        none) echo "none (text console)" ;;
        other:*) echo "${1#other:} (not specifically supported)" ;;
        *) echo "$1" ;;
    esac
}

de_list_label() {
    local d out=""
    for d in $1; do out+="$(de_label "$d"), "; done
    printf '%s' "${out%, }"
}

# ---------------------------------------------------------------- the plan
adapt_plan() {
    PKG_SKIP=(); PKG_ADD=(); PKG_ADD_WHY=()
    Q_KEYRING=0; Q_PIPEWIRE=0; HYPR_ASK=0; SUPPORTED=1; UNSUPPORTED_REASON=""
    PROFILE_DIR="$CONFIG_HOME/hypr-infinityx"

    if [ "$D_FAMILY" != arch ]; then
        SUPPORTED=0
        UNSUPPORTED_REASON="$D_OS_NAME is not an Arch-based distribution. This desktop is built and packaged for Arch-based systems (pacman); on $D_OS_NAME the packages and the session files would not match."
    elif [ "$D_PACMAN" != 1 ]; then
        SUPPORTED=0
        UNSUPPORTED_REASON="pacman was not found. The installer needs pacman to install packages."
    fi

    # --- init system: uwsm and user services need systemd
    if [ "$D_INIT" != systemd ]; then
        PKG_SKIP[uwsm]="uwsm is built on systemd user services; this system uses $D_INIT"
    fi

    # --- polkit agent: reuse what exists; KDE users already have polkit-kde-agent
    if [ -n "$D_POLKIT" ]; then
        if ! ixd_pkg polkit-kde-agent; then
            PKG_SKIP[polkit-kde-agent]="a polkit agent is already installed ($D_POLKIT)"
        fi
    elif [ "$D_HAS_PLASMA" -eq 1 ]; then
        :  # polkit-kde-agent stays in the required list
    else
        PKG_SKIP[polkit-kde-agent]="it would pull in KDE libraries; a lighter agent is added instead"
        if ixd_repo_has hyprpolkitagent; then
            PKG_ADD+=(hyprpolkitagent)
            PKG_ADD_WHY+=("hyprpolkitagent: no polkit agent was found and your desktop does not provide one to other sessions")
        else
            PKG_ADD+=(polkit-gnome)
            PKG_ADD_WHY+=("polkit-gnome: no polkit agent was found (hyprpolkitagent is not in your repositories)")
        fi
    fi

    # --- portals: Hyprland sessions use -hyprland plus -gtk; GNOME and others do not ship -gtk for other sessions
    if [ "$D_HAS_PLASMA" -eq 0 ] && ! ixd_pkg xdg-desktop-portal-gtk; then
        PKG_ADD+=(xdg-desktop-portal-gtk)
        PKG_ADD_WHY+=("xdg-desktop-portal-gtk: file dialogs and settings lookups in a Hyprland session (KDE users get these from -kde)")
    fi

    # --- keyring: never install a second one silently
    case " $D_KEYRINGS " in
        *" kwallet "*)
            if ! ixd_word_in gnome-keyring "$D_KEYRINGS"; then
                PKG_SKIP[gnome-keyring]="KDE Wallet is your keyring; a second one would compete for the secret service"
                Q_KEYRING=1
            fi ;;
    esac

    # --- audio: PipeWire is required by the shell; replacing PulseAudio also changes your other sessions
    if [ "$D_AUDIO" = pulseaudio ]; then
        PKG_SKIP[pipewire]="PulseAudio is your sound server; replacing it would also change your other desktop sessions"
        PKG_SKIP[pipewire-pulse]="${PKG_SKIP[pipewire]}"
        PKG_SKIP[wireplumber]="${PKG_SKIP[pipewire]}"
        Q_PIPEWIRE=1
    fi

    # --- network: the Network pages need NetworkManager; do not add a second manager next to the active one
    case " $D_NETWORK " in
        *" networkmanager "*|" none ") : ;;
        *) PKG_SKIP[networkmanager]="your active network manager is $D_NETWORK; installing a second one could conflict with it" ;;
    esac

    # --- laptop or desktop
    LAPTOP_ASK=1
    if [ "$D_CHASSIS" != laptop ] && [ "$WITH_LAPTOP" -eq 0 ]; then LAPTOP_ASK=0; fi

    # --- what to do with an existing Hyprland setup
    case "$D_HYPR_STATE" in
        none) HYPR_MODE=fresh ;;
        ours) HYPR_MODE=update ;;
        switched) HYPR_MODE=blocked ;;
        *) HYPR_MODE=ask; HYPR_ASK=1 ;;
    esac
    # an earlier side-by-side install is simply updated; no question
    if { [ "$HYPR_MODE" = fresh ] || [ "$HYPR_MODE" = ask ]; } && [ "$D_PROFILE_STATE" = ours ]; then HYPR_MODE=profile; HYPR_ASK=0; fi
    if [ -n "$HYPR_MODE_OPT" ] && [ "$HYPR_MODE" != blocked ]; then
        case "$HYPR_MODE_OPT" in
            profile) HYPR_MODE=profile; HYPR_ASK=0 ;;
            replace) if [ "$HYPR_MODE" = ask ]; then HYPR_MODE=replace; HYPR_ASK=0; fi ;;
            abort) HYPR_MODE=abort; HYPR_ASK=0 ;;
        esac
    fi
    adapt_set_dst
}

adapt_set_dst() {
    if [ "$HYPR_MODE" = profile ]; then HYPR_DST="$PROFILE_DIR"; else HYPR_DST="$CONFIG_HOME/hypr"; fi
}

# apply the answers given while asking (called by install.sh)
adapt_apply_keyring_yes() { unset 'PKG_SKIP[gnome-keyring]'; }
adapt_apply_pipewire_yes() { unset 'PKG_SKIP[pipewire]' 'PKG_SKIP[pipewire-pulse]' 'PKG_SKIP[wireplumber]'; }

# ---------------------------------------------------------------- report helpers
R_FIND() { printf '  %-22s %s\n' "$1" "$2"; }
R_ACT()  { printf '      -> %s\n' "$*"; }
R_WARN() { printf '      !! %s\n' "$*"; }
R_HEAD() { printf '\n%s%s%s\n' "$C_BOLD" "$*" "$C_OFF"; }

# how to pick the session in each display manager (text only)
dm_pick_text() {
    case "$1" in
        sddm) echo "SDDM: at the login screen open the session menu (the entry at the bottom left of the default theme), choose \"$2\", then log in. SDDM remembers the choice per user." ;;
        gdm) echo "GDM: click your user name, then the gear icon at the bottom right (before typing the password), choose \"$2\", then log in. GDM must list Wayland sessions from /usr/share/wayland-sessions (the default)." ;;
        lightdm) echo "LightDM: use the session menu of the greeter (the icon next to the user name or in the panel), choose \"$2\", then log in." ;;
        greetd) echo "greetd: depends on your greeter. With tuigreet, pick the session in its session list (it reads /usr/share/wayland-sessions when started with --sessions) or enter the command by hand. The installer never edits /etc/greetd." ;;
        ly) echo "ly: press the left or right arrow key on the login screen until \"$2\" is shown, then log in." ;;
        none) echo "No display manager is enabled: after logging in on a text console, run the command shown below." ;;
        *) echo "$1: choose the session \"$2\" in your login screen's session menu." ;;
    esac
}

session_start_command() {
    # the command to start the session from a text console
    if [ "$HYPR_MODE" = profile ] || [ "$HYPR_MODE" = ask ]; then
        printf '%s' "$HOME_DIR/.local/bin/infinityx-session"
    elif [ "$D_INIT" = systemd ]; then
        printf 'uwsm start hyprland.desktop'
    else
        printf 'start-hyprland   (or: Hyprland)'
    fi
}

session_entry_name() {
    if [ "$HYPR_MODE" = profile ] || [ "$HYPR_MODE" = ask ]; then printf 'Project InfinityX'
    elif [ "$D_INIT" = systemd ]; then printf 'Hyprland (uwsm-managed)'
    else printf 'Hyprland'; fi
}

aur_missing() {
    # AUR packages from the required and recommended lists that are not installed yet
    local n out=""
    while IFS= read -r n; do
        [ -n "$n" ] || continue
        in_aur_list "$n" || continue
        ixd_pkg "$n" && continue
        [ -z "${PKG_SKIP[$n]:-}" ] || continue
        out+="$n "
    done < <(parse_list "$REPO_DIR/packages/required.txt"; parse_list "$REPO_DIR/packages/recommended.txt")
    printf '%s' "${out% }"
}

# ---------------------------------------------------------------- the report
print_report() {
    local d

    R_HEAD "Project InfinityX Desktop: what was found on this system"
    cat <<'COEX'

  Coexistence, never replacement. This installer ADDS a Hyprland session next to the desktop you
  use now. It never removes or reconfigures KDE Plasma, GNOME or any other desktop, never changes
  your display manager or your default session, and never touches their configuration folders.
  Everything it replaces in your home is backed up first; ./uninstall.sh puts it back.
COEX

    R_HEAD "System"
    R_FIND "Distribution" "$D_OS_NAME ($D_OS_ID${D_OS_LIKE:+, like: $D_OS_LIKE})  family: $D_FAMILY  pacman: $([ "$D_PACMAN" = 1 ] && echo yes || echo no)"
    if [ "$SUPPORTED" -eq 0 ]; then
        R_WARN "UNSUPPORTED: $UNSUPPORTED_REASON"
        if [ "$CONFIG_ONLY" -eq 1 ]; then
            R_ACT "--config-only was given: only the configuration files are copied, no package is installed; the dependencies are yours to provide."
        else
            R_ACT "the installer stops here and changes nothing. (--config-only copies only the configuration files, without packages, at your own risk.)"
        fi
    elif [ "$D_OS_ID" = cachyos ]; then
        R_ACT "supported; this is the distribution the desktop is developed on."
    elif [ "$D_OS_ID" = arch ]; then
        R_ACT "supported; the installer has been run on a clean Arch Linux install."
    else
        R_ACT "supported in principle, not yet tested on $D_OS_NAME: package names may differ; unavailable ones are reported and skipped."
    fi
    if [ "$SUPPORTED" -eq 0 ] && [ "$CONFIG_ONLY" -eq 0 ]; then
        printf '\n  Verdict: this system is not supported, so nothing else is examined. The installer stops here\n'
        printf '  and changes nothing. It never tries to install Arch packages on another distribution.\n\n'
        return 0
    fi
    R_FIND "Init system" "$D_INIT"
    if [ "$D_INIT" = systemd ]; then
        R_ACT "uwsm session management and the systemd user-service steps (ydotool) are available."
    else
        R_WARN "this is not systemd. uwsm is skipped, the ydotool user-service step is skipped, and nothing is enabled for you."
        R_ACT "start Hyprland with \`start-hyprland\` (or \`Hyprland\`). Enable NetworkManager, bluetooth, upower and power-profiles-daemon with your init system yourself."
    fi

    R_HEAD "Desktops and login"
    if [ -n "$D_DESKTOPS" ]; then R_FIND "Installed desktops" "$(de_list_label "$D_DESKTOPS")"; else R_FIND "Installed desktops" "none found"; fi
    R_FIND "Running now" "$(de_label "$D_RUNNING")  (session type: $D_SESSION_TYPE)"
    if [ -n "$D_SESSIONS" ]; then R_FIND "Session entries" "$D_SESSIONS"; fi
    R_ACT "left exactly as they are; the new session is added next to them."
    if [ "$D_HAS_PLASMA" -eq 1 ]; then
        R_ACT "KDE Plasma found: its polkit agent, xdg-desktop-portal-kde and the KDE modules (kcm) used by the shell's \"open system settings\" buttons are reused; packages that are already installed are skipped."
        R_ACT "Qt and KDE applications use the shell's generated colours only inside the Hyprland session; your Plasma session keeps its own theme."
    fi
    if [ "$D_HAS_GNOME" -eq 1 ]; then
        R_ACT "GNOME found: GNOME does not provide a polkit agent or the GTK portal to other sessions, so those are added (see Packages below). GNOME keeps its keyring and its theme."
    fi
    R_FIND "Display manager" "$D_DM"
    case "$D_DM" in
        none) R_ACT "no display manager: start from a text console with: $(session_start_command)" ;;
        unknown) R_WARN "an unrecognised display manager is enabled; pick the session in its session menu." ;;
        *) R_ACT "the display manager is not changed. $(dm_pick_text "$D_DM" "$(session_entry_name)")" ;;
    esac

    R_HEAD "Hyprland"
    local asktxt="you are asked how to proceed (below)."
    case "$HYPR_MODE" in
        profile) if [ "$D_PROFILE_STATE" = ours ]; then asktxt="a side-by-side profile is already installed: it is updated, your own config stays untouched."
                 else asktxt="--hypr-mode profile was given: side-by-side, your own config stays untouched."; fi ;;
        replace) asktxt="--hypr-mode replace was given: it is moved to the backup folder and replaced." ;;
    esac
    R_FIND "Package" "$([ "$D_HYPRLAND_PKG" = 1 ] && echo installed || echo "not installed (it will be offered with the required packages)")"
    if [ "$D_HYPRLAND_PKG" = 1 ]; then
        R_ACT "the Lua configuration needs Hyprland 0.57 or newer; the version is checked at the end."
    fi
    case "$D_HYPR_STATE" in
        none) R_FIND "Existing config" "none in ~/.config/hypr"
              if [ "$D_PROFILE_STATE" = ours ]; then
                  R_ACT "an earlier side-by-side install was found in ~/.config/hypr-infinityx: it is updated in place (custom/ is kept)."
              else
                  R_ACT "the config is installed to ~/.config/hypr and the standard Hyprland session is used."
              fi ;;
        ours) R_FIND "Existing config" "Project InfinityX (marker file found in ~/.config/hypr)"
              R_ACT "updated in place; changed files are backed up, your custom/ folder and the generated colour files are kept." ;;
        switched) R_FIND "Existing config" "~/.config/hypr points to the side-by-side profile (a Project InfinityX session is running or did not restore)"
              R_WARN "the installer will not change anything while the switch is active."
              R_ACT "log out of the Project InfinityX session, or run: infinityx-session --restore   then run the installer again." ;;
        illogical-impulse) R_FIND "Existing config" "upstream end-4 / illogical-impulse (its folders were found)"
              R_ACT "$asktxt Your ~/.config/quickshell/ii is never touched. Its Python venv and ~/.local/state/quickshell are shared: the installer asks before updating that venv." ;;
        hyde|ml4w|omarchy|jakoolit|caelestia)
              R_FIND "Existing config" "$D_HYPR_STATE dotfiles (marker files found)"
              R_ACT "$asktxt Its own update tool may recreate ~/.config/hypr, so the side-by-side profile is the safe choice." ;;
        handwritten) R_FIND "Existing config" "a hand-written Hyprland config ($D_HYPR_FORMAT)"
              R_ACT "$asktxt" ;;
        *) R_FIND "Existing config" "another configuration in ~/.config/hypr ($D_HYPR_FORMAT)"
              R_ACT "$asktxt" ;;
    esac
    if [ "$D_HYPR_IS_LINK" -eq 1 ] && [ "$D_HYPR_STATE" != switched ]; then
        R_FIND "" "~/.config/hypr is a symlink to: $D_HYPR_LINK_TARGET"
        R_ACT "only the link is moved to the backup in replace mode; the folder it points to is never modified."
    fi
    if [ "$D_HYPR_FORMAT" = conf ] && [ "$D_HYPR_STATE" != ours ]; then
        R_ACT "your config is hyprland.conf; this project's config is Lua (hyprland.lua) and is never mixed with it."
    fi
    if [ "$HYPR_ASK" -eq 1 ]; then
        printf '\n      Choices for the existing Hyprland configuration (asked once, default = the safest):\n'
        printf '        a) side-by-side profile (default): installs to ~/.config/hypr-infinityx and adds a separate session\n'
        printf '           "Project InfinityX". Your ~/.config/hypr is not modified; a small launcher switches it while that\n'
        printf '           session runs and restores it on logout (limits: docs/installation.md).\n'
        printf '        b) replace with backup: moves ~/.config/hypr to the backup folder and installs there.\n'
        printf '        c) abort: change nothing.\n'
    fi
    if [ -n "$D_CONFLICTS" ]; then
        R_FIND "Other bars and shells" "$D_CONFLICTS"
        R_ACT "found in your existing Hyprland config or user services. The new config does not start them, so in the Project InfinityX session your bar/notification daemon is replaced by the shell. Your old config is not changed; in your own session they keep working."
    fi
    if [ "$D_QS_INFINITYX" -eq 1 ]; then
        R_FIND "Quickshell config" "~/.config/quickshell/infinityx exists"
        R_ACT "an earlier copy of the shell is replaced after being moved to the backup folder."
    fi

    R_HEAD "Software"
    R_FIND "AUR helper" "$D_AUR_HELPER"
    local miss
    miss=$(aur_missing)
    if [ "$D_AUR_HELPER" = none ] && [ -n "$miss" ]; then
        R_WARN "no AUR helper: these AUR packages will NOT be installed by the installer: $miss"
        R_ACT "repository packages continue. To get a helper and the AUR packages (needs base-devel and git):"
        R_ACT "  git clone https://aur.archlinux.org/yay-bin.git && cd yay-bin && makepkg -si"
        R_ACT "  yay -S --needed -- $miss"
        R_WARN "quickshell-git is an AUR package; without it the shell cannot start."
    elif [ -n "$miss" ]; then
        R_ACT "AUR packages to build with $D_AUR_HELPER: $miss"
    fi
    R_FIND "Login shell" "$D_LOGIN_SHELL"
    R_ACT "not changed. fish and kitty are on the required list because the shell's built-in actions call them (changeable in config.json)."
    R_FIND "Terminals" "${D_TERMINALS:-none found}"
    R_FIND "Polkit agent" "${D_POLKIT:-none found}"
    if [ -n "$D_POLKIT" ]; then
        R_ACT "reused; no second agent is added (two agents cannot both register)."
    elif [ "${#PKG_ADD[@]}" -gt 0 ] && [ "$D_HAS_PLASMA" -eq 0 ]; then
        R_ACT "one is added (see Packages below)."
    else
        R_ACT "polkit-kde-agent comes with the required packages."
    fi
    R_FIND "Portals" "${D_PORTALS:-none}$([ "$D_PORTAL_BASE" = 1 ] && echo '  (xdg-desktop-portal installed)')"
    R_FIND "Keyring" "${D_KEYRINGS:-none found}"
    case "$D_KEYRINGS" in
        "") R_ACT "gnome-keyring comes with the required packages." ;;
        *kwallet*) if [ "$Q_KEYRING" -eq 1 ]; then
                R_ACT "KDE Wallet is your keyring. gnome-keyring is NOT installed silently: the Hyprland config starts gnome-keyring-daemon, and two services competing for the secret service cause lost or duplicated passwords. You are asked; the default is no."
            else
                R_WARN "both KDE Wallet and gnome-keyring are installed; the daemon that starts first owns the secret service. The Hyprland config starts gnome-keyring-daemon."
            fi ;;
        *) R_ACT "reused." ;;
    esac
    R_FIND "Audio" "$D_AUDIO"
    case "$D_AUDIO" in
        pipewire) R_ACT "reused." ;;
        pulseaudio) R_WARN "PulseAudio: the shell's volume widgets use PipeWire. Without it they do not work."
            R_ACT "PipeWire packages are skipped by default because replacing PulseAudio also changes your other sessions; you are asked (default no). Applications keep working either way." ;;
        pipewire-partial) R_ACT "PipeWire is installed without pipewire-pulse or wireplumber; the missing ones are added." ;;
        *) R_ACT "PipeWire packages come with the required list." ;;
    esac
    R_FIND "Network" "$D_NETWORK  (NetworkManager installed: $([ "$D_NM_INSTALLED" = 1 ] && echo yes || echo no))"
    case " $D_NETWORK " in
        *" networkmanager "*) R_ACT "NetworkManager is active: the Network settings pages work." ;;
        " none ") R_WARN "no known network manager is enabled. The Network pages need NetworkManager."
            R_ACT "NetworkManager is installed with the required list but NOT enabled by the installer. To use it: sudo systemctl enable --now NetworkManager (disable your current network service first)." ;;
        *) R_WARN "the active network manager is $D_NETWORK, not NetworkManager. The shell's Network settings pages (Wi-Fi, Ethernet via nmcli) will show nothing or fail; networking itself keeps working."
            if [ "$D_NM_INSTALLED" = 1 ]; then
                R_ACT "NetworkManager is installed but not enabled; the installer does not enable it and does not touch $D_NETWORK. Everything else continues."
            else
                R_ACT "NetworkManager is not installed (so it cannot clash with $D_NETWORK). Everything else continues."
            fi ;;
    esac
    R_FIND "Bluetooth" "$D_BLUETOOTH"
    case "$D_BLUETOOTH" in
        active) R_ACT "reused." ;;
        installed) R_WARN "bluez is installed but its service is not enabled: the Bluetooth page stays empty. sudo systemctl enable --now bluetooth" ;;
        *) R_ACT "bluez comes with the required packages; enable the service yourself afterwards (sudo systemctl enable --now bluetooth)." ;;
    esac

    R_HEAD "Hardware"
    R_FIND "GPU" "${D_GPUS:-not detected}"
    if ixd_word_in nvidia "$D_GPUS"; then
        R_ACT "NVIDIA: notes only, the installer changes no kernel parameter, module or driver. DRM modeset is: $D_NVIDIA_MODESET."
        R_ACT "  Well-known Hyprland notes (check the Hyprland wiki page \"Nvidia\" for your driver version):"
        R_ACT "  - kernel parameter nvidia_drm.modeset=1 (default on recent drivers) and, for early start, the modules nvidia nvidia_modeset nvidia_uvm nvidia_drm in /etc/mkinitcpio.conf MODULES, then mkinitcpio -P"
        R_ACT "  - environment (put them in ~/.config/hypr/custom/env.lua or the profile's custom/env.lua): LIBVA_DRIVER_NAME=nvidia, __GLX_VENDOR_LIBRARY_NAME=nvidia, NVD_BACKEND=direct"
        R_ACT "  - hybrid laptops: AQ_DRM_DEVICES lists the GPU Hyprland should use first"
    fi
    R_FIND "Machine" "$D_CHASSIS"
    if [ "$D_CHASSIS" = laptop ]; then
        R_ACT "a battery was found: the laptop extras (Do Not Disturb key, lid handling) are offered, default yes."
    elif [ "$WITH_LAPTOP" -eq 1 ]; then
        R_ACT "no battery found, but --with-laptop was given: the laptop extras are offered."
    else
        R_ACT "no battery: the laptop question is skipped."
    fi
    R_FIND "HiDPI hint" "$D_HIDPI"
    case "$D_HIDPI" in
        yes*) R_ACT "a high-resolution output was found. The default scale is 1; set the scale in monitors.lua (nwg-displays can write it) if text is too small." ;;
        *) : ;;
    esac
    R_FIND "Keyboard layouts" "${D_KEYBOARD:-not detected}"
    if [ -n "$D_KEYBOARD" ]; then
        R_ACT "the layout question is pre-filled with these (variants such as +std are not carried over)."
    else
        R_ACT "the layout question starts empty (only us)."
    fi

    R_HEAD "Packages"
    if [ "$NO_PACKAGES" -eq 1 ] || [ "$SUPPORTED" -eq 0 ]; then
        R_ACT "no packages are touched (--no-packages / config-only)."
    else
        local k
        if [ "${#PKG_SKIP[@]}" -eq 0 ] && [ "${#PKG_ADD[@]}" -eq 0 ]; then
            R_ACT "no system-specific changes to the package lists; packages already installed are skipped by pacman --needed."
        fi
        for k in "${!PKG_SKIP[@]}"; do R_ACT "skipped: $k  (${PKG_SKIP[$k]})"; done | LC_ALL=C sort
        for k in "${PKG_ADD_WHY[@]:-}"; do [ -n "$k" ] && R_ACT "added: $k"; done
    fi
    if [ ! -d "$REPO_DIR/shell" ] || [ -z "$(find "$REPO_DIR/shell" -mindepth 1 ! -name README.md -print -quit 2>/dev/null)" ]; then
        R_WARN "the shell/ folder of this checkout is empty (release archives include it). A real install stops at once; --check and --dry-run still work."
    fi

    R_HEAD "Summary of decisions"
    case "$HYPR_MODE" in
        fresh) R_ACT "Hyprland config: installed to ~/.config/hypr (nothing was there)." ;;
        update) R_ACT "Hyprland config: updated in place." ;;
        profile) R_ACT "Hyprland config: side-by-side profile in ~/.config/hypr-infinityx, session \"Project InfinityX\" (launcher in ~/.local/bin; the session file in /usr/share/wayland-sessions needs one sudo command, shown and asked)." ;;
        ask) R_ACT "Hyprland config: you will be asked (a/b/c); the default is a, the side-by-side profile." ;;
        replace) R_ACT "Hyprland config: replace with backup (chosen with --hypr-mode)." ;;
        abort) R_ACT "Hyprland config: abort (chosen with --hypr-mode): nothing will be changed." ;;
        blocked) R_ACT "Hyprland config: blocked until the profile switch is restored." ;;
    esac
    R_ACT "start the session with: $(session_entry_name) ($(session_start_command) from a text console)"
    printf '\n'
}
