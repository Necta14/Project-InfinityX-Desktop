#!/usr/bin/env bash
# Phone Hub: detailed phone status over ADB, as one JSON object (one adb round trip).
# network: what the phone's status bar shows (4G, 4G+, 5G, 5G+...), from TelephonyDisplayInfo.
set -u
s="${1:?adb serial}"
raw=$(adb -s "$s" shell '
r=$(dumpsys telephony.registry)
echo "display=$(echo "$r" | grep -m1 -oE "mTelephonyDisplayInfo=TelephonyDisplayInfo \{network=[A-Z_]+, overrideNetwork=[A-Z_]+, isRoaming=[a-z]+")"
echo "callState=$(echo "$r" | grep -m1 -oE "mCallState=[0-9]" | cut -d= -f2)"
echo "incoming=$(echo "$r" | grep -m1 -oE "mCallIncomingNumber=[^ ]*" | cut -d= -f2)"
echo "operator=$(getprop gsm.operator.alpha | cut -d, -f1)"
echo "android=$(getprop ro.build.version.release)"
echo "rom=$(getprop ro.infinity.version)"
echo "zen=$(settings get global zen_mode)"
echo "ringer=$(settings get global mode_ringer)"
echo "temp=$(dumpsys battery | grep -m1 temperature | grep -oE "[0-9]+")"
echo "current=$(cat /sys/class/power_supply/battery/current_now 2>/dev/null)"
echo "storage=$(df /data | tail -1 | tr -s " " | cut -d" " -f2,3)"
echo "hotspot=$(dumpsys wifi | grep -m1 -oE "getConnectedClientList\(\).size\(\): [0-9]+" | grep -oE "[0-9]+$")"
echo "locked=$(dumpsys window | grep -m1 -oE "isKeyguardShowing=(true|false)" | cut -d= -f2)"
echo "volume=$(cmd media_session volume --stream 3 --get 2>/dev/null | grep -oE "volume is [0-9]+ in range \[0\.\.[0-9]+\]")"
echo "screen=$(dumpsys power | grep -m1 -oE "mWakefulness=[A-Za-z]+" | cut -d= -f2)"
' 2>/dev/null | tr -d '\r')
[ -z "$raw" ] && { echo '{"ok":false}'; exit 1; }
python3 -I -c '
import json, re, sys
kv = dict(l.split("=", 1) for l in sys.argv[1].splitlines() if "=" in l)
m = re.search(r"network=([A-Z_]+), overrideNetwork=([A-Z_]+), isRoaming=([a-z]+)", kv.get("display", ""))
net, over, roaming = (m.group(1), m.group(2), m.group(3) == "true") if m else ("", "NONE", False)
label = {"LTE_CA": "4G+", "LTE_ADVANCED_PRO": "4G+", "NR_NSA": "5G", "NR_NSA_MMWAVE": "5G+", "NR_ADVANCED": "5G+"}.get(over) or {
    "NR": "5G", "LTE": "4G", "LTE_CA": "4G+", "IWLAN": "Wi-Fi", "HSPAP": "H+", "HSPA": "H", "HSDPA": "H", "HSUPA": "H",
    "UMTS": "3G", "TD_SCDMA": "3G", "EDGE": "E", "GPRS": "G", "GSM": "2G"}.get(net, net)
def num(k, d=None):
    try: return int(kv.get(k, "").strip())
    except ValueError: return d
st = kv.get("storage", "").split()
vm = re.search(r"volume is (\d+) in range \[0\.\.(\d+)\]", kv.get("volume", ""))
cur = num("current")
out = {
    "ok": True,
    "network": label, "networkRaw": net, "override": over, "roaming": roaming,
    "operator": kv.get("operator", "").strip().capitalize() if kv.get("operator", "").isupper() else kv.get("operator", "").strip(),
    "call": {0: "idle", 1: "ringing", 2: "offhook"}.get(num("callState", 0), "idle"),
    "incoming": kv.get("incoming", "").strip(),
    "dnd": num("zen", 0), "ringer": num("ringer", 2),
    "batteryTemp": (num("temp", 0) or 0) / 10,
    "batteryCurrentMa": round(abs(cur) / 1000) if cur else None,
    "storageTotalGb": round(int(st[0]) / 1024 / 1024, 1) if len(st) == 2 else None,
    "storageUsedGb": round(int(st[1]) / 1024 / 1024, 1) if len(st) == 2 else None,
    "hotspotClients": num("hotspot"),
    "android": kv.get("android", ""), "rom": kv.get("rom", ""),
    "volume": int(vm.group(1)) if vm else None, "volumeMax": int(vm.group(2)) if vm else None,
    "locked": kv.get("locked") == "true", "screen": kv.get("screen", ""),
}
print(json.dumps(out, ensure_ascii=False))' "$raw"
