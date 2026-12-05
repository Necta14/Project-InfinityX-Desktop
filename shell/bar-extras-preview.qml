//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

// Development tool: the network traffic widget and the battery bar on bar-coloured strips, in a
// plain 1280x720 window (the real bar is a layer-shell surface, which does not start in a headless
// test compositor). Every cell forces its own mode, so one screenshot is a contact sheet.
//   II_NETTRAFFIC_FAKE   "rxBytesPerSec,txBytesPerSec" for all traffic cells (default 1200000,48000)
//   II_BATTERYBAR_FAKE   battery level 0..1 used by the "charging" cells (default 0.5)
//   II_BATTERYBAR_CHARGING  1: every battery cell shows the charging state
//   II_PREVIEW_PART      "traffic" or "battery": show only that half (default both)
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.bar

ApplicationWindow {
    id: win
    visible: true
    width: 1280
    height: 720
    color: Appearance.m3colors.m3background
    onClosing: Qt.quit()

    readonly property var fakeRates: (Quickshell.env("II_NETTRAFFIC_FAKE") ?? "1200000,48000").split(",").map(Number)
    readonly property real rxFake: fakeRates[0] || 0
    readonly property real txFake: fakeRates[1] || 0
    readonly property real levelFake: Quickshell.env("II_BATTERYBAR_FAKE") ? Number(Quickshell.env("II_BATTERYBAR_FAKE")) : 0.5
    readonly property bool chargingAll: Quickshell.env("II_BATTERYBAR_CHARGING") === "1"
    readonly property string part: Quickshell.env("II_PREVIEW_PART") ?? ""

    component Cell: ColumnLayout {
        property string label
        default property alias content: strip.data
        property real stripWidth: 300
        spacing: 3
        StyledText {
            text: parent.label
            font.pixelSize: Appearance.typescale.labelSmall.size
            color: Appearance.colors.colOnSurfaceVariant
        }
        Rectangle {
            id: strip
            implicitWidth: parent.stripWidth
            implicitHeight: Appearance.sizes.baseBarHeight
            color: Appearance.colors.colLayer0
        }
    }

    component Traffic: Cell {
        id: cell
        property int mode: 3
        property int units: 4
        property string layoutStyle: "stacked"
        property bool autoHide: false
        property bool hideArrows: false
        property real rx: win.rxFake
        property real tx: win.txFake
        NetworkTrafficWidget {
            anchors.centerIn: parent
            live: false
            rx: cell.rx
            tx: cell.tx
            mode: cell.mode
            units: cell.units
            layoutStyle: cell.layoutStyle
            autoHide: cell.autoHide
            hideArrows: cell.hideArrows
        }
    }

    component Battery: Cell {
        id: cell
        property real level: 0.5
        property bool charging: win.chargingAll
        property int style: 0
        property int thickness: 4
        property bool blend: true
        property bool animate: true
        property bool reverse: false
        stripWidth: 400
        BatteryBar {
            anchors { left: parent.left; right: parent.right; top: parent.top }
            level: cell.level
            charging: cell.charging
            style: cell.style
            thickness: cell.thickness
            blendColors: cell.blend
            blendReverse: cell.reverse
            animate: cell.animate
        }
    }

    ColumnLayout {
        anchors { fill: parent; margins: 16 }
        spacing: 10

        GridLayout {
            visible: win.part !== "battery"
            columns: 4
            columnSpacing: 14
            rowSpacing: 8
            Traffic { label: "both, stacked, auto" }
            Traffic { label: "both, single line, auto"; layoutStyle: "single"; stripWidth: 360 }
            Traffic { label: "download only, auto"; mode: 2 }
            Traffic { label: "upload only, auto"; mode: 1 }
            Traffic { label: "both, stacked, kb/s"; units: 0 }
            Traffic { label: "both, stacked, Mb/s"; units: 1 }
            Traffic { label: "both, stacked, kB/s"; units: 2 }
            Traffic { label: "both, stacked, MB/s"; units: 3 }
            Traffic { label: "hide arrows, stacked"; hideArrows: true }
            Traffic { label: "idle (0 B/s), arrows dimmed"; rx: 0; tx: 0 }
            Traffic { label: "auto-hide + idle: pill hidden"; rx: 0; tx: 0; autoHide: true }
            Traffic { label: "fast: 123 MB/s down, 9.6 MB/s up"; rx: 123400000; tx: 9600000 }
        }

        GridLayout {
            visible: win.part !== "traffic"
            columns: 3
            columnSpacing: 14
            rowSpacing: 4
            Battery { label: "100%"; level: 1 }
            Battery { label: "80%"; level: 0.8 }
            Battery { label: "50%"; level: 0.5 }
            Battery { label: "35%"; level: 0.35 }
            Battery { label: "15% (low)"; level: 0.15 }
            Battery { label: "5%"; level: 0.05 }
            Battery { label: "center mirrored 50%"; level: 0.5; style: 1 }
            Battery { label: "reversed 50%"; level: 0.5; style: 2 }
            Battery { label: "blend reversed 50%"; level: 0.5; reverse: true }
            Battery { label: "no blend 50%"; level: 0.5; blend: false }
            Battery { label: "no blend 15%"; level: 0.15; blend: false }
            Battery { label: "thickness 1px, 70%"; level: 0.7; thickness: 1 }
            Battery { label: "charging (II_BATTERYBAR_FAKE)"; level: win.levelFake; charging: true }
            Battery { label: "charging, mirrored"; level: win.levelFake; charging: true; style: 1 }
            Battery { label: "charging, reversed"; level: win.levelFake; charging: true; style: 2 }
        }
    }
}
