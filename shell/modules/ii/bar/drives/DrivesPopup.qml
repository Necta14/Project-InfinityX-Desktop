import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

/**
 * Bar popup with the external drives: volumes, free space, open / mount / unmount, eject.
 * Closes on a click outside (focus grab), Escape, or when something opens elsewhere.
 */
PopupWindow {
    id: root
    signal closeRequested()

    readonly property real elevation: Appearance.sizes.elevationMargin
    readonly property real contentWidth: 420
    readonly property real maxHeight: (anchor.window?.screen?.height ?? 1080) - Appearance.sizes.barHeight - 48

    color: "transparent"
    visible: true
    implicitWidth: contentWidth + elevation * 2
    implicitHeight: background.height + elevation * 2

    HyprlandFocusGrab {
        active: root.visible
        windows: [root, root.anchor.window]
        onCleared: root.closeRequested()
    }

    // "X can be removed" banner after an eject
    property bool bannerShown: false
    Connections {
        target: Drives
        function onEjectSerialChanged() {
            root.bannerShown = true;
            bannerTimer.restart();
        }
    }
    Timer {
        id: bannerTimer
        interval: 6000
        onTriggered: root.bannerShown = false
    }
    Component.onCompleted: Drives.refresh()

    StyledRectangularShadow {
        target: background
        opacity: background.opacity
    }

    Rectangle {
        id: background
        focus: true
        Keys.onEscapePressed: root.closeRequested()

        x: root.elevation
        y: root.elevation
        width: root.contentWidth
        height: Math.min(root.maxHeight, content.implicitHeight + 32)
        radius: Appearance.shape.extraLarge
        color: Appearance.m3colors.m3surfaceContainer
        border.width: 1
        border.color: Appearance.colors.colLayer0Border
        clip: true

        // Entrance: fade + short slide from the bar
        opacity: 0
        transform: Translate {
            id: slide
            y: -10
        }
        Component.onCompleted: {
            opacity = 1;
            slide.y = 0;
        }
        Behavior on opacity {
            animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
        }
        Behavior on height {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        ColumnLayout {
            id: content
            anchors {
                fill: parent
                margins: 16
            }
            spacing: 12

            // Header
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 4
                spacing: 12
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    StyledText {
                        text: Translation.tr("Drives")
                        font.pixelSize: Appearance.typescale.titleLarge.size
                        color: Appearance.colors.colOnSurface
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.typescale.bodyMedium.size
                        color: Appearance.colors.colOnSurfaceVariant
                        text: {
                            if (Drives.count === 0) return Translation.tr("No external drives");
                            const drives = Drives.count === 1 ? Translation.tr("1 drive") : Translation.tr("%1 drives").arg(Drives.count);
                            if (Drives.mountedCount === 0) return Translation.tr("%1 · nothing in use").arg(drives);
                            return Translation.tr("%1 · %2 in use").arg(drives).arg(Drives.mountedCount);
                        }
                    }
                }
                M3Button {
                    visible: Drives.count > 1
                    enabled: !Drives.busy
                    size: 36
                    variant: "tonal"
                    iconName: "eject"
                    label: Translation.tr("Eject all")
                    onClicked: Drives.ejectAll()
                }
            }

            // Ejected banner
            Rectangle {
                Layout.fillWidth: true
                visible: root.bannerShown && Drives.lastEjected !== null
                implicitHeight: bannerRow.implicitHeight + 20
                radius: Appearance.shape.large
                color: Appearance.colors.colTertiaryContainer
                RowLayout {
                    id: bannerRow
                    anchors {
                        fill: parent
                        margins: 10
                        leftMargin: 14
                    }
                    spacing: 12
                    MaterialSymbol {
                        iconSize: 24
                        fill: 1
                        text: "check_circle"
                        color: Appearance.colors.colOnTertiaryContainer
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            font.pixelSize: Appearance.typescale.titleSmall.size
                            font.weight: Font.Medium
                            color: Appearance.colors.colOnTertiaryContainer
                            text: Translation.tr("%1 can be removed").arg(Drives.lastEjected?.name ?? "")
                        }
                        StyledText {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            font.pixelSize: Appearance.typescale.bodySmall.size
                            color: Appearance.colors.colOnTertiaryContainer
                            text: (Drives.lastEjected?.poweredOff ?? false) ? Translation.tr("Ejected and powered off. Unplug it whenever you like.")
                                : Translation.tr("Unmounted. You can unplug it now.")
                        }
                    }
                }
            }

            // Empty state (the last drive was just ejected)
            ColumnLayout {
                visible: Drives.count === 0
                Layout.fillWidth: true
                Layout.topMargin: 8
                Layout.bottomMargin: 8
                spacing: 8
                MaterialShapeWrappedMaterialSymbol {
                    Layout.alignment: Qt.AlignHCenter
                    implicitSize: 64
                    iconSize: 28
                    shape: MaterialShape.Shape.Cookie9Sided
                    text: "hard_drive"
                }
                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: Translation.tr("Plug in a USB drive or an SD card and it shows up here.")
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }

            // Drives
            StyledFlickable {
                id: flick
                visible: Drives.count > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredHeight: list.implicitHeight
                contentHeight: list.implicitHeight
                clip: true
                interactive: contentHeight > height

                ColumnLayout {
                    id: list
                    width: flick.width
                    spacing: 8
                    Repeater {
                        model: ScriptModel {
                            values: Drives.drives
                            objectProp: "path"
                        }
                        delegate: DriveCard {
                            required property var modelData
                            drive: modelData
                            Layout.fillWidth: true
                            onActionLaunched: root.closeRequested()
                        }
                    }
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true
                spacing: 4
                M3Button {
                    size: 36
                    variant: "text"
                    iconName: "folder_open"
                    label: Translation.tr("Files")
                    onClicked: {
                        Drives.open(`/run/media/${SystemInfo.username}`);
                        root.closeRequested();
                    }
                }
                Item {
                    Layout.fillWidth: true
                }
            }
        }
    }
}
