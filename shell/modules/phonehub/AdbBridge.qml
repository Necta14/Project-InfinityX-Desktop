import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// ADB side of Phone Hub (Cast My Apps): finds the phone (USB or network, the hotspot gateway
// on port 5555), lists its launchable apps through scrcpy and opens each app in its own window
// on a scrcpy virtual display. Icons arrive later through the Android app's "apps" plugin.
Item {
    id: root
    visible: false

    property bool mock: false
    property string serial: "" // adb serial, e.g. 192.0.2.10:5555 or a USB serial
    property bool usb: false
    property bool busy: listProc.running || findProc.running
    property string error: ""
    property var apps: [] // [{ name, pkg, system }]
    property var running: ({}) // pkg -> true while its window is open
    // Resizable windows (scrcpy --flex-display) or fixed phone-sized ones; stored for cast.sh
    property bool resizableWindows: true
    function setResizableWindows(on) {
        resizableWindows = on;
        Quickshell.execDetached(["bash", "-c", `mkdir -p "$HOME/.cache/phonehub" && echo ${on ? "flex" : "fixed"} > "$HOME/.cache/phonehub/cast-mode"`]);
    }
    Process {
        running: !root.mock
        command: ["bash", "-c", 'cat "$HOME/.cache/phonehub/cast-mode" 2>/dev/null || echo flex']
        stdout: StdioCollector {
            onStreamFinished: root.resizableWindows = text.trim() !== "fixed"
        }
    }

    // Detailed status (scripts/phonehub/status.sh): network label (4G+/5G...), operator, calls,
    // DND, ringer, battery temperature/current, storage, hotspot clients, lock state
    property var status: ({})
    readonly property bool ringing: status.call === "ringing"
    readonly property bool inCall: status.call === "offhook"
    property bool audioOnLaptop: false
    property bool audioOnPhone: false // the laptop's sound on the phone (laptop-audio.py)
    property real laptopGain: 1.0
    property bool audioBluetooth: false // the phone's sound arrives over Bluetooth (A2DP)
    function toggleAudioBluetooth() {
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/phonehub/laptop-action.sh"), "audio-bt"]);
    }
    Process {
        id: btProc
        command: ["bash", "-c", 'bluetoothctl devices Connected | while read -r _ m _; do i=$(bluetoothctl info "$m"); echo "$i" | grep -q "Icon: phone" && echo "$i" | grep -q "UUID: Audio Source" && echo on; done']
        stdout: StdioCollector {
            onStreamFinished: root.audioBluetooth = text.trim().length > 0
        }
    }
    Timer {
        interval: 3000
        running: root.watchStatus && !root.mock
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!btProc.running) btProc.running = true
    }
    property bool usbAvailable: false // the phone is on a USB cable right now
    property bool displayActive: false // the phone is the laptop's second screen
    function toggleDisplay() {
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/phonehub/laptop-action.sh"), "display"]);
        displayActive = !displayActive;
        audioCheck.restart();
    }

    function setPhoneVolume(level) {
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/phonehub/laptop-action.sh"), "phone-volume", String(Math.round(level))]);
        status = Object.assign({}, status, { volume: Math.round(level) });
    }
    function setLaptopGain(gain) {
        laptopGain = gain;
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/phonehub/laptop-action.sh"), "gain", String(Math.round(gain * 100))]);
    }
    function toggleAudioToPhone() {
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/phonehub/laptop-action.sh"), "audio-to-phone"]);
        audioOnPhone = !audioOnPhone;
        audioCheck.restart();
    }
    property bool watchStatus: false // set by the window while it is visible

    function answerCall() { adbShell(["input", "keyevent", "KEYCODE_CALL"]); }
    function endCall() { adbShell(["input", "keyevent", "KEYCODE_ENDCALL"]); }
    function setDnd(on) {
        adbShell(["cmd", "notification", "set_dnd", on ? "priority" : "off"]);
        status = Object.assign({}, status, { dnd: on ? 1 : 0 });
    }
    function toggleAudio() {
        Quickshell.execDetached(["bash", Quickshell.shellPath("scripts/phonehub/laptop-action.sh"), "audio"]);
        audioOnLaptop = !audioOnLaptop;
        audioCheck.restart();
    }
    function adbShell(args) {
        if (!serial || mock)
            return;
        Quickshell.execDetached(["adb", "-s", serial, "shell"].concat(args));
        statusTimer.restart();
        quickPoll.restart();
    }

    Process {
        id: statusProc
        command: ["bash", Quickshell.shellPath("scripts/phonehub/status.sh"), root.serial]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const st = JSON.parse(text);
                    if (st.ok)
                        root.status = st;
                } catch (e) {}
            }
        }
    }
    Timer {
        id: statusTimer
        // Every 2 s while a call rings or is active, otherwise every 10 s; only while the Hub is open
        interval: root.ringing || root.inCall ? 2000 : 10000
        running: root.watchStatus && root.serial !== "" && !root.mock
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!statusProc.running) statusProc.running = true
    }
    Timer {
        id: quickPoll // one refresh shortly after an action (answer, DND...)
        interval: 1200
        onTriggered: if (!statusProc.running && root.serial !== "") statusProc.running = true
    }
    // Is the phone's sound playing on the laptop (scrcpy audio started by laptop-action.sh)?
    Process {
        id: audioProc
        command: ["bash", "-c", 'r="${XDG_RUNTIME_DIR:-/tmp}"; for f in phonehub-audio phonehub-audio-to-phone phonehub-display; do [ -f "$r/$f.pid" ] && kill -0 "$(cat "$r/$f.pid")" 2>/dev/null && printf "on " || printf "off "; done; adb devices -l 2>/dev/null | grep -q " device .*usb:\\| device usb:" && echo on || echo off']
        stdout: StdioCollector {
            onStreamFinished: {
                const [toLaptop, toPhone, display, usbNow] = text.trim().split(/\s+/);
                root.displayActive = display === "on";
                root.usbAvailable = usbNow === "on";
                root.audioOnLaptop = toLaptop === "on";
                root.audioOnPhone = toPhone === "on";
            }
        }
    }
    Timer {
        id: audioCheck
        interval: 1500
        running: root.watchStatus
        repeat: true
        triggeredOnStart: true
        onTriggered: if (!audioProc.running) audioProc.running = true
    }

    // Fast transfer queue (laptop -> phone over ADB, scripts/phonehub/push.py), one file at a time
    // for full speed. Items: { id, name, path, total, bytes, progress, speed, state, remote, error }
    // state: queued | sending | done | failed
    property var transfers: []
    property int transferSerial: 0
    readonly property bool canFastSend: serial !== "" && !mock
    readonly property int activeTransfers: transfers.filter(t => t.state === "queued" || t.state === "sending").length

    function sendFiles(urls) {
        const list = transfers.slice();
        for (const u of urls) {
            const path = decodeURIComponent(u.toString().replace(/^file:\/\//, ""));
            list.push({ id: ++transferSerial, name: path.split("/").pop(), path: path, total: 0, bytes: 0,
                progress: 0, speed: 0, state: "queued", remote: "", error: "" });
        }
        transfers = list;
        pumpTransfers();
    }
    function clearFinishedTransfers() {
        transfers = transfers.filter(t => t.state === "queued" || t.state === "sending");
    }
    function updateTransfer(id, changes) {
        transfers = transfers.map(t => t.id === id ? Object.assign({}, t, changes) : t);
    }
    function pumpTransfers() {
        if (pushProc.running)
            return;
        const next = transfers.find(t => t.state === "queued");
        if (!next)
            return;
        pushProc.current = next.id;
        updateTransfer(next.id, { state: "sending" });
        pushProc.command = ["python3", "-I", Quickshell.shellPath("scripts/phonehub/push.py"), root.serial, next.path];
        pushProc.running = true;
    }
    Process {
        id: pushProc
        property int current: -1
        stdout: SplitParser {
            onRead: line => {
                try {
                    const m = JSON.parse(line);
                    if (m.done)
                        root.updateTransfer(pushProc.current, { state: m.ok ? "done" : "failed", remote: m.remote, error: m.error ?? "" });
                    else
                        root.updateTransfer(pushProc.current, { progress: m.p, bytes: m.bytes, total: m.total, speed: m.speed });
                } catch (e) {}
            }
        }
        onExited: code => {
            const t = root.transfers.find(x => x.id === pushProc.current);
            if (t && t.state === "sending")
                root.updateTransfer(pushProc.current, { state: "failed", error: Translation.tr("Transfer interrupted") });
            Qt.callLater(root.pumpTransfers);
        }
    }

    // Second-screen fluidity test (scripts/phonehub/display-bench.py): local vs cable vs Wi-Fi
    property var bench: null // { when, results: { local, cable, network } }
    readonly property bool benchRunning: benchProc.running
    property string benchMessage: ""
    function runBench() {
        if (mock || benchProc.running)
            return;
        benchMessage = "";
        benchProc.running = true;
    }
    Process {
        id: benchProc
        command: ["python3", Quickshell.shellPath("scripts/phonehub/display-bench.py")]
        stderr: StdioCollector {
            id: benchErrors
        }
        onExited: code => {
            if (code !== 0)
                root.benchMessage = benchErrors.text.trim().split("\n").pop();
            benchFile.reload();
        }
    }
    FileView {
        id: benchFile
        path: `${Quickshell.env("HOME")}/.cache/phonehub/bench.json`
        printErrors: false
        onLoaded: {
            try {
                if (!root.mock)
                    root.bench = JSON.parse(text());
            } catch (e) {}
        }
    }

    readonly property string cacheFile: `${Quickshell.env("HOME")}/.cache/phonehub/apps.json`

    function refresh() {
        if (mock) {
            apps = [
                { name: "Camera", pkg: "com.example.camera", system: false },
                { name: "Clock", pkg: "com.example.clock", system: false },
                { name: "Maps", pkg: "com.example.maps", system: false },
                { name: "Messages", pkg: "com.example.messages", system: false },
                { name: "Music", pkg: "com.example.music", system: false },
                { name: "Notes", pkg: "com.example.notes", system: false },
                { name: "Calendar", pkg: "com.example.calendar", system: false },
                { name: "Calculator", pkg: "com.example.calculator", system: false },
                { name: "Browser", pkg: "com.example.browser", system: false },
                { name: "Gallery", pkg: "com.example.gallery", system: false },
                { name: "Weather", pkg: "com.example.weather", system: false },
                { name: "Files", pkg: "com.example.files", system: false }
            ];
            serial = "192.0.2.10:5555";
            status = { ok: true, network: "4G+", operator: "Carrier", call: Quickshell.env("PHONEHUB_MOCK_CALL") === "1" ? "ringing" : "idle",
                incoming: "+1 555 0100", dnd: 0, ringer: 2, batteryTemp: 34.5, batteryCurrentMa: 820,
                storageTotalGb: 224.2, storageUsedGb: 164.3, hotspotClients: 1, android: "15", rom: "1.0", locked: false,
                volume: 18, volumeMax: 30 };
            audioOnLaptop = true;
            usbAvailable = true;
            bench = { when: "2026-11-26 18:40", results: { local: { fps: 120, latency_ms: 3.8, latency_p95_ms: 5.8, lost_pct: 0 },
                cable: { fps: 119.9, latency_ms: 10.5, latency_p95_ms: 16.7, lost_pct: 0 }, network: { error: "the phone is not reachable over Wi-Fi" } } };
            transfers = [
                { id: 1, name: "Presentation.pdf", path: "", total: 18400000, bytes: 18400000, progress: 1, speed: 46.2, state: "done", remote: "/sdcard/Download/Presentation.pdf", error: "" },
                { id: 2, name: "VID_20250101_trip.mp4", path: "", total: 2600000000, bytes: 1170000000, progress: 0.45, speed: 44.8, state: "sending", remote: "", error: "" },
                { id: 3, name: "photos.zip", path: "", total: 812000000, bytes: 0, progress: 0, speed: 0, state: "queued", remote: "", error: "" }
            ];
            return;
        }
        error = "";
        listAfterFind = true;
        findProc.running = true;
    }

    // Find the phone without listing apps (status, calls, audio need only the ADB link)
    property bool listAfterFind: false
    function connect() {
        if (mock) {
            refresh();
            return;
        }
        if (findProc.running)
            return;
        listAfterFind = false;
        findProc.running = true;
    }
    Timer {
        // keep trying while the Hub is open and the phone is not reachable over ADB
        interval: 30000
        running: root.watchStatus && root.serial === "" && !root.mock
        repeat: true
        onTriggered: root.connect()
    }

    function launch(app) {
        if (!serial || mock)
            return;
        const proc = launcher.createObject(root, { app: app });
        proc.running = true;
        const r = Object.assign({}, running);
        r[app.pkg] = true;
        running = r;
    }

    // 1. Find the phone: an already connected device, otherwise the hotspot gateway on 5555
    Process {
        id: findProc
        command: ["bash", "-c", `
            mkdir -p "$HOME/.cache/phonehub"
            dev=$(adb devices -l 2>/dev/null | awk 'NR>1 && $2=="device" {if (/ usb:/) u=$1; else if (n=="") n=$1} END {print (u!="" ? u : n)}')
            if [ -z "$dev" ]; then
                gw=$(ip route | awk '/^default/ {print $3; exit}')
                [ -n "$gw" ] && timeout 4 adb connect "$gw:5555" >/dev/null 2>&1
                dev=$(adb devices -l 2>/dev/null | awk 'NR>1 && $2=="device" {if (/ usb:/) u=$1; else if (n=="") n=$1} END {print (u!="" ? u : n)}')
            fi
            [ -z "$dev" ] && exit 3
            usb=$(adb devices -l | awk -v d="$dev" '$1==d {print ($0 ~ /usb:/) ? "usb" : "net"}')
            echo "$dev $usb"`]
        stdout: StdioCollector {
            onStreamFinished: {
                const [dev, kind] = text.trim().split(" ");
                root.serial = dev ?? "";
                root.usb = kind === "usb";
            }
        }
        onExited: code => {
            if (code !== 0) {
                root.serial = "";
                root.error = Translation.tr("Phone not found over ADB. Enable wireless debugging (port 5555) or connect a USB cable.");
                return;
            }
            if (root.listAfterFind)
                listProc.running = true;
            statusTimer.restart();
        }
    }

    // 2. Launcher apps with real icons (scripts/phonehub/apps.sh: exported by the Phone Hub
    //    Android app and pulled over ADB; launcher list + scrcpy labels as a fallback)
    Process {
        id: listProc
        command: ["bash", Quickshell.shellPath("scripts/phonehub/apps.sh"), root.serial]
        stdout: StdioCollector {
            onStreamFinished: {
                let list = [];
                try {
                    list = JSON.parse(text);
                } catch (e) {}
                if (list.length > 0) {
                    root.apps = list;
                    cacheWriter.setText(JSON.stringify(list));
                } else if (root.apps.length === 0) {
                    root.error = Translation.tr("Could not read the app list from the phone.");
                }
            }
        }
    }

    // Last list, so the grid fills instantly while ADB answers
    FileView {
        id: cacheWriter
        path: root.cacheFile
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try {
                if (root.apps.length === 0)
                    root.apps = JSON.parse(text());
            } catch (e) {}
        }
    }

    // 3. One scrcpy per app, on its own virtual display (Googlebook "Cast My Apps"):
    //    scripts/phonehub/cast.sh (resizable / landscape windows, automatic fixed-size fallback).
    //    Output goes to ~/.cache/phonehub/logs/<pkg>.log.
    Component {
        id: launcher
        Process {
            id: proc
            required property var app
            command: ["bash", Quickshell.shellPath("scripts/phonehub/cast.sh"), root.serial, app.pkg, app.name]
            onExited: {
                const r = Object.assign({}, root.running);
                delete r[proc.app.pkg];
                root.running = r;
                proc.destroy();
            }
        }
    }

    Component.onCompleted: {
        if (!mock)
            cacheWriter.reload();
    }
}
