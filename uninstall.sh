#!/usr/bin/env bash
# Project InfinityX Desktop - uninstaller.
# Reads the manifest written by install.sh (~/.local/state/infinityx-desktop/manifest),
# removes only files that are still exactly what the installer placed, moves anything you
# changed to a "leftovers" folder instead of deleting it, and restores the backups.
set -euo pipefail

REPO_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DRY_RUN=0
ASSUME_YES=0
REMOVE_VENV=0
HOME_DIR="$HOME"

usage() {
    cat <<'USAGE'
Usage: ./uninstall.sh [options]

  --dry-run           print every action, change nothing
  --yes, -y           do not prompt; take the default answers
  --remove-venv       also remove the Python venv the installer created
  --prefix-home DIR   uninstall from another home (used for testing)
  --help, -h          this help
USAGE
}

while [ $# -gt 0 ]; do
    case "$1" in
        --dry-run) DRY_RUN=1 ;;
        --yes|-y) ASSUME_YES=1 ;;
        --remove-venv) REMOVE_VENV=1 ;;
        --prefix-home)
            [ $# -ge 2 ] || { echo "error: --prefix-home needs a directory" >&2; exit 2; }
            HOME_DIR="$2"; shift ;;
        --help|-h) usage; exit 0 ;;
        *) echo "error: unknown option: $1" >&2; usage >&2; exit 2 ;;
    esac
    shift
done

HOME_DIR="$(realpath -m -- "$HOME_DIR")"
REAL_HOME="$(realpath -m -- "$HOME")"

# shellcheck source=lib/common.sh
. "$REPO_DIR/lib/common.sh"

LEFT_DIR="$STATE_DIR/uninstall-leftovers-$RUN_ID"
REMOVED=0
MOVED=0
RESTORED=0
PROBLEMS=()

under_home() { case "$1" in "$HOME_DIR"/?*) return 0 ;; *) return 1 ;; esac; }

move_to_leftovers() {
    local p=$1 rel dest
    rel=$(rel_to_home "$p")
    dest="$LEFT_DIR/$rel"
    if [ "$DRY_RUN" -eq 1 ]; then dry "changed since install, move to $dest: $p"; return 0; fi
    mkdir -p -- "$(dirname -- "$dest")"
    mv -- "$p" "$dest"
    MOVED=$((MOVED + 1))
    note "kept your changes: $p -> $dest"
}

