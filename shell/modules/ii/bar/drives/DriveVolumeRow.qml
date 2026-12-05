import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

/**
 * One volume (partition or unlocked LUKS container) of an external drive:
 * name, file system, free space with a usage bar, and Open / Unmount / Mount / Unlock / Repair.
 */
ColumnLayout {
    id: root
    required property var volume
    property bool driveBusy: false
    // Something opened elsewhere (file manager, terminal): the popup can close
    signal actionLaunched()

    readonly property string pendingKind: Drives.pending[volume.dev] ?? ""
    readonly property var message: Drives.messages[volume.dev] ?? null
    readonly property real usage: volume.total > 0 ? Math.min(1, volume.used / volume.total) : 0
    readonly property bool needsRepair: volume.needsRepair ?? false

    spacing: 6

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MaterialSymbol {
            iconSize: 22
            fill: root.volume.mounted ? 1 : 0
            color: root.volume.mounted ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant
            text: root.volume.locked ? "lock" : root.volume.encrypted ? "lock_open" : root.volume.mounted ? "folder" : "folder_off"
        }

        StyledText {
            Layout.fillWidth: true
            text: root.volume.name
            font.pixelSize: Appearance.typescale.bodyLarge.size
            color: Appearance.colors.colOnSurface
            elide: Text.ElideRight
            textFormat: Text.PlainText
        }

        // Actions
        MaterialLoadingIndicator {
            visible: root.pendingKind !== ""
            implicitSize: 32
            loading: visible
        }
        RowLayout {
            visible: root.pendingKind === "" && !root.driveBusy
            spacing: 4
            M3Button {
                visible: root.volume.mounted
                size: 32
                variant: "tonal"
                iconName: "folder_open"
                label: Translation.tr("Open")
                onClicked: {
                    Drives.open(root.volume.mountpoint);
                    root.actionLaunched();
                }
            }
            M3Button {
                visible: root.volume.mounted
                size: 32
                variant: "text"
                label: Translation.tr("Unmount")
                onClicked: Drives.unmount(root.volume.dev)
            }
            M3Button {
                visible: !root.volume.mounted && root.volume.mountable
                size: 32
                variant: "tonal"
                label: Translation.tr("Mount")
                onClicked: Drives.mount(root.volume.dev)
            }
            M3Button {
                visible: root.volume.locked
                size: 32
                variant: "tonal"
                iconName: "lock_open"
                label: Translation.tr("Unlock")
                onClicked: {
                    Drives.unlock(root.volume.part);
                    root.actionLaunched();
                }
            }
        }
    }

    // File system, free space, state
    StyledText {
        Layout.fillWidth: true
        Layout.leftMargin: 34
        Layout.topMargin: -6
        font.pixelSize: Appearance.typescale.bodySmall.size
        color: root.needsRepair ? Appearance.colors.colError : Appearance.colors.colOnSurfaceVariant
        elide: Text.ElideRight
        text: {
            const v = root.volume;
            const parts = [v.fsName];
            if (root.pendingKind === "mount") {
                parts.push(Translation.tr("mounting…"));
            } else if (root.pendingKind === "unmount") {
                parts.push(Translation.tr("unmounting…"));
            } else if (v.locked) {
                parts.push(Translation.tr("encrypted, locked"));
            } else if (v.mounted && v.total > 0) {
                parts.push(Translation.tr("%1 free of %2").arg(Drives.formatSize(v.avail)).arg(Drives.formatSize(v.total)));
                if (v.readOnly) parts.push(Translation.tr("read-only"));
            } else {
                parts.push(Drives.formatSize(v.size));
                if (!v.mounted && v.mountable) parts.push(Translation.tr("not mounted"));
            }
            if (v.encrypted && !v.locked) parts.push(Translation.tr("encrypted"));
            return parts.filter(p => p).join(" · ");
        }
    }

    // Usage bar
    Item {
        visible: root.volume.mounted && root.volume.total > 0
        Layout.fillWidth: true
        Layout.leftMargin: 34
        implicitHeight: 4
        Rectangle {
            anchors.fill: parent
            radius: height / 2
            color: Appearance.colors.colSecondaryContainer
        }
        Rectangle {
            width: Math.max(height, parent.width * root.usage)
            height: parent.height
            radius: height / 2
            color: root.usage > 0.9 ? Appearance.colors.colError : Appearance.colors.colPrimary
            Behavior on width {
                animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
            }
        }
    }

    // Read-only NTFS: offer the repair that fixes the "dirty" flag
    RowLayout {
        visible: root.needsRepair && root.pendingKind === ""
        Layout.fillWidth: true
        Layout.leftMargin: 34
        spacing: 8
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodySmall.size
            color: Appearance.colors.colOnSurfaceVariant
            text: Translation.tr("Opened read-only: it was marked as needing a check, usually after unplugging without ejecting.")
        }
        M3Button {
            size: 32
            variant: "outlined"
            iconName: "build"
            label: Translation.tr("Repair")
            onClicked: {
                Drives.repair(root.volume.dev);
                root.actionLaunched();
            }
        }
    }

    DriveMessage {
        Layout.fillWidth: true
        Layout.leftMargin: 34
        message: root.message
        onDismissed: Drives.dismissMessage(root.volume.dev)
    }
}
