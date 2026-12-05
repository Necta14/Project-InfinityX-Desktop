import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Dialogs
import QtQuick.Layouts

// Drag files here (or pick them) to send them to the phone. Over ADB when the phone is reachable
// that way (fast, with progress, verified), otherwise through the Phone Hub daemon (KDE Connect).
Rectangle {
    id: root
    required property var hub
    property var adb: null
    property bool compact: false

    readonly property bool fast: adb?.canFastSend ?? false
    readonly property bool dragging: drop.containsDrag

    function send(urls) {
        if (urls.length === 0)
            return;
        if (fast)
            adb.sendFiles(urls);
        else
            hub.shareUrls(urls);
    }
    function openPicker() {
        picker.open();
    }

    Layout.fillWidth: true
    implicitHeight: compact ? 96 : 128
    radius: dragging ? 40 : 28
    color: dragging ? Appearance.colors.colPrimaryContainer : Appearance.colors.colSegmentFill
    border.width: dragging ? 2 : 0
    border.color: Appearance.colors.colPrimary
    Behavior on color {
        animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
    }
    Behavior on radius {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    DropArea {
        id: drop
        anchors.fill: parent
        keys: ["text/uri-list"]
        onDropped: drop => {
            if (drop.hasUrls)
                root.send(drop.urls);
        }
    }

    RowLayout {
        anchors {
            fill: parent
            leftMargin: 18
            rightMargin: 18
        }
        spacing: 18

        Item {
            implicitWidth: root.compact ? 56 : 72
            implicitHeight: implicitWidth
            MaterialShape {
                anchors.fill: parent
                shape: root.dragging ? MaterialShape.Shape.Cookie12Sided : MaterialShape.Shape.Cookie9Sided
                color: root.dragging ? Appearance.colors.colPrimary : Appearance.colors.colSecondaryContainer
                RotationAnimation on rotation {
                    running: root.dragging
                    from: 0
                    to: 360
                    duration: 6000
                    loops: Animation.Infinite
                }
            }
            MaterialSymbol {
                anchors.centerIn: parent
                text: root.dragging ? "download" : "upload_file"
                iconSize: root.compact ? 26 : 32
                fill: root.dragging ? 1 : 0
                color: root.dragging ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSecondaryContainer
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.dragging ? Translation.tr("Drop to send to %1").arg(root.hub?.deviceName ?? "") : Translation.tr("Drop files here to send them to the phone")
                color: root.dragging ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurface
                font.pixelSize: root.compact ? Appearance.typescale.titleSmall.size : Appearance.typescale.titleMedium.size
                font.weight: Appearance.typescale.titleMedium.weight
            }
            RowLayout {
                spacing: 6
                MaterialSymbol {
                    text: root.fast ? (root.adb?.usb ? "usb" : "bolt") : "wifi"
                    iconSize: 16
                    fill: 1
                    color: root.fast ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant
                }
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.fast ? Translation.tr("Fast transfer over ADB, saved in Downloads on the phone") : Translation.tr("Sent through Phone Hub (slower; connect ADB for fast transfers)")
                    color: root.dragging ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.bodySmall.size
                }
            }
        }

        M3Button {
            variant: "filled"
            size: root.compact ? 40 : 48
            iconName: "attach_file"
            label: Translation.tr("Choose files")
            onClicked: picker.open()
        }
    }

    FileDialog {
        id: picker
        title: Translation.tr("Send to %1").arg(root.hub?.deviceName ?? "")
        fileMode: FileDialog.OpenFiles
        onAccepted: root.send(selectedFiles)
    }
}
