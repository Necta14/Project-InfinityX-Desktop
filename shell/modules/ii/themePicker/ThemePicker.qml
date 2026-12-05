pragma ComponentBehavior: Bound

// Appearance → Theme: quick wallpaper switch in Omarchy's overlapping-slice style.
// Picking a wallpaper runs switchwall.sh (Wallpapers.apply), which also regenerates the matugen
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

Scope {
    id: root

    function open(): void { GlobalStates.themePickerOpen = true; }
    function close(): void { GlobalStates.themePickerOpen = false; }
    function toggle(): void { GlobalStates.themePickerOpen = !GlobalStates.themePickerOpen; }

    IpcHandler {
        target: "themePicker"
        function toggle(): void { root.toggle(); }
        function open(): void { root.open(); }
        function close(): void { root.close(); }
    }

    GlobalShortcut {
        name: "themePickerToggle"
        description: "Toggle the theme (wallpaper) quick switch"
        onPressed: root.toggle()
    }

    Loader {
        active: GlobalStates.themePickerOpen

        sourceComponent: PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:themePicker"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            ThemePickerContent {
                anchors.fill: parent
                devicePixelRatio: win.screen?.devicePixelRatio ?? 1
                onCloseRequested: root.close()
            }
        }
    }
}
