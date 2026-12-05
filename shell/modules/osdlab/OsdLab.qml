pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.modules.common

// OSD lab: plays a scripted demo (volume, brightness, DND, fan) through one or more OSD
// styles from styles/, on a click-through overlay that never takes focus. Values are
// simulated (LabState); nothing real is changed. Quits by itself when the demo is over.
//
// Environment (set by scripts/osdlab/osd-demo):
//   OSDLAB_STYLES  comma-separated style ids from catalog.tsv, or "all" (default)
//   OSDLAB_FREEZE  test hook: hold one case instead of playing the demo
//                  (volume | muted | brightness | dnd | dndoff | fan | fan0..fan3)
//   OSDLAB_FREEZE_MS  how long a frozen case stays up (default 60000)
Scope {
    id: root

    property var catalog: []
    property var playlist: [] // catalog indexes
    property int playPos: -1
    readonly property var current: playPos >= 0 && playPos < playlist.length ? catalog[playlist[playPos]] : null
    readonly property int currentNumber: current ? catalog.indexOf(current) + 1 : 0
    readonly property string freeze: Quickshell.env("OSDLAB_FREEZE") ?? ""

    // One style's scripted demo; [ms from style start, action]
    readonly property int styleLead: 450
    readonly property int styleLength: 16400
    readonly property var script: [
        [0, () => { lab.kind = "volume"; lab.muted = false; lab.volume = 0.32; lab.shown = true; }],
        [800, () => lab.volume = 0.48],
        [1400, () => lab.volume = 0.63],
        [2000, () => lab.volume = 0.78],
        [2900, () => lab.muted = true],
        [3700, () => lab.muted = false],
        [4400, () => lab.shown = false],
        [5000, () => { lab.kind = "brightness"; lab.brightness = 0.35; lab.shown = true; }],
        [5700, () => lab.brightness = 0.58],
        [6300, () => lab.brightness = 0.84],
        [7100, () => lab.brightness = 0.66],
        [7900, () => lab.shown = false],
        [8500, () => { lab.kind = "dnd"; lab.dnd = false; lab.shown = true; }],
        [9400, () => lab.dnd = true],
        [11000, () => lab.shown = false],
        [11600, () => { lab.kind = "fan"; lab.fanIndex = 0; lab.temp = 47; lab.rpm = 1900; lab.shown = true; }],
        [12500, () => { lab.fanIndex = 1; lab.temp = 51; lab.rpm = 2900; }],
        [13300, () => { lab.fanIndex = 2; lab.temp = 54; lab.rpm = 3900; }],
        [14100, () => { lab.fanIndex = 3; lab.temp = 57; lab.rpm = 5200; }],
        [15600, () => lab.shown = false]
    ]

    property var events: []
    property int eventPos: 0

    function loadCatalog() {
        const lines = catalogFile.text().split("\n").filter(l => l.trim() !== "" && !l.startsWith("#"));
        root.catalog = lines.map(l => {
            const c = l.split("\t");
            return { id: c[0], name: c[1], component: c[2], ro: c[3] ?? "", en: c[4] ?? "" };
        });
    }

    function pickPlaylist() {
        const wanted = (Quickshell.env("OSDLAB_STYLES") ?? "all").trim();
        if (wanted === "" || wanted === "all")
            return root.catalog.map((c, i) => i);
        return wanted.split(",").map(w => {
            const n = parseInt(w);
            if (!isNaN(n) && `${n}` === w.trim())
                return n - 1;
            return root.catalog.findIndex(c => c.id === w.trim());
        }).filter(i => i >= 0 && i < root.catalog.length);
    }

    function loadStyle(pos) {
        lab.shown = false;
        root.playPos = pos;
        const c = root.current;
        styleLoader.setSource(Quickshell.shellPath(`modules/osdlab/styles/${c.component}.qml`), { osd: lab });
        progressAnim.restart();
    }

    function buildEvents() {
        const ev = [];
        let base = 0;
        for (let p = 0; p < root.playlist.length; p++) {
            const pos = p;
            ev.push({ at: base, fn: () => root.loadStyle(pos) });
            for (const s of root.script)
                ev.push({ at: base + root.styleLead + s[0], fn: s[1] });
            base += root.styleLead + root.styleLength;
        }
        ev.push({ at: base, fn: () => Qt.quit() });
        root.events = ev;
    }

    function runEvent() {
        const e = root.events[root.eventPos];
        e.fn();
        root.eventPos++;
        if (root.eventPos < root.events.length) {
            stepTimer.interval = Math.max(1, root.events[root.eventPos].at - e.at);
            stepTimer.restart();
        }
    }

    function applyFreeze(what) {
        if (what === "volume" || what === "muted") {
            lab.kind = "volume";
            lab.volume = 0.72;
            lab.muted = what === "muted";
        } else if (what === "brightness") {
            lab.kind = "brightness";
            lab.brightness = 0.66;
        } else if (what === "dnd" || what === "dndoff") {
            lab.kind = "dnd";
            lab.dnd = what === "dnd";
        } else {
            const i = what === "fan" ? 3 : Math.max(0, Math.min(3, parseInt(what.slice(3)) || 0));
            lab.kind = "fan";
            lab.fanIndex = i;
            lab.temp = [47, 51, 54, 57][i];
            lab.rpm = [1900, 2900, 3900, 5200][i];
        }
        lab.shown = true;
    }

    Component.onCompleted: {
        loadCatalog();
        root.playlist = pickPlaylist();
        if (root.playlist.length === 0) {
            console.warn("osd-lab: no matching style in OSDLAB_STYLES");
            Qt.quit();
            return;
        }
        if (root.freeze !== "") {
            loadStyle(0);
            freezeTimer.start();
            freezeQuit.interval = parseInt(Quickshell.env("OSDLAB_FREEZE_MS") ?? "60000") || 60000;
            freezeQuit.start();
            return;
        }
        buildEvents();
        root.eventPos = 0;
        stepTimer.interval = 300; // let the window map first
        stepTimer.start();
    }

    LabState {
        id: lab
    }

    FileView {
        id: catalogFile
        path: Quickshell.shellPath("modules/osdlab/catalog.tsv")
        blockLoading: true
    }

    Timer {
        id: stepTimer
        repeat: false
        onTriggered: root.runEvent()
    }
    Timer {
        id: freezeTimer
        interval: 500
        onTriggered: root.applyFreeze(root.freeze)
    }
    Timer {
        id: freezeQuit
        onTriggered: Qt.quit()
    }
    // Safety net: never outlive the demo by much
    Timer {
        running: root.freeze === ""
        interval: Math.max(1, root.playlist.length) * (root.styleLead + root.styleLength) + 8000
        onTriggered: Qt.quit()
    }

    property real styleProgress: 0
    NumberAnimation {
        id: progressAnim
        target: root
        property: "styleProgress"
        from: 0
        to: 1
        duration: root.styleLead + root.styleLength
    }

    // Test hook: OSDLAB_BACKDROP=<image> paints a wallpaper underneath (headless screenshots)
    LazyLoader {
        active: (Quickshell.env("OSDLAB_BACKDROP") ?? "") !== ""
        PanelWindow {
            color: "black"
            WlrLayershell.namespace: "quickshell:osdLabBackdrop"
            WlrLayershell.layer: WlrLayer.Background
            exclusionMode: ExclusionMode.Ignore
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            Image {
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: `file://${Quickshell.env("OSDLAB_BACKDROP")}`
            }
        }
    }

    PanelWindow {
        id: win
        color: "transparent"
        WlrLayershell.namespace: "quickshell:osdLab"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Normal
        exclusiveZone: 0
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        // Empty input region: every click goes through to whatever is underneath
        mask: Region {}

        Loader {
            id: styleLoader
            anchors.fill: parent
        }

        LabCaption {
            anchors {
                top: parent.top
                left: parent.left
                margins: 20
            }
            osd: lab
            number: root.currentNumber
            total: root.catalog.length
            name: root.current?.name ?? ""
            description: root.current?.en ?? ""
            progress: root.freeze !== "" ? 1 : root.styleProgress
        }
    }
}