main() {
    [ -f "$MANIFEST" ] || die "no manifest at $MANIFEST: nothing to uninstall (or the installer never ran for this home)."
    info "Uninstalling for home: $HOME_DIR"
    info "Manifest: $MANIFEST"
    [ "$DRY_RUN" -eq 1 ] && info "DRY RUN: nothing will be changed."
    if ! ask "Remove what the installer placed and restore the backups?" y; then die "stopped by user."; fi

    local -a order=() created=() backups_orig=() services=() systems=() sysfiles=() decisions=()
    declare -A kind_of=() sha_of_path=() backup_of=() bkind_of=() gone=() sys_sha=()
    local t a b c
    while IFS=$'\t' read -r t a b c; do
        case "$t" in
            placed|placed-dir)
                if [ -z "${kind_of[$a]:-}" ]; then order+=("$a"); fi
                kind_of["$a"]=$t; sha_of_path["$a"]=$b ;;
            created-dir) created+=("$a") ;;
            backup)
                if [ -z "${backup_of[$a]:-}" ]; then backups_orig+=("$a"); fi
                backup_of["$a"]=$b; bkind_of["$a"]=$c ;;
            service) services+=("$a") ;;
            system) systems+=("$a") ;;
            sysfile) sysfiles+=("$a"); sys_sha["$a"]=$b ;;
            decision) decisions+=("$a = $b") ;;
            venv) venv_path=$a ;;
            *) : ;;
        esac
    done < "$MANIFEST"

    local d
    if [ "${#decisions[@]}" -gt 0 ]; then
        info "Decisions recorded at install time:"
        for d in "${decisions[@]}"; do note "$d"; done
    fi

    step "0. Side-by-side session switch"
    local sw="$STATE_DIR/session-switch" launcher="$HOME_DIR/.local/bin/infinityx-session" st
    if [ -f "$sw" ]; then
        info "A switch of $CONFIG_HOME/hypr to the Project InfinityX profile is recorded and was not restored."
        if [ -x "$launcher" ]; then
            st=$(HOME="$HOME_DIR" "$launcher" --status | head -n1 || true)
            case "$st" in
                active:*) die "a Project InfinityX session is running ($st). Log out of it first, then run uninstall again." ;;
            esac
            if [ "$DRY_RUN" -eq 1 ]; then
                dry "would run: $launcher --restore (puts your own $CONFIG_HOME/hypr back)"
            elif ask "Put your own $CONFIG_HOME/hypr back now?" y; then
                HOME="$HOME_DIR" "$launcher" --restore || PROBLEMS+=("could not restore $CONFIG_HOME/hypr; see $sw")
            else
                PROBLEMS+=("the switch of $CONFIG_HOME/hypr is still recorded in $sw; run infinityx-session --restore")
            fi
        else
            PROBLEMS+=("$sw exists but the launcher $launcher is gone; read the file and move the folder named saved_path back to $CONFIG_HOME/hypr by hand")
        fi
    else
        info "No switch is active."
    fi

    step "1. Files placed by the installer"
    local p
    for p in "${order[@]:-}"; do
        [ -n "$p" ] || continue
        under_home "$p" || { PROBLEMS+=("skipped path outside the home: $p"); continue; }
        if [ ! -e "$p" ] && [ ! -L "$p" ]; then continue; fi
        gone["$p"]=1
        if [ "${kind_of[$p]}" = placed ]; then
            if [ -f "$p" ] && [ ! -L "$p" ] && [ "$(sha_of "$p")" = "${sha_of_path[$p]}" ]; then
                if [ "$DRY_RUN" -eq 1 ]; then dry "remove $p"; else rm -f -- "$p"; fi
                REMOVED=$((REMOVED + 1))
            else
                move_to_leftovers "$p"
            fi
        else
            if [ -d "$p" ] && [ ! -L "$p" ] && [ "$(tree_hash "$p")" = "${sha_of_path[$p]}" ]; then
                if [ "$DRY_RUN" -eq 1 ]; then dry "remove directory $p"; else rm -rf -- "$p"; fi
                REMOVED=$((REMOVED + 1))
            else
                move_to_leftovers "$p"
            fi
        fi
    done

    step "1b. System files installed with sudo"
    local sf
    for sf in "${sysfiles[@]:-}"; do
        [ -n "$sf" ] || continue
        case "$sf" in
            */usr/share/wayland-sessions/infinityx.desktop|/usr/share/wayland-sessions/infinityx.desktop) : ;;
            *) PROBLEMS+=("unexpected system file in the manifest, not touched: $sf"); continue ;;
        esac
        if [ ! -e "$sf" ]; then info "already gone: $sf"; continue; fi
        if [ "$(sha_of "$sf")" != "${sys_sha[$sf]}" ]; then
            PROBLEMS+=("$sf was changed after the install; not removed")
            continue
        fi
        info "The login-screen session entry was installed with sudo:"
        show_cmd sudo rm -- "$sf"
        if [ "$DRY_RUN" -eq 1 ]; then dry "would ask: run this command now?"
        elif [ "$HOME_DIR" != "$REAL_HOME" ]; then info "test prefix: not touching system files."
        elif [ "$ASSUME_YES" -eq 1 ]; then PROBLEMS+=("run yourself to remove the session entry: sudo rm -- $sf")
        elif ask "Run it now?" y; then sudo rm -- "$sf" || PROBLEMS+=("sudo rm failed for $sf")
        else PROBLEMS+=("session entry left in place: $sf")
        fi
    done

    step "2. systemd user services"
    local s
    for s in "${services[@]:-}"; do
        [ -n "$s" ] || continue
        if [ "$HOME_DIR" != "$REAL_HOME" ]; then info "test prefix: not touching service $s"; continue; fi
        if ask "Disable the user service $s?" y; then
            show_cmd systemctl --user disable --now "$s"
            if [ "$DRY_RUN" -eq 0 ]; then systemctl --user disable --now "$s" || PROBLEMS+=("could not disable $s"); fi
        fi
    done

    step "3. Directories created by the installer"
    local i
    for (( i=${#created[@]}-1; i>=0; i-- )); do
        p=${created[$i]}
        under_home "$p" || continue
        [ -d "$p" ] || continue
        [ "$p" = "$STATE_DIR" ] && continue
        if [ "$DRY_RUN" -eq 1 ]; then
            # dry run cannot know what would have been removed above; only report empty ones
            if [ -z "$(ls -A -- "$p" 2>/dev/null)" ]; then dry "remove empty directory $p"; fi
        else
            rmdir -- "$p" 2>/dev/null || true
        fi
    done

    step "4. Restoring backups"
    local orig bk kind
    for (( i=${#backups_orig[@]}-1; i>=0; i-- )); do
        orig=${backups_orig[$i]}
        bk=${backup_of[$orig]}
        kind=${bkind_of[$orig]}
        under_home "$orig" || continue
        if [ ! -e "$bk" ] && [ ! -L "$bk" ]; then
            PROBLEMS+=("backup missing, cannot restore $orig (expected $bk)")
            continue
        fi
        if { [ -e "$orig" ] || [ -L "$orig" ]; } && [ -z "${gone[$orig]:-}" ]; then
            if [ "$DRY_RUN" -eq 1 ] && [ "$kind" != file ]; then
                dry "restore ($kind) $bk -> $orig  (works only if $orig is empty by then)"
                continue
            fi
            PROBLEMS+=("$orig still exists (it holds files that are not from the installer); your backup stays at $bk")
            continue
        fi
        if [ "$DRY_RUN" -eq 1 ]; then dry "restore ($kind) $bk -> $orig"; continue; fi
        mkdir -p -- "$(dirname -- "$orig")"
        if [ "$kind" = file ]; then cp -a -- "$bk" "$orig"; else mv -- "$bk" "$orig"; fi
        RESTORED=$((RESTORED + 1))
        note "restored: $orig"
    done

    step "5. Notes"
    local n
    for n in "${systems[@]:-}"; do
        [ -n "$n" ] && info "System change that was NOT reverted automatically: $n"
    done
    if [ -n "${venv_path:-}" ] && [ -d "$venv_path" ]; then
        if [ "$REMOVE_VENV" -eq 1 ] && under_home "$venv_path"; then
            if [ "$DRY_RUN" -eq 1 ]; then dry "remove venv $venv_path"; else rm -rf -- "$venv_path"; info "removed venv $venv_path"; fi
        else
            info "The Python venv was kept: $venv_path (use --remove-venv to remove it)."
        fi
    fi
    info "Installed packages are not removed. Backups stay in $BACKUP_ROOT."

    if [ "$DRY_RUN" -eq 0 ]; then
        mv -- "$MANIFEST" "$MANIFEST.uninstalled-$RUN_ID"
    fi

    step "Summary"
    printf 'Removed: %d   moved to leftovers: %d   restored: %d\n' "$REMOVED" "$MOVED" "$RESTORED"
    [ "$MOVED" -gt 0 ] && echo "Leftovers (files you or matugen changed): $LEFT_DIR"
    if [ "${#PROBLEMS[@]}" -gt 0 ]; then
        echo "Needs your attention:"
        for n in "${PROBLEMS[@]}"; do printf '  - %s\n' "$n"; done
    fi
    return 0
}

main
