#!/usr/bin/env bash
# Phone Hub, Cast My Apps: one phone app in its own laptop window (scrcpy virtual display).
# Usage: cast.sh <adb serial> <package> <label>
#
# Mode (~/.cache/phonehub/cast-mode): "flex" (default) = the phone's virtual display follows the
# window, so resizing reflows the app and a landscape window gives a landscape app; density is
# chosen for a ~411 dp wide phone at the starting size. If scrcpy reports dropped touches
# ("Ignore positional event"), the window restarts in "fixed" mode (720x1600, touch always works).
set -u
serial="$1"; pkg="$2"; label="$3"
dir="$HOME/.cache/phonehub"; mkdir -p "$dir/logs"
log="$dir/logs/$pkg.log"
mode=$(cat "$dir/cast-mode" 2>/dev/null || echo flex)
note() { notify-send -a "Phone Hub" -i smartphone "Phone Hub" "$1"; }

# A locked phone starts the app behind its lock screen: wake it and say so
if adb -s "$serial" shell dumpsys window 2>/dev/null | grep -q "isKeyguardShowing=true"; then
    adb -s "$serial" shell input keyevent KEYCODE_WAKEUP
    note "Unlock the phone to open $label on the laptop"
fi

common=(-s "$serial" --no-vd-system-decorations --start-app="$pkg" --window-title="$label · Phone Hub"
        --video-codec=h265 --max-fps=120 --no-audio-playback)

# Hover/mouse-move lines are dropped from the log (verbose is needed for resize/drop messages)
run_scrcpy() {
    scrcpy "$@" > >(grep --line-buffered -v 'VERBOSE: input:' >>"$log") 2>&1 &
    pid=$!
    python3 -I "$(dirname "$0")/cast-watch.py" "$log" "$pid" "$serial" ${flexflag:-} &
    watcher=$!
    wait "$pid"; code=$?
    kill "$watcher" 2>/dev/null
    return $code
}

: >"$log"
rm -f "$log.dropped"
if [ "$mode" = flex ]; then
    # 432x960 ≈ 411 dp wide at 168 dpi; flex sizes the window from --new-display
    # (--window-width/height are refused with it)
    started=$(date +%s)
    flexflag=--flex run_scrcpy "${common[@]}" --new-display=432x960/168 --flex-display --verbosity=verbose
    code=$?
    if [ -f "$log.dropped" ]; then
        note "$label: touches were lost in the resizable window, reopening it with a fixed size"
    elif [ "$code" -ne 0 ] && [ $(( $(date +%s) - started )) -lt 5 ]; then
        : # flex refused at startup: fall back silently
    else
        exit 0
    fi
fi

flexflag="" run_scrcpy "${common[@]}" --new-display=720x1600/280 \
    --window-width=432 --window-height=960 --verbosity=info
