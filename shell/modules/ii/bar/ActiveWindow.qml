import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Item {
    id: root
    readonly property HyprlandMonitor monitor: Hyprland.monitorFor(root.QsWindow.window?.screen)
    readonly property Toplevel activeWindow: ToplevelManager.activeToplevel

    property string activeWindowAddress: `0x${activeWindow?.HyprlandToplevel?.address}`
    property bool focusingThisMonitor: HyprlandData.activeWorkspace?.monitor == monitor?.name
    property var biggestWindow: HyprlandData.biggestWindowForWorkspace(HyprlandData.monitors[root.monitor?.id]?.activeWorkspace.id)

    readonly property bool hasWindow: !!(root.focusingThisMonitor && root.activeWindow?.activated && root.biggestWindow)
    readonly property string appName: root.hasWindow ? (root.activeWindow?.appId ?? "") : (root.biggestWindow?.class ?? "")
    readonly property string windowTitle: root.hasWindow ? (root.activeWindow?.title ?? "")
        : (root.biggestWindow?.title ?? Translation.tr("Workspace %1").arg(monitor?.activeWorkspace?.id ?? 1))

    // M3 Expressive pill: themed app icon + title, app name as a small overline
    implicitWidth: pill.implicitWidth
    implicitHeight: Appearance.sizes.baseBarHeight

    Rectangle {
        id: pill
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        implicitWidth: rowLayout.implicitWidth + 8 + 16
        implicitHeight: Appearance.sizes.baseBarHeight - 8
        radius: Appearance.shape.full
        color: Config.options?.bar.borderless ? "transparent" : Appearance.colors.colSurfaceContainerHigh

        RowLayout {
            id: rowLayout
            anchors {
                fill: parent
                leftMargin: 4
                rightMargin: 16
            }
            spacing: 8

            Item {
                implicitWidth: 24
                implicitHeight: 24
                ThemedAppIcon {
                    anchors.fill: parent
                    visible: root.appName.length > 0
                    iconName: visible ? AppSearch.guessIcon(root.appName) : ""
                    size: 24
                }
                Rectangle {
                    anchors.fill: parent
                    visible: root.appName.length === 0
                    radius: width / 2
                    color: Appearance.colors.colSecondaryContainer
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "desktop_windows"
                        iconSize: 15
                        fill: 1
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }

            ColumnLayout {
                id: colLayout
                Layout.fillWidth: true
                spacing: -3

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.typescale.labelSmall.size
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnSurfaceVariant
                    elide: Text.ElideRight
                    text: root.appName.length > 0 ? root.appName : Translation.tr("Desktop")
                }

                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.typescale.labelLarge.size
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnSurface
                    elide: Text.ElideRight
                    text: root.windowTitle
                }
            }
        }
    }
}
