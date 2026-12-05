import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland

import qs.modules.ii.sidebarRight.quickToggles
import qs.modules.ii.sidebarRight.quickToggles.classicStyle

import qs.modules.ii.sidebarRight.bluetoothDevices
import qs.modules.ii.sidebarRight.nightLight
import qs.modules.ii.sidebarRight.volumeMixer
import qs.modules.ii.sidebarRight.wifiNetworks

Item {
    id: root
    property int sidebarWidth: Appearance.sizes.sidebarWidth
    property int sidebarPadding: 10
    property string settingsQmlPath: Quickshell.shellPath("settings.qml")
    property bool showAudioOutputDialog: false
    property bool showAudioInputDialog: false
    property bool showBluetoothDialog: false
    property bool showNightLightDialog: false
    property bool showWifiDialog: false
    property bool editMode: false
    property alias backgroundItem: sidebarRightBackground
    // Optional user picture behind the panel (see QuickPanelBackdrop)
    readonly property bool hasBackdrop: backdrop.ready
    readonly property bool headerOnImage: backdrop.ready && !backdrop.fullPanel
    // Hug the content; overlays (tile editor, dialogs) get the full height
    readonly property bool needsFullHeight: editMode || showAudioOutputDialog || showAudioInputDialog || showBluetoothDialog || showNightLightDialog || showWifiDialog

    Connections {
        target: GlobalStates
        function onSidebarRightOpenChanged() {
            if (!GlobalStates.sidebarRightOpen) {
                root.editMode = false;
                root.showWifiDialog = false;
                root.showBluetoothDialog = false;
                root.showAudioOutputDialog = false;
                root.showAudioInputDialog = false;
            }
        }
    }

    implicitHeight: sidebarRightBackground.implicitHeight
    implicitWidth: sidebarRightBackground.implicitWidth

    StyledRectangularShadow {
        target: sidebarRightBackground
    }
    Rectangle {
        id: sidebarRightBackground

        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
        }
        height: root.needsFullHeight ? parent.height : Math.min(parent.height, contentColumn.implicitHeight + sidebarPadding * 2)
        clip: true
        Behavior on height {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }
        implicitHeight: parent.height - Appearance.sizes.hyprlandGapsOut * 2
        implicitWidth: sidebarWidth - Appearance.sizes.hyprlandGapsOut * 2
        color: Appearance.colors.colLayer0
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        radius: Appearance.rounding.screenRounding - Appearance.sizes.hyprlandGapsOut + 1

        QuickPanelBackdrop {
            id: backdrop
            cornerRadius: sidebarRightBackground.radius - 1
            panelHeight: sidebarRightBackground.height
        }

        ColumnLayout {
            id: contentColumn
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
                margins: sidebarPadding
            }
            spacing: sidebarPadding

            SidebarHeader {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Layout.topMargin: 4
                // Header picture: the row grows so the picture shows above the quick settings card
                Layout.preferredHeight: root.headerOnImage ? Math.max(implicitHeight, backdrop.headerHeight - sidebarPadding * 2 - 4) : implicitHeight
            }

            Loader {
                id: slidersLoader
                Layout.fillWidth: true
                visible: active
                // The Android 17 panel has its own sliders; the classic panel keeps the optional ones
                active: {
                    if (Config.options.sidebar.quickToggles.style === "android") return false;
                    const configQuickSliders = Config.options.sidebar.quickSliders
                    if (!configQuickSliders.enable) return false
                    if (!configQuickSliders.showMic && !configQuickSliders.showVolume && !configQuickSliders.showBrightness) return false;
                    return true;
                }
                sourceComponent: QuickSliders {}
            }

            LoaderedQuickPanelImplementation {
                styleName: "classic"
                sourceComponent: ClassicQuickPanel {}
            }

            LoaderedQuickPanelImplementation {
                styleName: "android"
                sourceComponent: AndroidQuickPanel {
                    editMode: root.editMode
                }
            }

        }

        // Android-style tile editor: covers the whole sidebar instead of pushing the content around
        Loader {
            id: editorOverlay
            anchors {
                fill: parent
                margins: sidebarPadding
            }
            z: 5
            active: root.editMode || opacity > 0
            opacity: root.editMode ? 1 : 0
            scale: root.editMode ? 1 : 0.97
            visible: opacity > 0
            Behavior on opacity {
                animation: Appearance.animation.effectsSlow.numberAnimation.createObject(this)
            }
            Behavior on scale {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }
            sourceComponent: Rectangle {
                radius: Appearance.shape.extraLarge
                color: Appearance.m3colors.m3surfaceContainer
                border.width: 1
                border.color: Appearance.colors.colOutlineVariant

                MouseArea { // Swallow clicks so they don't reach the content below
                    anchors.fill: parent
                    acceptedButtons: Qt.AllButtons
                    onWheel: wheel => wheel.accepted = true
                }

                StyledFlickable {
                    id: editorFlickable
                    anchors {
                        fill: parent
                        margins: 16
                    }
                    clip: true
                    contentHeight: qsEditor.implicitHeight
                    interactive: !qsEditor.dragging

                    QsEditor {
                        id: qsEditor
                        width: editorFlickable.width
                        columns: 4
                        spacing: 8
                        cellWidth: Math.floor((editorFlickable.width - spacing * (columns - 1)) / columns)
                        cellHeight: Appearance.sizes.qsCompactTileHeight
                        availableToggleTypes: ["network", "bluetooth", "idleInhibitor", "easyEffects", "nightLight", "darkMode", "cloudflareWarp", "gameMode", "screenSnip", "colorPicker", "onScreenKeyboard", "mic", "audio", "notifications", "powerProfile", "musicRecognition", "antiFlashbang"]
                        onDone: root.editMode = false
                    }
                }
            }
        }
    }

    ToggleDialog {
        shownPropertyString: "showAudioOutputDialog"
        dialog: VolumeDialog {
            isSink: true
        }
    }

    ToggleDialog {
        shownPropertyString: "showAudioInputDialog"
        dialog: VolumeDialog {
            isSink: false
        }
    }

    ToggleDialog {
        shownPropertyString: "showBluetoothDialog"
        dialog: BluetoothDialog {}
        onShownChanged: {
            if (!shown) {
                Bluetooth.defaultAdapter.discovering = false;
            } else {
                Bluetooth.defaultAdapter.enabled = true;
                Bluetooth.defaultAdapter.discovering = true;
            }
        }
    }

    ToggleDialog {
        shownPropertyString: "showNightLightDialog"
        dialog: NightLightDialog {}
    }

    ToggleDialog {
        shownPropertyString: "showWifiDialog"
        dialog: WifiDialog {}
        onShownChanged: {
            if (!shown) return;
            Network.enableWifi();
            Network.rescanWifi();
        }
    }

    component ToggleDialog: Loader {
        id: toggleDialogLoader
        required property string shownPropertyString
        property alias dialog: toggleDialogLoader.sourceComponent
        readonly property bool shown: root[shownPropertyString]
        anchors.fill: parent

        onShownChanged: if (shown) toggleDialogLoader.active = true;
        active: shown
        onActiveChanged: {
            if (active) {
                item.show = true;
                item.forceActiveFocus();
            }
        }
        Connections {
            target: toggleDialogLoader.item
            function onDismiss() {
                toggleDialogLoader.item.show = false
                root[toggleDialogLoader.shownPropertyString] = false;
            }
            function onVisibleChanged() {
                if (!toggleDialogLoader.item.visible && !root[toggleDialogLoader.shownPropertyString]) toggleDialogLoader.active = false;
            }
        }
    }

    component LoaderedQuickPanelImplementation: Loader {
        id: quickPanelImplLoader
        required property string styleName
        Layout.alignment: item?.Layout.alignment ?? Qt.AlignHCenter
        Layout.fillWidth: item?.Layout.fillWidth ?? false
        visible: active
        active: Config.options.sidebar.quickToggles.style === styleName
        Connections {
            target: quickPanelImplLoader.item
            function onOpenAudioOutputDialog() {
                root.showAudioOutputDialog = true;
            }
            function onOpenAudioInputDialog() {
                root.showAudioInputDialog = true;
            }
            function onOpenBluetoothDialog() {
                root.showBluetoothDialog = true;
            }
            function onOpenNightLightDialog() {
                root.showNightLightDialog = true;
            }
            function onOpenWifiDialog() {
                root.showWifiDialog = true;
            }
            function onEditRequested() {
                root.editMode = true;
            }
        }
    }

    // Android-style shade header: large clock, date and uptime; the classic panel keeps its buttons
    component SidebarHeader: RowLayout {
        spacing: 12
        // Text over the header picture uses the on-scrim color, since the picture is dimmed
        readonly property color colTitle: root.hasBackdrop ? Appearance.colors.colOnScrim : Appearance.colors.colOnLayer0
        readonly property color colSubtitle: root.hasBackdrop ? Appearance.colors.colOnScrim : Appearance.colors.colOnSurfaceVariant

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: root.headerOnImage ? Qt.AlignBottom : Qt.AlignVCenter
            Layout.bottomMargin: root.headerOnImage ? 8 : 0
            spacing: 0
            StyledText {
                text: DateTime.time
                font.family: Appearance.font.family.numbers
                font.pixelSize: Appearance.typescale.headlineLarge.size
                color: colTitle
            }
            StyledText {
                text: `${DateTime.longDate}  ·  ${Translation.tr("Up %1").arg(DateTime.uptime)}`
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: colSubtitle
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        // Classic quick toggles have no footer, so they keep the old button row
        ButtonGroup {
            visible: Config.options.sidebar.quickToggles.style !== "android"
            Layout.alignment: Qt.AlignVCenter
            color: Appearance.colors.colLayer1
            padding: 4
            QuickToggleButton {
                toggled: false
                buttonIcon: "restart_alt"
                onClicked: {
                    Quickshell.execDetached(["hyprctl", "reload"])
                    Quickshell.reload(true);
                }
                StyledToolTip {
                    text: Translation.tr("Reload Hyprland & Quickshell")
                }
            }
            QuickToggleButton {
                toggled: false
                buttonIcon: "settings"
                onClicked: {
                    GlobalStates.sidebarRightOpen = false;
                    Quickshell.execDetached(["qs", "-p", root.settingsQmlPath]);
                }
                StyledToolTip {
                    text: Translation.tr("Settings")
                }
            }
            QuickToggleButton {
                toggled: false
                buttonIcon: "power_settings_new"
                onClicked: {
                    GlobalStates.sessionOpen = true;
                }
                StyledToolTip {
                    text: Translation.tr("Session")
                }
            }
        }
    }
}
