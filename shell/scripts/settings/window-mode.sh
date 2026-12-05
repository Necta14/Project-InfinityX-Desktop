#!/usr/bin/env bash
# Window mode of the Settings app in Hyprland.
# Usage: window-mode.sh query|priority|normal
#   priority = floating + pinned (on top, on every workspace), centered at its usual size
#   normal   = regular tiled window
# Prints the resulting state as "<floating> <pinned>" (true/false).
title='Project InfinityX Settings'
client=$(hyprctl clients -j | jq -c --arg t "$title" 'map(select(.title == $t)) | .[0] // empty')
[ -z "$client" ] && { echo "false false"; exit 1; }
addr=$(jq -r '.address' <<<"$client")
floating=$(jq -r '.floating' <<<"$client")
pinned=$(jq -r '.pinned' <<<"$client")
win="address:$addr"

case "$1" in
    priority)
        [ "$floating" = true ] || hyprctl dispatch "hl.dsp.window.float({ action = \"on\", window = \"$win\" })" >/dev/null
        hyprctl dispatch "hl.dsp.window.resize({ x = 1100, y = 750, window = \"$win\" })" >/dev/null
        hyprctl dispatch "hl.dsp.window.center({ window = \"$win\" })" >/dev/null
        [ "$pinned" = true ] || hyprctl dispatch "hl.dsp.window.pin({ action = \"on\", window = \"$win\" })" >/dev/null
        ;;
    normal)
        [ "$pinned" = true ] && hyprctl dispatch "hl.dsp.window.pin({ action = \"off\", window = \"$win\" })" >/dev/null
        hyprctl dispatch "hl.dsp.window.float({ action = \"off\", window = \"$win\" })" >/dev/null
        ;;
esac

hyprctl clients -j | jq -r --arg a "$addr" '.[] | select(.address == $a) | "\(.floating) \(.pinned)"'
