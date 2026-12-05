#!/usr/bin/env bash
# Phone Hub, Cast My Apps: prints the phone's launcher apps as JSON
#   [{ "pkg", "name", "icon" (local PNG path or ""), "system" }]
# With the Phone Hub Android app installed, it exports labels + real icons (AppsExportReceiver)
# and we pull them over ADB; otherwise: launcher activities + scrcpy labels, without icons.
set -u
s="${1:?adb serial}"
cache="$HOME/.cache/phonehub"
mkdir -p "$cache"
remote=/sdcard/Android/data/ro.necta.phonehub/files/apps
a() { adb -s "$s" "$@"; }

if a shell pm path ro.necta.phonehub >/dev/null 2>&1; then
    a shell rm -f "$remote/done" >/dev/null 2>&1
    a shell am broadcast -a ro.necta.phonehub.EXPORT_APPS \
        -n ro.necta.phonehub/org.kde.kdeconnect.phonehub.AppsExportReceiver -f 0x10000020 >/dev/null 2>&1
    for _ in $(seq 1 60); do
        a shell test -f "$remote/done" && break
        sleep 0.5
    done
    if a shell test -f "$remote/done"; then
        rm -rf "$cache/apps.new"
        if a pull "$remote" "$cache/apps.new" >/dev/null 2>&1 && [ -f "$cache/apps.new/apps.json" ]; then
            rm -rf "$cache/apps" && mv "$cache/apps.new" "$cache/apps"
            exec python3 -I -c '
import json, os, sys
d = sys.argv[1]
apps = json.load(open(os.path.join(d, "apps.json")))
out = []
for x in apps:
    icon = os.path.join(d, "icons", x["pkg"] + ".png")
    out.append({"pkg": x["pkg"], "name": x["name"], "icon": icon if os.path.exists(icon) else "", "system": x.get("system", False)})
out.sort(key=lambda x: x["name"].casefold())
print(json.dumps(out, ensure_ascii=False))' "$cache/apps"
        fi
    fi
fi

# Fallback: what the phone's launcher shows, with scrcpy's labels
launcher=$(a shell cmd package query-activities --brief -a android.intent.action.MAIN -c android.intent.category.LAUNCHER 2>/dev/null | tr -d '\r' | grep '/' | sed 's#^ *##; s#/.*##' | sort -u)
labels=$(scrcpy -s "$s" --list-apps 2>/dev/null)
python3 -I -c '
import json, re, sys
pkgs = set(sys.argv[1].split())
names, system = {}, {}
for line in sys.argv[2].splitlines():
    m = re.match(r"^ ([*-]) (.+?)\s{2,}(\S+)\s*$", line)
    if m:
        names[m.group(3)] = m.group(2).strip()
        system[m.group(3)] = m.group(1) == "*"
out = [{"pkg": p, "name": names.get(p, p.split(".")[-1]), "icon": "", "system": system.get(p, False)} for p in pkgs]
out.sort(key=lambda x: x["name"].casefold())
print(json.dumps(out, ensure_ascii=False))' "$launcher" "$labels"
