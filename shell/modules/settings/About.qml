import QtQuick
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Widgets
import Quickshell.Io
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * About, in the Infinity X style: a device card with a laptop mockup showing the wallpaper,
 * a specs card with memory/storage bars, then system details and links.
 */
ContentPage {
    id: page
    forceWidth: true

    readonly property real cardRadius: Appearance.shape.extraLargeIncreased
    readonly property color barFill: "#2CC84D"
    readonly property string wallpaperSource: (Config.options.background.wallpaperPath ?? "").length > 0
        ? `file://${FileUtils.trimFileProtocol(Config.options.background.wallpaperPath)}` : ""

    // Device facts, read once when the page opens
    property var device: ({})
    Process {
        running: true
        environment: ({ "LC_ALL": "C", "SHELL_DIR": FileUtils.trimFileProtocol(Quickshell.shellPath("")) })
        command: ["bash", "-c", "printf 'host=%s\\n' \"$(cat /etc/hostname 2>/dev/null || uname -n)\"; printf 'kernel=%s\\n' \"$(uname -r)\"; printf 'kernelfull=%s\\n' \"$(head -1 /proc/version 2>/dev/null)\"; printf 'cpu=%s\\n' \"$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//')\"; printf 'cores=%s\\n' \"$(nproc)\"; printf 'mem=%s\\n' \"$(awk '/^MemTotal:/{print $2*1024}' /proc/meminfo)\"; printf 'memavail=%s\\n' \"$(awk '/^MemAvailable:/{print $2*1024}' /proc/meminfo)\"; printf 'gpu=%s\\n' \"$(lspci 2>/dev/null | grep -iE 'vga|3d|display' | head -1 | cut -d: -f3- | sed 's/^ *//')\"; printf 'model=%s\\n' \"$(cat /sys/class/dmi/id/product_name 2>/dev/null)\"; printf 'family=%s\\n' \"$(cat /sys/class/dmi/id/product_family 2>/dev/null)\"; printf 'vendor=%s\\n' \"$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)\"; printf 'disk=%s\\n' \"$(df -B1 --output=size,used \"$HOME\" 2>/dev/null | tail -1 | xargs)\"; printf 'monitor=%s\\n' \"$(hyprctl monitors -j 2>/dev/null | jq -r '.[0] | \"\\(.width) x \\(.height), \\(.refreshRate | round) Hz\"' 2>/dev/null)\"; printf 'commit=%s\\n' \"$(git -C \"$SHELL_DIR\" log -1 --format=%h 2>/dev/null)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = {};
                text.split("\n").forEach(l => {
                    const i = l.indexOf("=");
                    if (i > 0) d[l.slice(0, i)] = l.slice(i + 1).trim();
                });
                page.device = d;
            }
        }
    }

    function gb(bytes) {
        const value = Number(bytes) / 1073741824;
        return value >= 100 ? value.toFixed(0) : value.toFixed(1);
    }
    readonly property bool usableFamily: (device.family ?? "").length > 0 && !/^(default string|to be filled|none)/i.test(device.family)
    readonly property string modelLine: [device.vendor, usableFamily ? device.family : device.model].filter(s => s && s.length > 0).join(" ")
    readonly property real memTotal: Number(device.mem ?? 0)
    readonly property real memUsed: Math.max(0, memTotal - Number(device.memavail ?? 0))
    readonly property var diskParts: (device.disk ?? "").split(" ").map(Number)
    readonly property real diskTotal: diskParts.length === 2 ? diskParts[0] : 0
    readonly property real diskUsed: diskParts.length === 2 ? diskParts[1] : 0
    readonly property string displayLine: (device.monitor ?? "").length > 0 && device.monitor !== "null"
        ? device.monitor : `${Screen.width} x ${Screen.height}`

    component Fact: ColumnLayout {
        id: fact
        property string label: ""
        property string value: ""
        property bool clickable: false
        signal clicked()
        Layout.fillWidth: true
        spacing: 0
        TapHandler {
            enabled: fact.clickable
            cursorShape: Qt.PointingHandCursor
            onTapped: fact.clicked()
        }
        StyledText {
            Layout.fillWidth: true
            text: parent.label
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
        StyledText {
            Layout.fillWidth: true
            text: parent.value.length > 0 ? parent.value : "…"
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.titleMedium.size
            font.variableAxes: ({ "wght": 620, "wdth": 100 })
            color: Appearance.colors.colOnSurface
        }
    }

    component Meter: RowLayout {
        id: meter
        property string label: ""
        property string value: ""
        property real fraction: 0
        Layout.fillWidth: true
        spacing: 12
        StyledText {
            Layout.preferredWidth: 72
            Layout.alignment: Qt.AlignBottom
            text: meter.label
            font.pixelSize: Appearance.typescale.titleMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            StyledText {
                text: meter.value.length > 0 ? meter.value : "…"
                font.pixelSize: Appearance.typescale.titleMedium.size
                font.variableAxes: ({ "wght": 620, "wdth": 100 })
                color: Appearance.colors.colOnSurface
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.maximumWidth: 300
                implicitHeight: 6
                radius: 3
                color: ColorUtils.transparentize(Appearance.colors.colOnSurface, 0.85)
                Rectangle {
                    // As on the phone: fills from empty in one second, and turns red from 85 %
                    readonly property real level: Math.max(0, Math.min(1, meter.fraction))
                    width: parent.width * level
                    height: parent.height
                    radius: parent.radius
                    color: level >= 0.85 ? (Appearance.m3colors.darkmode ? "#FF1100" : "#BA0C00") : (Appearance.m3colors.darkmode ? "#15ED19" : "#02C205")
                    Behavior on width {
                        NumberAnimation { duration: 1000; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 16

        // Device card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 268
            radius: page.cardRadius
            color: Appearance.colors.colSettingsCard

            ColumnLayout {
                anchors {
                    left: parent.left
                    top: parent.top
                    right: mockup.left
                    margins: 28
                }
                spacing: 2
                StyledText {
                    Layout.fillWidth: true
                    text: page.device.host ?? "…"
                    elide: Text.ElideRight
                    font.family: Appearance.font.family.title
                    font.pixelSize: Appearance.typescale.headlineMedium.size
                    font.variableAxes: ({ "wght": 720, "wdth": 100 })
                    color: Appearance.colors.colOnSurface
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: page.modelLine.length > 0
                    text: `(${page.modelLine})`
                    wrapMode: Text.Wrap
                    font.pixelSize: Appearance.typescale.titleMedium.size
                    color: Appearance.colors.colOnSurface
                }
            }
            StyledText {
                anchors {
                    left: parent.left
                    bottom: parent.bottom
                    right: mockup.left
                    margins: 28
                }
                text: (page.device.commit ?? "").length > 0 ? Translation.tr("%1 - Unofficial").arg(page.device.commit) : Translation.tr("Unofficial")
                elide: Text.ElideRight
                font.pixelSize: Appearance.typescale.titleLarge.size
                font.variableAxes: ({ "wght": 620, "wdth": 100 })
                color: Appearance.colors.colOnSurface
            }

            // Laptop mockup with the current wallpaper
            Item {
                id: mockup
                anchors {
                    right: parent.right
                    rightMargin: 30
                    verticalCenter: parent.verticalCenter
                }
                width: 300
                height: screenFrame.height + 14

                Rectangle {
                    id: screenFrame
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 268
                    height: 172
                    radius: 16
                    color: Appearance.m3colors.m3primaryFixed

                    ClippingRectangle {
                        anchors {
                            fill: parent
                            margins: 4
                        }
                        radius: 12
                        color: Appearance.colors.colSecondaryContainer
                        Image {
                            anchors.fill: parent
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(540, 0)
                            source: page.wallpaperSource
                        }
                    }
                }
                Rectangle { // base
                    anchors {
                        top: screenFrame.bottom
                        topMargin: 4
                        horizontalCenter: parent.horizontalCenter
                    }
                    width: parent.width
                    height: 10
                    radius: 5
                    color: Appearance.m3colors.m3primaryFixed
                }
            }
        }

        // Specs card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: specsColumn.implicitHeight + 56
            radius: page.cardRadius
            color: Appearance.colors.colSettingsCard

            ColumnLayout {
                id: specsColumn
                anchors {
                    left: parent.left
                    right: distroBadge.left
                    top: parent.top
                    margins: 28
                }
                spacing: 12

                Fact {
                    label: Translation.tr("Processor")
                    value: page.device.cpu ? `${page.device.cpu} · ${Translation.tr("%1 threads").arg(page.device.cores)}` : ""
                }
                Fact {
                    label: Translation.tr("Display")
                    value: page.displayLine
                }
                Fact {
                    label: Translation.tr("Graphics")
                    value: page.device.gpu ?? ""
                }
                Fact {
                    visible: Battery.available && (UPower.displayDevice.energyCapacity ?? 0) > 0
                    label: Translation.tr("Battery")
                    value: `${Math.round(UPower.displayDevice.energyCapacity ?? 0)} Wh`
                }
                Item { implicitHeight: 2 }
                Meter {
                    label: Translation.tr("RAM:")
                    value: page.memTotal > 0 ? `${page.gb(page.memUsed)} GB / ${page.gb(page.memTotal)} GB` : ""
                    fraction: page.memTotal > 0 ? page.memUsed / page.memTotal : 0
                }
                Meter {
                    label: Translation.tr("Disk:")
                    value: page.diskTotal > 0 ? `${page.gb(page.diskUsed)} GB / ${page.gb(page.diskTotal)} GB` : ""
                    fraction: page.diskTotal > 0 ? page.diskUsed / page.diskTotal : 0
                }
            }

            // Distro badge
            Rectangle {
                id: distroBadge
                anchors {
                    right: parent.right
                    rightMargin: 36
                    verticalCenter: parent.verticalCenter
                }
                width: 150
                height: 150
                radius: Appearance.shape.full
                color: Appearance.m3colors.m3surfaceContainerLowest
                border.width: 3
                border.color: Appearance.m3colors.m3primaryFixed

                IconImage {
                    anchors.centerIn: parent
                    implicitSize: 88
                    source: Quickshell.iconPath(SystemInfo.logo)
                }

                // The phone's version badge: shrinks while pressed, bounces when released;
                // a long press opens the easter egg (here: the system info screen in a terminal)
                NumberAnimation {
                    id: badgePress
                    target: distroBadge
                    property: "scale"
                    to: 0.85
                    duration: 200
                    easing.type: Easing.InOutSine
                }
                SequentialAnimation {
                    id: badgeRelease
                    NumberAnimation { target: distroBadge; property: "scale"; to: 1.25; duration: 200; easing.type: Easing.InOutSine }
                    NumberAnimation { target: distroBadge; property: "scale"; to: 1.0; duration: 200; easing.type: Easing.InOutSine }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    pressAndHoldInterval: 500
                    onPressed: {
                        badgeRelease.stop();
                        badgePress.restart();
                    }
                    onReleased: {
                        badgePress.stop();
                        badgeRelease.restart();
                    }
                    onCanceled: {
                        badgePress.stop();
                        badgeRelease.restart();
                    }
                    onPressAndHold: Quickshell.execDetached(["bash", "-c", "if command -v kitty >/dev/null; then exec kitty --hold fastfetch; else exec xdg-terminal-exec bash -c 'fastfetch; read -r -n1'; fi"])
                }
            }
        }

        // System card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: systemColumn.implicitHeight + 56
            radius: page.cardRadius
            color: Appearance.colors.colSettingsCard

            ColumnLayout {
                id: systemColumn
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    margins: 28
                }
                spacing: 12

                Fact {
                    label: Translation.tr("Distro")
                    value: SystemInfo.distroName
                }
                Fact { // a click switches between the short version and the full line, as on the phone
                    property bool full: false
                    label: Translation.tr("Kernel")
                    value: (full ? page.device.kernelfull : page.device.kernel) ?? ""
                    clickable: true
                    onClicked: full = !full
                }
                Fact {
                    label: Translation.tr("Uptime")
                    value: DateTime.uptime
                }
                Fact {
                    label: Translation.tr("Shell")
                    value: "Project InfinityX"
                }
            }
        }
    }

    ContentSection {
        title: Translation.tr("Credits & links")

        SegmentedRow {
            icon: "favorite"
            title: "illogical-impulse"
            subtitle: Translation.tr("The shell is a fork of end-4's dotfiles (GPLv3)")
            onClicked: Qt.openUrlExternally("https://github.com/end-4/dots-hyprland")
            MaterialSymbol {
                text: "open_in_new"
                iconSize: 20
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        SegmentedRow {
            icon: "all_inclusive"
            title: "Project Infinity X"
            subtitle: Translation.tr("The custom ROM this desktop follows (unofficial, not affiliated)")
            onClicked: Qt.openUrlExternally("https://projectinfinity-x.com/")
            MaterialSymbol {
                text: "open_in_new"
                iconSize: 20
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        SegmentedRow {
            visible: SystemInfo.homeUrl.length > 0
            icon: "language"
            title: SystemInfo.distroName
            subtitle: SystemInfo.homeUrl
            onClicked: Qt.openUrlExternally(SystemInfo.homeUrl)
            MaterialSymbol {
                text: "open_in_new"
                iconSize: 20
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        SegmentedRow {
            visible: SystemInfo.documentationUrl.length > 0
            icon: "auto_stories"
            title: Translation.tr("Documentation")
            subtitle: SystemInfo.documentationUrl
            onClicked: Qt.openUrlExternally(SystemInfo.documentationUrl)
            MaterialSymbol {
                text: "open_in_new"
                iconSize: 20
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        SegmentedRow {
            visible: SystemInfo.bugReportUrl.length > 0
            icon: "bug_report"
            title: Translation.tr("Report a Bug")
            subtitle: SystemInfo.bugReportUrl
            onClicked: Qt.openUrlExternally(SystemInfo.bugReportUrl)
            MaterialSymbol {
                text: "open_in_new"
                iconSize: 20
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
    }
}
