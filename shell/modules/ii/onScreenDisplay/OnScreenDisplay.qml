import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root
    property string protectionMessage: ""
    property var focusedScreen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name)

    property string currentIndicator: "volume"
    function showIndicator(id) {
        root.protectionMessage = "";
        root.currentIndicator = id;
        root.triggerOsd();
    }

    function triggerOsd() {
        GlobalStates.osdVolumeOpen = true;
        osdTimeout.restart();
    }

    OsdState {
        id: osdState
        kind: root.currentIndicator
        brightnessMonitor: Brightness.getMonitorForScreen(root.focusedScreen)
    }

    // The window outlives osdVolumeOpen a little, so the exit animation can play
    property bool windowAlive: GlobalStates.osdVolumeOpen
    Timer {
        id: lingerTimer
        interval: 320
        onTriggered: root.windowAlive = false
    }
    Connections {
        target: GlobalStates
        function onOsdVolumeOpenChanged() {
            if (GlobalStates.osdVolumeOpen) {
                lingerTimer.stop();
                root.windowAlive = true;
            } else {
                lingerTimer.restart();
            }
        }
    }

    Timer {
        id: osdTimeout
        // Mode OSDs (DND, fan) carry text to read, so they stay a little longer
        interval: root.currentIndicator === "dnd" || root.currentIndicator === "fan" ? Math.max(Config.options.osd.timeout, 2000) : Config.options.osd.timeout
        repeat: false
        running: false
        onTriggered: {
            GlobalStates.osdVolumeOpen = false;
            root.protectionMessage = "";
        }
    }

    Connections {
        target: Brightness
        function onBrightnessChanged() {
            root.protectionMessage = "";
            root.currentIndicator = "brightness";
            root.triggerOsd();
        }
    }

    Connections {
        // Listen to volume changes
        target: Audio.sink?.audio ?? null
        function onVolumeChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
        function onMutedChanged() {
            if (!Audio.ready)
                return;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    Connections {
        // Listen to protection triggers
        target: Audio
        function onSinkProtectionTriggered(reason) {
            root.protectionMessage = reason;
            root.currentIndicator = "volume";
            root.triggerOsd();
        }
    }

    Loader {
        id: osdLoader
        active: root.windowAlive

        sourceComponent: PanelWindow {
            id: osdRoot
            color: "transparent"

            // Becomes true one tick after creation, so the entrance animates
            property bool ready: false
            Component.onCompleted: Qt.callLater(() => osdRoot.ready = true)
            Binding {
                target: osdState
                property: "shown"
                value: osdRoot.ready && GlobalStates.osdVolumeOpen
            }

            Connections {
                target: root
                function onFocusedScreenChanged() {
                    osdRoot.screen = root.focusedScreen;
                }
            }

            WlrLayershell.namespace: "quickshell:onScreenDisplay"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors.bottom: true

            // Only the OSD itself takes the pointer; the rest of the window is click-through
            mask: Region {
                item: hoverArea
            }

            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0

            readonly property real bottomGap: 72 + (Config.options.bar.bottom ? Appearance.sizes.barHeight : 0)
            implicitWidth: 520
            implicitHeight: bottomGap + 340

            OsdShapeShift {
                id: shapeOsd
                osd: osdState
                bottomGap: osdRoot.bottomGap
            }

            // Pointing at the OSD dismisses it, as before
            Item {
                id: hoverArea
                x: shapeOsd.body.x
                y: shapeOsd.body.y
                width: GlobalStates.osdVolumeOpen ? shapeOsd.body.width : 0
                height: GlobalStates.osdVolumeOpen ? shapeOsd.body.height : 0
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: GlobalStates.osdVolumeOpen = false
                }
            }

            // Volume protection warning, above the shape
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: osdRoot.bottomGap + shapeOsd.body.height + 10
                implicitHeight: protectionMessageBackground.implicitHeight
                implicitWidth: protectionMessageBackground.implicitWidth
                opacity: root.protectionMessage !== "" && osdState.shown ? 1 : 0

                StyledRectangularShadow {
                    target: protectionMessageBackground
                }
                Rectangle {
                    id: protectionMessageBackground
                    anchors.centerIn: parent
                    color: Appearance.m3colors.m3error
                    property real padding: 10
                    implicitHeight: protectionMessageRowLayout.implicitHeight + padding * 2
                    implicitWidth: protectionMessageRowLayout.implicitWidth + padding * 2
                    radius: Appearance.rounding.normal

                    RowLayout {
                        id: protectionMessageRowLayout
                        anchors.centerIn: parent
                        MaterialSymbol {
                            text: "dangerous"
                            iconSize: Appearance.font.pixelSize.hugeass
                            color: Appearance.m3colors.m3onError
                        }
                        StyledText {
                            horizontalAlignment: Text.AlignHCenter
                            color: Appearance.m3colors.m3onError
                            wrapMode: Text.Wrap
                            text: root.protectionMessage
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "osdVolume"

        function trigger() {
            root.triggerOsd();
        }

        function hide() {
            GlobalStates.osdVolumeOpen = false;
        }

        function toggle() {
            GlobalStates.osdVolumeOpen = !GlobalStates.osdVolumeOpen;
        }

        function showIndicator(id: string) {
            root.showIndicator(id);
        }
    }
    GlobalShortcut {
        name: "osdVolumeTrigger"
        description: "Triggers volume OSD on press"

        onPressed: {
            root.triggerOsd();
        }
    }
    // Hardware keys can trigger these shortcuts through compositor bindings (global shortcut names below)
    GlobalShortcut {
        name: "dndToggle"
        description: "Toggles Do Not Disturb and shows it on the OSD"

        onPressed: {
            Notifications.silent = !Notifications.silent;
            root.showIndicator("dnd");
        }
    }
    GlobalShortcut {
        name: "fanCycle"
        description: "Cycles the fan profile (Silent, Normal, Fast, Ultra) and shows it on the OSD"

        onPressed: {
            Fan.cycle();
            root.showIndicator("fan");
        }
    }
    GlobalShortcut {
        name: "osdVolumeHide"
        description: "Hides volume OSD on press"

        onPressed: {
            GlobalStates.osdVolumeOpen = false;
        }
    }
}
