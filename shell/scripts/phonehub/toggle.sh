#!/usr/bin/env bash
# F10: opens Phone Hub, focuses it if it is on another workspace, closes it if it is focused.
# Optional $1 = start page (home, notifications, apps, files, devices); with an argument (the
# app menu passes "open") it only opens or focuses, never closes.
set -u
HUB="$HOME/.config/quickshell/infinityx/phonehub.qml"
# Phone keys act on calls first: F10 (green) answers a ringing call, F11 (red) declines / hangs up
call_state() {
    local dev
    dev=$(adb devices -l 2>/dev/null | awk 'NR>1 && $2=="device" {if (/ usb:/) u=$1; else if (n=="") n=$1} END {print (u!="" ? u : n)}')
    [ -z "$dev" ] && return 1
    CALL_DEV=$dev
    CALL_STATE=$(timeout 2 adb -s "$dev" shell dumpsys telephony.registry 2>/dev/null | grep -m1 -oE 'mCallState=[0-9]' | cut -d= -f2)
}
if call_state && [ "$CALL_STATE" = 1 ]; then
    adb -s "$CALL_DEV" shell input keyevent KEYCODE_CALL
    notify-send -a "Phone Hub" -i call-start "Phone Hub" "Apel preluat pe telefon"
    exit 0
fi
addr=$(hyprctl clients -j | jq -r '.[] | select(.class == "phonehub" or .title == "Phone Hub") | .address' | head -1)
if [ -n "$addr" ]; then
    focused=$(hyprctl activewindow -j | jq -r '.address')
    if [ "$focused" = "$addr" ] && [ -z "${1:-}" ]; then
        hyprctl dispatch closewindow "address:$addr" >/dev/null
    else
        hyprctl dispatch focuswindow "address:$addr" >/dev/null
    fi
    exit 0
fi
page="${1:-home}"; [ "$page" = open ] && page=home
PHONEHUB_PAGE="$page" setsid -f qs -p "$HUB" >/dev/null 2>&1
