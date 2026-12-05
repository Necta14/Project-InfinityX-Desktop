#!/usr/bin/env bash
# Lid handling for laptops (part of the opt-in "laptop extras").
#   lid.sh close   lid was closed
#   lid.sh open    lid was opened
# On AC power: set the backlight to 0 on close and restore it on open, so the session keeps
# running (for example with an external monitor). On battery: do nothing, so systemd-logind
# applies its own policy (HandleLidSwitch, normally suspend).
# For the "keep running on AC" behaviour logind must not suspend by itself; see README.md.
set -u

state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/infinityx-desktop"
mkdir -p "$state_dir"
saved="$state_dir/lid-brightness"

on_ac() {
    local f
    for f in /sys/class/power_supply/*/online; do
        [ -r "$f" ] || continue
        [ "$(cat "$f")" = "1" ] && return 0
    done
    return 1
}

case "${1:-}" in
    close)
        if on_ac && command -v brightnessctl >/dev/null 2>&1; then
            brightnessctl get > "$saved" 2>/dev/null || true
            brightnessctl set 0 >/dev/null 2>&1 || true
        fi
        ;;
    open)
        if [ -s "$saved" ] && command -v brightnessctl >/dev/null 2>&1; then
            brightnessctl set "$(cat "$saved")" >/dev/null 2>&1 || true
            rm -f "$saved"
        fi
        ;;
    *)
        echo "Usage: ${0##*/} close|open" >&2
        exit 2
        ;;
esac
