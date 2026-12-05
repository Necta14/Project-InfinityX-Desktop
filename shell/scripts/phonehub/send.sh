#!/usr/bin/env bash
# F11: sends to the phone the files copied in the file manager (Ctrl+C → text/uri-list in the
# clipboard); with nothing copied, opens Phone Hub on the Files page (drag & drop / picker).
set -u
# Phone keys act on calls first: F10 (green) answers a ringing call, F11 (red) declines / hangs up
call_state() {
    local dev
    dev=$(adb devices -l 2>/dev/null | awk 'NR>1 && $2=="device" {if (/ usb:/) u=$1; else if (n=="") n=$1} END {print (u!="" ? u : n)}')
    [ -z "$dev" ] && return 1
    CALL_DEV=$dev
    CALL_STATE=$(timeout 2 adb -s "$dev" shell dumpsys telephony.registry 2>/dev/null | grep -m1 -oE 'mCallState=[0-9]' | cut -d= -f2)
}
if call_state && { [ "$CALL_STATE" = 1 ] || [ "$CALL_STATE" = 2 ]; }; then
    adb -s "$CALL_DEV" shell input keyevent KEYCODE_ENDCALL
    notify-send -a "Phone Hub" -i call-stop "Phone Hub" "Call ended"
    exit 0
fi
dev=$(kdeconnect-cli --list-available --id-only 2>/dev/null | head -1)
uris=$(wl-paste --no-newline -t text/uri-list 2>/dev/null | tr -d '\r' | grep '^file://')
if [ -z "$uris" ]; then
    exec "$(dirname "$0")/toggle.sh" files
fi
paths=()
while IFS= read -r u; do
    path=$(python3 -I -c 'import sys, urllib.parse; print(urllib.parse.unquote(urllib.parse.urlparse(sys.argv[1]).path))' "$u")
    [ -f "$path" ] && paths+=("$path")
done <<< "$uris"
[ ${#paths[@]} -eq 0 ] && exec "$(dirname "$0")/toggle.sh" files

# Fast path: ADB (USB or Wi-Fi), verified, saved in the phone's Downloads
serial=$(adb devices -l 2>/dev/null | awk 'NR>1 && $2=="device" {if (/ usb:/) u=$1; else if (n=="") n=$1} END {print (u!="" ? u : n)}')
if [ -n "$serial" ]; then
    notify-send -a "Phone Hub" -i smartphone "Phone Hub" "Sending ${#paths[@]} file(s) to the phone…"
    ok=0; speed=""
    for p in "${paths[@]}"; do
        last=$(python3 -I "$(dirname "$0")/push.py" "$serial" "$p" | tail -2)
        echo "$last" | grep -q '"ok": true' && ok=$((ok + 1))
        speed=$(echo "$last" | head -1 | grep -oE '"speed": [0-9.]+' | grep -oE '[0-9.]+$')
    done
    notify-send -a "Phone Hub" -i smartphone "Phone Hub" "$ok of ${#paths[@]} file(s) sent to Downloads on the phone${speed:+ (~$speed MB/s)}"
    exit 0
fi

# Otherwise through the Phone Hub daemon (KDE Connect)
if [ -z "$dev" ]; then
    notify-send -a "Phone Hub" -i smartphone "Phone Hub" "The phone is not connected"
    exec "$(dirname "$0")/toggle.sh" devices
fi
n=0
for p in "${paths[@]}"; do
    kdeconnect-cli -d "$dev" --share "$p" >/dev/null 2>&1 && n=$((n + 1))
done
notify-send -a "Phone Hub" -i smartphone "Phone Hub" "Sending $n file(s) to the phone"
