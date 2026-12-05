pragma ComponentBehavior: Bound
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell

/**
 * Inline Android-style Quick Settings editor.
 * Active tiles: drag to reorder, tap to switch between expanded (2 columns, label + status)
 * and compact (icon only), "−" to remove. Available tiles: "+" to add.
 * Changes are written to Config (~/.config/infinityx/config.json), so they persist.
 */
Item {
    id: root
    property int columns: 4
    property real spacing: 6
    property real cellWidth: 96
    property real cellHeight: 56
    property list<string> availableToggleTypes: []
    signal done()

    implicitHeight: contentColumn.implicitHeight

    readonly property var defaultToggles: [
        { "size": 2, "type": "network" },
        { "size": 2, "type": "bluetooth" },
        { "size": 2, "type": "audio" },
        { "size": 2, "type": "nightLight" },
        { "size": 1, "type": "idleInhibitor" },
        { "size": 1, "type": "mic" },
        { "size": 1, "type": "darkMode" },
        { "size": 1, "type": "notifications" }
    ]
    // Static labels/icons (the live models would start services just to show the editor)
    readonly property var meta: ({
        "network": { "name": Translation.tr("Internet"), "icon": "wifi" },
        "bluetooth": { "name": Translation.tr("Bluetooth"), "icon": "bluetooth" },
        "idleInhibitor": { "name": Translation.tr("Keep awake"), "icon": "coffee" },
        "easyEffects": { "name": Translation.tr("EasyEffects"), "icon": "graphic_eq" },
        "nightLight": { "name": Translation.tr("Night Light"), "icon": "bedtime" },
        "darkMode": { "name": Translation.tr("Dark Mode"), "icon": "contrast" },
        "cloudflareWarp": { "name": Translation.tr("Cloudflare WARP"), "icon": "cloud_lock" },
        "gameMode": { "name": Translation.tr("Game mode"), "icon": "gamepad" },
        "screenSnip": { "name": Translation.tr("Screen snip"), "icon": "screenshot_region" },
        "colorPicker": { "name": Translation.tr("Color picker"), "icon": "colorize" },
        "onScreenKeyboard": { "name": Translation.tr("Virtual Keyboard"), "icon": "keyboard" },
        "mic": { "name": Translation.tr("Audio input"), "icon": "mic" },
        "audio": { "name": Translation.tr("Audio output"), "icon": "volume_up" },
        "notifications": { "name": Translation.tr("Notifications"), "icon": "notifications_active" },
        "powerProfile": { "name": Translation.tr("Power Profile"), "icon": "energy_savings_leaf" },
        "musicRecognition": { "name": Translation.tr("Identify Music"), "icon": "music_note" },
        "antiFlashbang": { "name": Translation.tr("Anti-flashbang"), "icon": "flash_on" }
    })

    // Working copy (committed to Config after every finished action)
    property var working: []
    readonly property var unused: availableToggleTypes.filter(type => !working.some(t => t.type === type))
    property bool dragging: false

    property bool loaded: false
    function load() {
        const current = Config.options.sidebar.quickToggles.android.toggles ?? [];
        root.working = root.normalized(current
            .filter(t => t && root.availableToggleTypes.includes(t.type))
            .map(t => ({ type: t.type, size: t.size > 1 ? 2 : 1 })));
        root.loaded = true;
    }
    Component.onCompleted: if (Config.ready) root.load()
    Connections {
        target: Config
        function onReadyChanged() {
            if (Config.ready && !root.loaded) root.load();
        }
    }

    // Same order as the panel: expanded tiles first, compact tiles after (stable)
    function normalized(list) {
        return [...list.filter(t => t.size > 1), ...list.filter(t => t.size <= 1)];
    }
    function commit() {
        Config.options.sidebar.quickToggles.android.toggles = root.working.map(t => ({ type: t.type, size: t.size }));
    }
    function moveLive(from, to) {
        if (from === to || from < 0 || to < 0 || from >= working.length || to >= working.length) return;
        const list = working.slice();
        const [item] = list.splice(from, 1);
        list.splice(to, 0, item);
        root.working = root.normalized(list);
    }
    function moveBy(index, offset) {
        root.moveLive(index, Math.max(0, Math.min(working.length - 1, index + offset)));
        root.commit();
    }
    function removeAt(index) {
        const list = working.slice();
        list.splice(index, 1);
        root.working = list;
        root.commit();
    }
    function toggleSizeAt(index) {
        const list = working.slice();
        list[index] = { type: list[index].type, size: list[index].size > 1 ? 1 : 2 };
        root.working = root.normalized(list);
        root.commit();
    }
    function add(type) {
        root.working = [...working, { type: type, size: 1 }];
        root.commit();
    }
    function reset() {
        root.working = root.defaultToggles.filter(t => root.availableToggleTypes.includes(t.type)).map(t => ({ type: t.type, size: t.size }));
        root.commit();
    }

    ColumnLayout {
        id: contentColumn
        anchors {
            left: parent.left
            right: parent.right
        }
        spacing: 10

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                text: Translation.tr("Edit tiles")
                font.pixelSize: Appearance.typescale.titleMedium.size
                font.weight: Font.Medium
                color: Appearance.colors.colOnSurface
            }
            DialogButton {
                buttonText: Translation.tr("Reset")
                onClicked: root.reset()
            }
            RippleButton {
                implicitHeight: 40
                implicitWidth: doneText.implicitWidth + 32
                buttonRadius: height / 2
                colBackground: Appearance.colors.colPrimary
                colBackgroundHover: Appearance.colors.colPrimaryHover
                colRipple: Appearance.colors.colPrimaryActive
                onClicked: root.done()
                contentItem: StyledText {
                    id: doneText
                    horizontalAlignment: Text.AlignHCenter
                    text: Translation.tr("Done")
                    color: Appearance.colors.colOnPrimary
                    font.pixelSize: Appearance.typescale.labelLarge.size
                    font.weight: Font.Medium
                }
            }
        }

        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 4
            text: Translation.tr("Drag to reorder · Tap a tile to switch between large and small · − to remove")
            font.pixelSize: Appearance.typescale.bodySmall.size
            color: Appearance.colors.colOnSurfaceVariant
            wrapMode: Text.Wrap
        }

        // Active tiles
        Flow {
            id: activeFlow
            Layout.fillWidth: true
            spacing: root.spacing
            Repeater {
                model: ScriptModel {
                    values: root.working
                    objectProp: "type"
                }
                delegate: EditorTile {
                    required property var modelData
                    required property int index
                    type: modelData.type
                    size: modelData.size
                    tileIndex: index
                    active: true
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            implicitHeight: 1
            color: Appearance.colors.colOutlineVariant
        }

        StyledText {
            Layout.leftMargin: 4
            text: root.unused.length > 0 ? Translation.tr("Available tiles") : Translation.tr("All tiles are in use")
            font.pixelSize: Appearance.typescale.labelLarge.size
            font.weight: Font.Medium
            color: Appearance.colors.colOnSurfaceVariant
        }

        Flow {
            Layout.fillWidth: true
            spacing: root.spacing
            Repeater {
                model: ScriptModel {
                    values: root.unused.map(type => ({ type: type }))
                    objectProp: "type"
                }
                delegate: EditorTile {
                    required property var modelData
                    required property int index
                    type: modelData.type
                    size: 1
                    tileIndex: index
                    active: false
                }
            }
        }
    }

    component EditorTile: Item {
        id: slot
        property string type
        property int size: 1
        property int tileIndex: -1
        property bool active: true
        readonly property var info: root.meta[type] ?? { "name": type, "icon": "help" }

        width: root.cellWidth * size + root.spacing * (size - 1)
        height: root.cellHeight

        HoverHandler {
            id: slotHover
        }

        DropArea {
            anchors.fill: parent
            enabled: slot.active
            keys: ["qs-editor-tile"]
            onEntered: drag => {
                const from = drag.source?.dragIndex ?? -1;
                if (from >= 0 && from !== slot.tileIndex) root.moveLive(from, slot.tileIndex);
            }
        }

        Rectangle {
            id: tile
            property int dragIndex: slot.tileIndex
            width: slot.width
            height: slot.height
            radius: height / 2
            color: dragArea.drag.active ? Appearance.colors.colSecondaryContainer
                : dragArea.containsMouse ? Appearance.colors.colQsTileOffHover
                : Appearance.colors.colQsTileOff
            border.width: slot.active ? 0 : 1
            border.color: Appearance.colors.colOutlineVariant
            opacity: slot.active ? 1 : 0.85
            scale: dragArea.drag.active ? 1.05 : 1
            z: dragArea.drag.active ? 10 : 0

            Drag.active: dragArea.drag.active
            Drag.source: tile
            Drag.keys: ["qs-editor-tile"]
            Drag.hotSpot.x: width / 2
            Drag.hotSpot.y: height / 2

            Behavior on color {
                animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
            }
            Behavior on scale {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }

            states: State {
                when: dragArea.drag.active
                ParentChange {
                    target: tile
                    parent: root
                }
            }

            RowLayout {
                anchors {
                    fill: parent
                    leftMargin: slot.size > 1 ? 14 : 0
                    rightMargin: slot.size > 1 ? 14 : 0
                }
                spacing: 10
                Item { Layout.fillWidth: slot.size === 1 }
                MaterialSymbol {
                    text: slot.info.icon
                    iconSize: 24
                    color: dragArea.drag.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnQsTileOff
                }
                StyledText {
                    visible: slot.size > 1
                    Layout.fillWidth: true
                    text: slot.info.name
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.typescale.titleSmall.size
                    font.weight: Font.Medium
                    color: dragArea.drag.active ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnQsTileOff
                }
                Item { Layout.fillWidth: slot.size === 1 }
            }

            MouseArea {
                id: dragArea
                anchors.fill: parent
                readonly property bool dragActive: drag.active
                onDragActiveChanged: root.dragging = dragActive
                hoverEnabled: true
                cursorShape: slot.active ? (drag.active ? Qt.ClosedHandCursor : Qt.OpenHandCursor) : Qt.PointingHandCursor
                drag.target: slot.active ? tile : null
                drag.threshold: 6
                onClicked: {
                    if (slot.active) root.toggleSizeAt(slot.tileIndex);
                    else root.add(slot.type);
                }
                onReleased: {
                    if (!slot.active) return;
                    if (tile.Drag.active) {
                        tile.Drag.drop();
                        root.commit();
                    }
                    tile.x = 0;
                    tile.y = 0;
                }
                onWheel: event => {
                    if (!slot.active) return;
                    root.moveBy(slot.tileIndex, event.angleDelta.y < 0 ? 1 : -1);
                }
            }

            StyledToolTip {
                extraVisibleCondition: dragArea.containsMouse && slot.size === 1 && !dragArea.drag.active
                text: slot.info.name
            }
        }

        // Remove / add badge
        Rectangle {
            anchors {
                top: parent.top
                right: parent.right
                topMargin: 2
                rightMargin: slot.size > 1 ? 10 : 4
            }
            z: 5
            visible: !dragArea.drag.active
            width: 22
            height: 22
            radius: 11
            color: slot.active ? Appearance.colors.colSurfaceContainerHighest : Appearance.colors.colPrimary
            border.width: 2
            border.color: Appearance.colors.colSurfaceContainer
            MaterialSymbol {
                anchors.centerIn: parent
                text: slot.active ? "remove" : "add"
                iconSize: 16
                color: slot.active ? Appearance.colors.colOnSurface : Appearance.colors.colOnPrimary
            }
            MouseArea {
                anchors.fill: parent
                anchors.margins: -3
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (slot.active) root.removeAt(slot.tileIndex);
                    else root.add(slot.type);
                }
            }
        }

        // Keyboard-free fallback: small arrows when hovered
        Row {
            visible: slot.active && slotHover.hovered && !dragArea.drag.active && root.working.length > 1
            anchors {
                bottom: parent.bottom
                horizontalCenter: parent.horizontalCenter
                bottomMargin: 2
            }
            z: 5
            spacing: 2
            Repeater {
                model: [{ "icon": "chevron_left", "offset": -1 }, { "icon": "chevron_right", "offset": 1 }]
                delegate: Rectangle {
                    required property var modelData
                    width: 18
                    height: 18
                    radius: 9
                    color: Appearance.colors.colSurfaceContainerHighest
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: parent.modelData.icon
                        iconSize: 14
                        color: Appearance.colors.colOnSurface
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.moveBy(slot.tileIndex, parent.modelData.offset)
                    }
                }
            }
        }
    }
}
