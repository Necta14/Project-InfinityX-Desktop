#!/bin/bash
# Headless screenshot of a Quickshell window app (settings.qml by default) from a worktree.
# Nothing appears on the real desktop: the app runs inside `cage` with the headless backend
# (1280x720), under a memory limit, and is stopped afterwards.
#
# usage:  SETTINGS_ROOT=<worktree> SHOT_DIR=<private scratch dir> shot-settings.sh <out.png> [page] [wait-seconds]
#   page        settings page file name without .qml (II_SETTINGS_PAGE), e.g. LockScreenConfig; empty = start page
#   EXTRA_ENV   extra environment for the app, e.g. "II_SETTINGS_SCROLL=400 II_SETTINGS_LAYOUT=narrow"
#   SHOT_QML    entry file inside the worktree (default settings.qml); any QML file with an ApplicationWindow works
#   KEYS        shell snippet run against the headless compositor before the capture, e.g.
#               "wtype -k Shift_L; sleep 0.5; wtype -k Escape"   (the first simulated key is dropped: warm up first)
# The app log ends up in $SHOT_DIR/qs.log.
S="${SHOT_DIR:?set SHOT_DIR to a private scratch folder}"
WT="${SETTINGS_ROOT:?set SETTINGS_ROOT to the worktree}"
QML="${SHOT_QML:-settings.qml}"
OUT="$1"; PAGE="${2:-}"; WAIT="${3:-5}"
mkdir -p "$S"
rm -f "$S/qs.log"
systemd-run --user --scope --quiet -p MemoryMax=1500M -p TasksMax=300 \
  env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDERER=pixman \
  II_SETTINGS_PAGE="$PAGE" ${EXTRA_ENV:-} \
  timeout $((WAIT+25)) cage -s -- bash -c "echo \$WAYLAND_DISPLAY > '$S/wl.$$'; exec qs -p '$WT/$QML' > '$S/qs.log' 2>&1" > "$S/cage.log" 2>&1 &
CPID=$!
for i in $(seq 1 40); do [ -s "$S/wl.$$" ] && break; sleep 0.25; done
WL=$(cat "$S/wl.$$" 2>/dev/null)
sleep "$WAIT"
if [ -n "${KEYS:-}" ]; then WAYLAND_DISPLAY="$WL" bash -c "$KEYS"; sleep 1.5; fi
WAYLAND_DISPLAY="$WL" grim "$OUT" 2>"$S/grim.log"; echo "grim rc=$? wl=$WL"
# Stop only what this script started (its own child and that child's children)
kill $CPID 2>/dev/null; sleep 0.5
pkill -P $CPID 2>/dev/null
rm -f "$S/wl.$$"
kill -0 $CPID 2>/dev/null && echo "STILL RUNNING $CPID" || echo "stopped"
