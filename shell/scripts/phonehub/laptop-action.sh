#!/usr/bin/env bash
# Phone Hub: actions the phone can trigger on the laptop (KDE Connect "Run command" entries,
# shown as tiles on the phone's home screen). Runs under phonehub.service (systemd --user).
set -u
phone() { kdeconnect-cli --list-available --id-only 2>/dev/null | head -1; }
hl() { hyprctl dispatch "hl.dsp.$1" >/dev/null 2>&1; }
note() { notify-send -a "Phone Hub" -i smartphone "Phone Hub" "$1"; }
# Screenshots folder: the XDG pictures dir (falls back to ~/Pictures) + "Screenshots"
shots_dir() {
    local pics
    pics=$(xdg-user-dir PICTURES 2>/dev/null)
    { [ -z "$pics" ] || [ "$pics" = "$HOME" ]; } && pics="$HOME/Pictures"
    echo "$pics/Screenshots"
}
# ADB link to the phone (already connected, or the hotspot gateway on 5555)
serial() {
    local dev gw
    dev=$(adb devices -l 2>/dev/null | awk 'NR>1 && $2=="device" {if (/ usb:/) u=$1; else if (n=="") n=$1} END {print (u!="" ? u : n)}')
    if [ -z "$dev" ]; then
        gw=$(ip route | awk '/^default/ {print $3; exit}')
        [ -n "$gw" ] && timeout 4 adb connect "$gw:5555" >/dev/null 2>&1
        dev=$(adb devices -l 2>/dev/null | awk 'NR>1 && $2=="device" {if (/ usb:/) u=$1; else if (n=="") n=$1} END {print (u!="" ? u : n)}')
    fi
    echo "$dev"
}

