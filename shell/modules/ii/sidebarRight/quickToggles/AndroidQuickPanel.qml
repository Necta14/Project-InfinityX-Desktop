import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth

import qs.modules.ii.sidebarRight.quickToggles.androidStyle

/**
 * Android 17 / Infinity X Quick Settings card:
 * sliders + paged 4-column tile grid + footer (expand/collapse, page dots, edit, settings, power).
 * Expanded tiles (size 2) come first, compact tiles (size 1) fill the rows below, like on Android.
 * Minimized: brightness slider + one strip of compact tiles. The height morphs smoothly between
 * the two states (expressive spatial motion) while the contents cross-fade.
 * Editing happens in a full-sidebar overlay (QsEditor), requested with editRequested().
 */
AbstractQuickPanel {
    id: root
    property bool editMode: false
    readonly property bool expanded: true // Always expanded: the sidebar now hugs its content
    function setExpanded(value) {
        Persistent.states.sidebar.quickSettings.expanded = value;
    }

    Layout.fillWidth: true
    radius: Appearance.shape.extraLarge
    color: Appearance.colors.colSurfaceContainer

    // Sizes
    property real padding: 12
    property real spacing: 8
    // 4 by default (expanded tiles take two columns, compact tiles one); 3-5 from the settings
    readonly property int columns: Math.max(3, Math.min(5, Config.options.sidebar.quickToggles.android.tileColumns ?? 4))
    readonly property int maxRowsPerPage: Math.max(1, Config.options.sidebar.quickToggles.android.maxRowsPerPage ?? 4)
    readonly property real contentWidth: width - padding * 2
    readonly property real baseCellWidth: Math.floor((contentWidth - spacing * (columns - 1)) / columns)
    readonly property real baseCellHeight: Appearance.sizes.qsTileHeight
    implicitHeight: contentColumn.implicitHeight + padding * 2

    // Toggles
    readonly property list<string> availableToggleTypes: ["network", "bluetooth", "idleInhibitor", "easyEffects", "nightLight", "darkMode", "cloudflareWarp", "gameMode", "screenSnip", "colorPicker", "onScreenKeyboard", "mic", "audio", "notifications", "powerProfile", "musicRecognition", "antiFlashbang"]
    readonly property list<var> toggles: {
        if (!Config.ready) return [];
        const list = Config.options.sidebar.quickToggles.android.toggles
            .filter(t => t && root.availableToggleTypes.includes(t.type))
            .map(t => ({ type: t.type, size: t.size > 1 ? 2 : 1 }));
        // Android order: expanded tiles first, compact tiles after (stable within each group)
        return [...list.filter(t => t.size === 2), ...list.filter(t => t.size === 1)];
    }
    readonly property list<var> toggleRows: toggleRowsForList(toggles)
    readonly property list<var> pages: {
        const result = [];
        for (let i = 0; i < toggleRows.length; i += maxRowsPerPage)
            result.push(toggleRows.slice(i, i + maxRowsPerPage));
        return result.length > 0 ? result : [[]];
    }
    readonly property int rowsOnTallestPage: Math.min(maxRowsPerPage, toggleRows.length)
    readonly property real gridHeight: rowsOnTallestPage * baseCellHeight + Math.max(0, rowsOnTallestPage - 1) * spacing
    // Minimized strip: the first four tiles as compact icon-only tiles
    readonly property list<var> stripToggles: toggles.slice(0, columns).map(t => ({ type: t.type, size: 1 }))
    readonly property real stripHeight: stripToggles.length > 0 ? Appearance.sizes.qsCompactTileHeight : 0

    function toggleRowsForList(togglesList) {
        var rows = [];
        var row = [];
        var totalSize = 0; // Total cols taken in current row
        const pending = togglesList.slice();
        while (pending.length > 0) {
            var next = 0;
            if (totalSize + pending[0].size > columns) {
                // The next tile doesn't fit: with an odd column count, fill the gap with a later compact tile
                const gap = columns - totalSize;
                const fill = pending.findIndex(t => t.size <= gap);
                if (fill < 0) {
                    rows.push(row);
                    row = [];
                    totalSize = 0;
                } else {
                    next = fill;
                }
            }
            const tile = pending.splice(next, 1)[0];
            row.push(tile);
            totalSize += tile.size;
        }
        if (row.length > 0) {
            rows.push(row);
        }
        return rows;
    }

    // Vertical drag on the card: up = minimize, down = expand
    DragHandler {
        id: dragHandler
        target: null
        xAxis.enabled: false
        property real dy: 0
        onActiveTranslationChanged: dy = activeTranslation.y
        onActiveChanged: {
            if (active) return;
            if (dy < -40 && root.expanded) root.setExpanded(false);
            else if (dy > 40 && !root.expanded) root.setExpanded(true);
            dy = 0;
        }
    }

    ColumnLayout {
        id: contentColumn
        anchors {
            fill: parent
            margins: root.padding
        }
        spacing: 12

        QuickSliders {
            Layout.fillWidth: true
            minimized: !root.expanded
        }

        // Tiles: the height morphs between strip and grid while the two layers cross-fade
        Item {
            id: tilesArea
            Layout.fillWidth: true
            implicitHeight: root.expanded ? root.gridHeight : root.stripHeight
            Behavior on implicitHeight {
                NumberAnimation {
                    duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                }
            }
            clip: true

            // Minimized strip
            QsTileRow {
                id: strip
                anchors.top: parent.top
                panel: root
                spacing: root.spacing
                cellWidth: root.baseCellWidth
                rowData: root.stripToggles
                cellHeight: Appearance.sizes.qsCompactTileHeight
                opacity: root.expanded ? 0 : 1
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.effectsSlow.numberAnimation.createObject(this)
                }
            }

            // Paged grid
            ListView {
                id: pager
                anchors {
                    top: parent.top
                    left: parent.left
                    right: parent.right
                }
                height: root.gridHeight
                opacity: root.expanded ? 1 : 0
                visible: opacity > 0
                Behavior on opacity {
                    animation: Appearance.animation.effectsSlow.numberAnimation.createObject(this)
                }
                orientation: ListView.Horizontal
                snapMode: ListView.SnapOneItem
                highlightRangeMode: ListView.StrictlyEnforceRange
                highlightMoveDuration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                boundsBehavior: Flickable.StopAtBounds
                interactive: root.pages.length > 1
                model: root.pages.length

                WheelHandler {
                    enabled: root.pages.length > 1
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => {
                        if (event.angleDelta.y < 0 || event.angleDelta.x < 0) pager.incrementCurrentIndex();
                        else pager.decrementCurrentIndex();
                    }
                }

                delegate: Column {
                    id: page
                    required property int index
                    readonly property var rows: root.pages[index] ?? []
                    width: pager.width
                    spacing: root.spacing

                    // A plain array as model: a new layout (other column count, edited tiles)
                    // rebuilds the rows instead of reshuffling reused tiles
                    Repeater {
                        model: page.rows
                        delegate: QsTileRow {
                            required property var modelData
                            panel: root
                            spacing: root.spacing
                            cellWidth: root.baseCellWidth
                            cellHeight: root.baseCellHeight
                            rowData: modelData ?? []
                        }
                    }
                }
            }
        }

        // Footer: expand/collapse, page dots, edit / settings / power
        RowLayout {
            id: footer
            Layout.fillWidth: true
            spacing: 4

            M3IconButton {
                size: 40
                variant: "standard"
                visible: false
                iconName: "expand_more"
                rotation: root.expanded ? 180 : 0
                Behavior on rotation {
                    animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                }
                onClicked: root.setExpanded(!root.expanded)
                StyledToolTip {
                    text: root.expanded ? Translation.tr("Minimize Quick Settings") : Translation.tr("Expand Quick Settings")
                }
            }

            Item {
                Layout.fillWidth: true
                implicitHeight: 8
                Row {
                    anchors.centerIn: parent
                    spacing: 6
                    opacity: (root.expanded && root.pages.length > 1) ? 1 : 0
                    visible: opacity > 0
                    Behavior on opacity {
                        animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                    }
                    Repeater {
                        model: root.pages.length
                        delegate: Rectangle {
                            required property int index
                            readonly property bool current: index === pager.currentIndex
                            width: current ? 16 : 6
                            height: 6
                            radius: 3
                            color: current ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                            Behavior on width {
                                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                            }
                            Behavior on color {
                                animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                            }
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: pager.currentIndex = index
                            }
                        }
                    }
                }
            }

            M3IconButton {
                size: 40
                variant: "standard"
                iconName: "edit"
                onClicked: root.editRequested()
                StyledToolTip {
                    text: Translation.tr("Edit tiles")
                }
            }
            M3IconButton {
                size: 40
                variant: "standard"
                iconName: "settings"
                onClicked: {
                    GlobalStates.sidebarRightOpen = false;
                    Quickshell.execDetached(["qs", "-p", Quickshell.shellPath("settings.qml")]);
                }
                StyledToolTip {
                    text: Translation.tr("Settings")
                }
            }
            M3IconButton {
                size: 40
                variant: "filled"
                iconName: "power_settings_new"
                onClicked: GlobalStates.sessionOpen = true
                StyledToolTip {
                    text: Translation.tr("Session")
                }
            }
        }
    }
}
