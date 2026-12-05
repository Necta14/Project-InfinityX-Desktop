import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell

/**
 * One external drive: icon, name, size and connection, its volumes, and Eject
 * (unmount everything, lock encrypted parts, power off).
 */
Rectangle {
    id: root
    required property var drive

    readonly property string pendingKind: Drives.pending[drive.path] ?? ""
    readonly property bool ejecting: pendingKind === "eject"
    readonly property var message: Drives.messages[drive.path] ?? null
    readonly property bool inUse: drive.mountedCount > 0
    signal actionLaunched()

    implicitHeight: content.implicitHeight + 32
    radius: Appearance.shape.large
    color: Appearance.colors.colSurfaceContainerHighest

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
            spacing: 12

            MaterialShapeWrappedMaterialSymbol {
                implicitSize: 44
                iconSize: 24
                shape: root.inUse ? MaterialShape.Shape.Cookie9Sided : MaterialShape.Shape.Circle
                color: root.inUse ? Appearance.colors.colPrimary : Appearance.colors.colSecondaryContainer
                colSymbol: root.inUse ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
                text: root.drive.icon
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: root.drive.title
                    font.pixelSize: Appearance.typescale.titleMedium.size
                    font.weight: Font.Medium
                    color: Appearance.colors.colOnSurface
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
                StyledText {
                    Layout.fillWidth: true
                    text: root.ejecting ? Translation.tr("Ejecting…") : root.drive.subtitle
                    font.pixelSize: Appearance.typescale.bodySmall.size
                    color: Appearance.colors.colOnSurfaceVariant
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }

            MaterialLoadingIndicator {
                visible: root.ejecting
                implicitSize: 36
                loading: visible
            }
            M3Button {
                visible: !root.ejecting
                size: 36
                variant: "filled"
                iconName: "eject"
                label: Translation.tr("Eject")
                onClicked: Drives.eject(root.drive.path)
            }
        }

        DriveMessage {
            Layout.fillWidth: true
            message: root.message
            onDismissed: Drives.dismissMessage(root.drive.path)
        }

        // Volumes
        Repeater {
            model: ScriptModel {
                values: root.drive.volumes
                objectProp: "dev"
            }
            delegate: ColumnLayout {
                id: volumeEntry
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: 12
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 1
                    color: Appearance.colors.colOutlineVariant
                    opacity: 0.6
                }
                DriveVolumeRow {
                    Layout.fillWidth: true
                    volume: volumeEntry.modelData
                    driveBusy: root.ejecting
                    onActionLaunched: root.actionLaunched()
                }
            }
        }

        StyledText {
            visible: root.drive.volumes.length === 0
            Layout.fillWidth: true
            text: Translation.tr("No readable volumes (empty or unformatted)")
            font.pixelSize: Appearance.typescale.bodySmall.size
            color: Appearance.colors.colOnSurfaceVariant
            wrapMode: Text.Wrap
        }
    }
}
