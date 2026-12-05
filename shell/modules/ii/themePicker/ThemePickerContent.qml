pragma ComponentBehavior: Bound

// Appearance → Theme: quick wallpaper switch in Omarchy's overlapping-slice style.
// Picking a wallpaper applies its theme profile (ThemeProfiles: switchwall.sh + matugen, transparency,
// terminal opacity); E opens the live editor for that profile beside the carousel. Matugen
// colors, so a "theme" here is simply a wallpaper and its palette. No theme engine on purpose.
// Layout adapted from basecamp/omarchy shell/plugins/image-picker (MIT): skewed slices with a
// negative spacing so they overlap, the selected one expanded in the middle.

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Item {
    id: root
    // Everything visible in the picker; ThemePicker.qml hosts it in an overlay PanelWindow
    // (and test-themepicker.qml in a plain window for headless screenshots).
    signal closeRequested()
    function close(): void { root.closeRequested(); }
    property real devicePixelRatio: 1

    // Sources: <XDG pictures folder>/Wallpapers + the shell's default wallpaper + the current one if it lives elsewhere
    // The config may point at the default through ~/.config/quickshell/infinityx (a symlink to the
    // repo), so match it by its tail instead of the resolved path, or it would show up twice.
    readonly property string defaultTail: "/assets/images/default_wallpaper.png"
    readonly property string defaultWallpaper: currentWallpaper.endsWith(defaultTail) ? currentWallpaper
        : FileUtils.trimFileProtocol(Quickshell.shellPath("assets/images/default_wallpaper.png"))
    readonly property string currentWallpaper: Config.options.background.wallpaperPath
    readonly property string wallpaperFolder: `${FileUtils.trimFileProtocol(Directories.pictures)}/Wallpapers`
    property var items: []

    FolderListModel {
        id: folder
        folder: Qt.resolvedUrl(root.wallpaperFolder)
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif", "*.bmp"]
        caseSensitive: false
        showDirs: false
        sortField: FolderListModel.Name
        onCountChanged: root.rebuild()
        onStatusChanged: if (status === FolderListModel.Ready) root.rebuild()
    }

    function rebuild(): void {
        const list = [];
        for (let i = 0; i < folder.count; i++)
            list.push(FileUtils.trimFileProtocol(folder.get(i, "filePath")));
        if (!list.includes(root.defaultWallpaper))
            list.push(root.defaultWallpaper);
        if (root.currentWallpaper && !list.includes(root.currentWallpaper))
            list.unshift(root.currentWallpaper);
        root.items = list;
    }
    onCurrentWallpaperChanged: rebuild()

    function prettyName(path: string): string {
        if (path === root.defaultWallpaper)
            return "InfinityX";
        const base = path.split("/").pop().replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ").trim();
        return base.charAt(0).toUpperCase() + base.slice(1);
    }

    Item {
        id: win
        anchors.fill: parent
        // ------------------------------------------------------------ geometry (Omarchy values)
        // Live theme editor (E): the carousel makes room on the left, the editor slides in on the right
        property bool editing: false
        readonly property int editorWidth: Math.min(420, Math.round(width * 0.34))
        property real editorShift: editing ? editorWidth + 40 : 0
        Behavior on editorShift {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
            }
        }
        readonly property real availWidth: width - editorShift
        readonly property int expandedWidth: Math.min(768, availWidth - 200)
        readonly property int expandedHeight: Math.round(expandedWidth * 475 / 768)
        readonly property int sliceWidth: 108
        readonly property int sliceHeight: Math.round(expandedHeight * 0.91)
        readonly property int sliceSpacing: -30
        readonly property int skew: 28
        readonly property real step: sliceWidth + sliceSpacing
        readonly property int radius: Math.max(1, Math.ceil((availWidth - expandedWidth) / (2 * step)) + 1)

        function openEditor(): void {
            if (win.leaving || root.items.length === 0)
                return;
            win.editing = true;
            win.applySelectedLive();
        }
        // While editing, the selected theme is the live one (debounced while you browse)
        function applySelectedLive(): void {
            const path = root.items[win.selectedIndex];
            if (path && path !== root.currentWallpaper)
                ThemeProfiles.applyFull(path, true);
        }
        onSelectedIndexChanged: {
            if (win.editing)
                liveApplyTimer.restart();
            prepareTimer.restart();
        }
        // Make the transition map of the theme you stop on, so Enter starts the
        // "outline first" reveal without waiting
        Timer {
            id: prepareTimer
            interval: 450
            running: true
            onTriggered: ThemeProfiles.prepareReveal(root.items[win.selectedIndex] ?? "")
        }
        Timer {
            id: liveApplyTimer
            interval: 650
            onTriggered: win.applySelectedLive()
        }

        // Set imperatively (a binding on items/currentWallpaper looped while a theme was applied):
        // follow the wallpaper on screen until the user moves.
        property int selectedIndex: 0
        property bool userMoved: false
        function syncToCurrent(): void {
            if (!win.userMoved)
                win.selectedIndex = Math.max(0, root.items.indexOf(root.currentWallpaper));
        }
        Connections {
            target: root
            function onItemsChanged() { win.syncToCurrent(); }
        }
        property bool shown: false
        // Exit choreography: 0 → 1 after Enter. Neighbours slide outwards and fade, the chosen
        // card lifts and dissolves; the desktop then reveals the new wallpaper (Background.qml).
        property real leave: 0
        readonly property bool leaving: leaveAnim.running || leave > 0
        NumberAnimation {
            id: leaveAnim
            target: win
            property: "leave"
            to: 1
            duration: 340
            easing.type: Easing.BezierSpline
            easing.bezierCurve: [0.3, 0, 0.8, 0.15, 1, 1] // M3 emphasized accelerate
            onFinished: root.close()
        }
        Component.onCompleted: {
            win.syncToCurrent();
            shown = true;
            carousel.forceActiveFocus();
        }

        function select(i: int): void {
            const n = root.items.length;
            if (n === 0 || win.leaving)
                return;
            win.userMoved = true;
            win.selectedIndex = ((i % n) + n) % n;
        }
        function apply(): void {
            const path = root.items[win.selectedIndex];
            if (win.leaving)
                return;
            if (!path || path === root.currentWallpaper) {
                root.close();
                return;
            }
            ThemeProfiles.applyFull(path, true); // switchwall.sh → wallpaper + matugen palette + profile
            leaveAnim.start();
        }

        // Dim the desktop slightly; click outside closes
        Rectangle {
            anchors.fill: parent
            color: Appearance.m3colors.m3scrim
            opacity: (win.shown ? 0.35 : 0) * (1 - win.leave)
            Behavior on opacity { enabled: !win.leaving; NumberAnimation { duration: 200 } }
            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }
        }

        Item {
            id: card
            anchors.centerIn: parent
            width: parent.width
            height: win.expandedHeight + 130
            opacity: win.shown ? 1 : 0
            scale: win.shown ? 1 : 0.96
            Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            Behavior on scale {
                NumberAnimation {
                    duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                }
            }

            Item {
                id: carousel
                width: win.availWidth
                height: win.expandedHeight
                anchors.top: parent.top
                focus: true
                readonly property real previewX: (width - win.expandedWidth) / 2

                Keys.onPressed: event => {
                    switch (event.key) {
                    case Qt.Key_Escape:
                        if (win.editing) win.editing = false;
                        else root.close();
                        break;
                    case Qt.Key_E: win.editing ? (win.editing = false) : win.openEditor(); break;
                    case Qt.Key_Return:
                    case Qt.Key_Enter:
                    case Qt.Key_Space: win.apply(); break;
                    case Qt.Key_Left:
                    case Qt.Key_H:
                    case Qt.Key_Backtab: win.select(win.selectedIndex - 1); break;
                    case Qt.Key_Right:
                    case Qt.Key_L:
                    case Qt.Key_Tab: win.select(win.selectedIndex + 1); break;
                    case Qt.Key_Home: win.select(0); break;
                    case Qt.Key_End: win.select(root.items.length - 1); break;
                    default: return;
                    }
                    event.accepted = true;
                }

                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    property real acc: 0
                    onWheel: event => {
                        acc += (event.angleDelta.y !== 0 ? -event.angleDelta.y : event.angleDelta.x);
                        if (Math.abs(acc) >= 120) {
                            win.select(win.selectedIndex + (acc > 0 ? 1 : -1));
                            acc = 0;
                        }
                    }
                }

                Repeater {
                    model: root.items

                    delegate: Item {
                        id: slice
                        required property string modelData
                        required property int index

                        readonly property int rel: index - win.selectedIndex
                        readonly property bool selected: rel === 0
                        readonly property bool current: modelData === root.currentWallpaper
                        visible: Math.abs(rel) <= win.radius

                        // Entry: cards fan out from the middle, nearest first
                        property real intro: 0
                        SequentialAnimation on intro {
                            running: true
                            PauseAnimation { duration: 40 + Math.min(Math.abs(slice.rel), 8) * 35 }
                            NumberAnimation {
                                to: 1
                                duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                            }
                        }
                        readonly property real dir: rel === 0 ? 0 : (rel < 0 ? -1 : 1)
                        opacity: Math.min(1, intro * 1.6) * (selected ? 1 - Math.max(0, win.leave - 0.35) / 0.65 : 1 - win.leave)
                        transform: [
                            Translate {
                                x: slice.dir * ((1 - slice.intro) * -90 + win.leave * 160)
                                y: slice.selected ? (1 - slice.intro) * 40 : 0
                            },
                            Scale {
                                origin.x: slice.width / 2
                                origin.y: slice.height / 2
                                xScale: slice.selected ? 0.92 + 0.08 * slice.intro + 0.06 * win.leave : 1
                                yScale: xScale
                            }
                        ]

                        x: selected ? carousel.previewX
                            : rel < 0 ? carousel.previewX + rel * win.step
                            : carousel.previewX + win.expandedWidth + win.sliceSpacing + (rel - 1) * win.step
                        y: selected ? 0 : (win.expandedHeight - win.sliceHeight) / 2
                        width: selected ? win.expandedWidth : win.sliceWidth
                        height: selected ? win.expandedHeight : win.sliceHeight
                        z: selected ? 100 : 50 - Math.abs(rel)

                        Behavior on x {
                            NumberAnimation {
                                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                            }
                        }
                        Behavior on y {
                            NumberAnimation {
                                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                            }
                        }
                        Behavior on width {
                            NumberAnimation {
                                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                            }
                        }
                        Behavior on height {
                            NumberAnimation {
                                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                            }
                        }

                        // parallelogram corners
                        readonly property real tl: win.skew
                        readonly property real tr: width
                        readonly property real br: width - win.skew
                        readonly property real bl: 0

                        Item {
                            id: mask
                            anchors.fill: parent
                            visible: false
                            layer.enabled: true
                            Shape {
                                anchors.fill: parent
                                antialiasing: true
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    fillColor: "white"
                                    strokeColor: "transparent"
                                    startX: slice.tl; startY: 0
                                    PathLine { x: slice.tr; y: 0 }
                                    PathLine { x: slice.br; y: slice.height }
                                    PathLine { x: slice.bl; y: slice.height }
                                    PathLine { x: slice.tl; y: 0 }
                                }
                            }
                        }

                        Item {
                            anchors.fill: parent
                            layer.enabled: true
                            layer.smooth: true
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: mask
                                maskThresholdMin: 0.3
                                maskSpreadAtMin: 0.3
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: Appearance.m3colors.m3surfaceContainer
                            }
                            Image {
                                id: img
                                anchors.fill: parent
                                source: slice.visible ? Qt.resolvedUrl(slice.modelData) : ""
                                sourceSize.width: Math.ceil(768 * root.devicePixelRatio)
                                sourceSize.height: Math.ceil(475 * root.devicePixelRatio)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                smooth: true
                                opacity: status === Image.Ready ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: 180 } }
                            }
                            Rectangle { // dim the slices that aren't selected
                                anchors.fill: parent
                                color: Appearance.m3colors.m3background
                                opacity: slice.selected ? 0 : 0.42
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                            }
                        }

                        Shape { // outline
                            anchors.fill: parent
                            antialiasing: true
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                fillColor: "transparent"
                                strokeColor: slice.selected ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                                strokeWidth: slice.selected ? 3 : 1
                                startX: slice.tl; startY: 0
                                PathLine { x: slice.tr; y: 0 }
                                PathLine { x: slice.br; y: slice.height }
                                PathLine { x: slice.bl; y: slice.height }
                                PathLine { x: slice.tl; y: 0 }
                            }
                        }

                        Rectangle { // "In use" badge on the active wallpaper
                            visible: slice.current && slice.selected
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.topMargin: 14
                            anchors.rightMargin: 18
                            radius: height / 2
                            color: Appearance.colors.colPrimary
                            implicitHeight: badgeRow.implicitHeight + 8
                            implicitWidth: badgeRow.implicitWidth + 20
                            Row {
                                id: badgeRow
                                anchors.centerIn: parent
                                spacing: 4
                                MaterialSymbol {
                                    text: "check"
                                    iconSize: Appearance.font.pixelSize.normal
                                    color: Appearance.m3colors.m3onPrimary
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                                StyledText {
                                    text: Translation.tr("In use")
                                    color: Appearance.m3colors.m3onPrimary
                                    font.pixelSize: Appearance.font.pixelSize.small
                                    anchors.verticalCenter: parent.verticalCenter
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: slice.selected ? win.apply() : win.select(slice.index)
                        }
                    }
                }
            }

            // ------------------------------------------------------------ label + hints
            Column {
                anchors.top: carousel.bottom
                anchors.topMargin: 18
                anchors.horizontalCenter: carousel.horizontalCenter
                spacing: 10
                opacity: 1 - win.leave

                StyledText {
                    id: nameLabel
                    anchors.horizontalCenter: parent.horizontalCenter
                    // the name slides in with the card it belongs to
                    property real nudge: 0
                    transform: Translate { y: nameLabel.nudge * 10 }
                    Connections {
                        target: win
                        function onSelectedIndexChanged() { nameSwap.restart(); }
                    }
                    SequentialAnimation {
                        id: nameSwap
                        PropertyAction { target: nameLabel; property: "opacity"; value: 0 }
                        PropertyAction { target: nameLabel; property: "nudge"; value: 1 }
                        ParallelAnimation {
                            NumberAnimation { target: nameLabel; property: "opacity"; to: 1; duration: 220; easing.type: Easing.OutCubic }
                            NumberAnimation {
                                target: nameLabel; property: "nudge"; to: 0
                                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
                            }
                        }
                    }
                    text: root.items.length ? root.prettyName(root.items[win.selectedIndex] ?? "") : Translation.tr("No wallpapers in %1").arg(root.wallpaperFolder)
                    font.family: Appearance.font.family.expressive
                    font.pixelSize: Appearance.font.pixelSize.huge
                    font.weight: Font.DemiBold
                    color: "white"
                    style: Text.Outline
                    styleColor: ColorUtils.transparentize("black", 0.4)
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    radius: height / 2
                    color: Appearance.m3colors.m3surfaceContainer
                    border.width: 1
                    border.color: Appearance.colors.colOutlineVariant
                    implicitHeight: hints.implicitHeight + 12
                    implicitWidth: hints.implicitWidth + 28
                    StyledText {
                        id: hints
                        anchors.centerIn: parent
                        text: Translation.tr("%1 / %2   ·   ← →  Choose   ·   Enter  Apply   ·   E  %3   ·   Esc  Close").arg(win.selectedIndex + 1).arg(root.items.length).arg(win.editing ? Translation.tr("Hide editor") : Translation.tr("Edit theme"))
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: Appearance.colors.colOnLayer1
                    }
                }
            }
        }

        ThemeEditor {
            id: editor
            width: win.editorWidth
            height: Math.min(parent.height - 120, 720)
            anchors.verticalCenter: parent.verticalCenter
            x: win.width - 40 - win.editorWidth + (win.editorWidth + 80) * (1 - win.editorShift / (win.editorWidth + 40))
            visible: win.editorShift > 1
            opacity: Math.min(1, win.editorShift / (win.editorWidth + 40) * 1.4) * (1 - win.leave)
            path: root.items[win.selectedIndex] ?? ""
            title: root.prettyName(path)
            onCloseRequested: win.editing = false
        }
    }
}