case "${1:-}" in
    screenshot)
        dir=$(shots_dir)
        mkdir -p "$dir"
        f="$dir/laptop-$(date +%Y%m%d-%H%M%S).png"
        grim "$f" && dev=$(phone) && [ -n "$dev" ] && kdeconnect-cli -d "$dev" --share "$f"
        ;;
    screen-off) sleep 1; hl 'dpms({ action = "disable" })' ;;
    screen-on) hl 'dpms({ action = "enable" })' ;;
    suspend) systemctl suspend ;;
    dnd) hl 'global("quickshell:dndToggle")' ;;
    fan) hl 'global("quickshell:fanCycle")' ;;
    media) playerctl play-pause ;;
    audio)
        # The phone's sound (music, videos) plays on the laptop, e.g. in the laptop's headphones.
        # scrcpy captures the phone's output over ADB; the phone's own speaker goes quiet meanwhile.
        pidfile="${XDG_RUNTIME_DIR:-/tmp}/phonehub-audio.pid"
        if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
            kill "$(cat "$pidfile")"
            rm -f "$pidfile"
            note "The phone's sound is back on the phone"
        else
            dev=$(serial)
            [ -z "$dev" ] && { note "The phone is not connected through ADB"; exit 1; }
            # playback capture (Android 13+): taken from the apps themselves, so it works even with
            # Bluetooth headphones on the phone; the phone (and its headphones) go quiet meanwhile
            setsid scrcpy -s "$dev" --no-video --no-window --no-control --audio-source=playback \
                --audio-codec=opus --audio-bit-rate=192K --audio-buffer=80 \
                >"${XDG_RUNTIME_DIR:-/tmp}/phonehub-audio.log" 2>&1 &
            echo $! >"$pidfile"
            note "The phone's sound now plays on the laptop"
        fi
        ;;
    audio-to-phone)
        # The laptop's sound on the phone (its Bluetooth headphones): scripts/phonehub/laptop-audio.py
        pidfile="${XDG_RUNTIME_DIR:-/tmp}/phonehub-audio-to-phone.pid"
        if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
            kill "$(cat "$pidfile")"
            rm -f "$pidfile"
            note "The laptop's sound is back on the laptop"
        else
            dev=$(serial)
            [ -z "$dev" ] && { note "The phone is not connected through ADB"; exit 1; }
            setsid python3 -I "$(dirname "$0")/laptop-audio.py" "$dev" \
                >"${XDG_RUNTIME_DIR:-/tmp}/phonehub-audio-to-phone.log" 2>&1 &
            echo $! >"$pidfile"
            note "The laptop's sound now plays on the phone"
        fi
        ;;
    phone-screenshot)
        # The phone's screen, saved on the laptop and copied to the clipboard
        dev=$(serial); [ -z "$dev" ] && { note "The phone is not connected through ADB"; exit 1; }
        dir=$(shots_dir); mkdir -p "$dir"
        f="$dir/phone-$(date +%Y%m%d-%H%M%S).png"
        if adb -s "$dev" exec-out screencap -p >"$f" && [ -s "$f" ]; then
            wl-copy <"$f"
            notify-send -a "Phone Hub" -i "$f" "Phone screenshot" "Saved in $dir and copied to the clipboard"
        else
            rm -f "$f"; note "Phone screenshot failed"
        fi
        ;;
    display)
        # The phone as a second screen (USB only): scripts/phonehub/display.py; again = stop
        pidfile="${XDG_RUNTIME_DIR:-/tmp}/phonehub-display.pid"
        if [ -f "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; then
            kill "$(cat "$pidfile")"
            rm -f "$pidfile"
        else
            dev=$(adb devices -l | awk 'NR>1 && $2=="device" && / usb:/ {print $1; exit}')
            [ -z "$dev" ] && { note "Connect the phone with a USB cable"; exit 1; }
            setsid python3 "$(dirname "$0")/display.py" "$dev" \
                >"${XDG_RUNTIME_DIR:-/tmp}/phonehub-display.log" 2>&1 &
            echo $! >"$pidfile"
        fi
        ;;
    audio-bt)
        # The phone's sound over Bluetooth (laptop = speaker, A2DP): much steadier than the ADB capture.
        # Needs the phone paired once with this laptop; running it again disconnects.
        mac=$(bluetoothctl devices Paired | awk '{print $2}' | while read -r m; do
            i=$(bluetoothctl info "$m"); echo "$i" | grep -q 'Icon: phone' && echo "$i" | grep -q 'UUID: Audio Source' && { echo "$m"; break; }
        done)
        [ -z "$mac" ] && { note "Pair the phone over Bluetooth first (one time only)"; exit 1; }
        if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
            bluetoothctl disconnect "$mac" >/dev/null
            note "The phone's sound no longer comes over Bluetooth"
        else
            # the ADB capture would keep the music away from Bluetooth: stop it first
            pidfile="${XDG_RUNTIME_DIR:-/tmp}/phonehub-audio.pid"
            if [ -f "$pidfile" ]; then kill "$(cat "$pidfile")" 2>/dev/null; rm -f "$pidfile"; fi
            bluetoothctl power on >/dev/null
            dev=$(serial); [ -n "$dev" ] && adb -s "$dev" shell cmd bluetooth_manager enable >/dev/null 2>&1
            for _ in 1 2 3; do
                timeout 12 bluetoothctl connect "$mac" >/dev/null 2>&1 && break
                sleep 2
            done
            if bluetoothctl info "$mac" | grep -q 'Connected: yes'; then
                note "The phone's sound comes over Bluetooth: press play on the phone"
            else
                note "Could not connect to the phone over Bluetooth"
            fi
        fi
        ;;
    phone-volume)
        # phone-volume <0..max>: media volume on the phone
        dev=$(serial); [ -n "$dev" ] && adb -s "$dev" shell cmd media_session volume --stream 3 --set "${2:?level}" >/dev/null 2>&1
        ;;
    gain)
        # gain <percent>: laptop-side volume of the phone's sound (the scrcpy stream), up to 150%
        id=$(pactl -f json list sink-inputs 2>/dev/null | python3 -I -c 'import json,sys
for x in json.load(sys.stdin):
    p = x.get("properties", {})
    if "scrcpy" in (p.get("application.name", "") + p.get("application.process.binary", "")).lower():
        print(x["index"]); break')
        [ -n "$id" ] && pactl set-sink-input-volume "$id" "${2:?percent}%"
        ;;
    *) echo "usage: $0 audio-bt|display|screenshot|phone-screenshot|audio|audio-to-phone|phone-volume N|gain N|screen-off|screen-on|suspend|dnd|fan|media" >&2; exit 2 ;;
esac
