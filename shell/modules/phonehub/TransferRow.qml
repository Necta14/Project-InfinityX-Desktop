import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One transfer to the phone: file icon inside a progress ring, name, live speed / size, state
Rectangle {
    id: root
    required property var transfer
    property bool first: false
    property bool last: false

    readonly property string tstate: transfer.state // not "state": Item already has one
    readonly property bool active: tstate === "sending"

    function gb(bytes) {
        return bytes >= 1e9 ? `${(bytes / 1e9).toFixed(2)} GB` : bytes >= 1e6 ? `${(bytes / 1e6).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1e3))} KB`;
    }

    Layout.fillWidth: true
    implicitHeight: 72
    color: Appearance.colors.colSegmentFill
    topLeftRadius: first ? 24 : 6
    topRightRadius: first ? 24 : 6
    bottomLeftRadius: last ? 24 : 6
    bottomRightRadius: last ? 24 : 6

    RowLayout {
        anchors {
            fill: parent
            leftMargin: 14
            rightMargin: 18
        }
        spacing: 14

        Item {
            implicitWidth: 44
            implicitHeight: 44
            CircularProgress {
                anchors.centerIn: parent
                visible: root.tstate === "sending" || root.tstate === "queued"
                implicitSize: 44
                lineWidth: 4
                value: root.transfer.progress ?? 0
                colPrimary: Appearance.colors.colPrimary
                colSecondary: Appearance.colors.colSecondaryContainer
            }
            Rectangle {
                anchors.centerIn: parent
                visible: root.tstate === "done" || root.tstate === "failed"
                width: 44
                height: 44
                radius: 22
                color: root.tstate === "done" ? Appearance.colors.colPrimaryContainer : Appearance.colors.colErrorContainer
            }
            MaterialSymbol {
                anchors.centerIn: parent
                text: root.tstate === "done" ? "check" : root.tstate === "failed" ? "error" : root.tstate === "queued" ? "schedule" : "arrow_upward"
                iconSize: 22
                fill: 1
                color: root.tstate === "done" ? Appearance.colors.colOnPrimaryContainer : root.tstate === "failed" ? Appearance.colors.colOnErrorContainer : Appearance.colors.colPrimary
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideMiddle
                text: root.transfer.name
                color: Appearance.colors.colOnSurface
                font.pixelSize: Appearance.typescale.titleSmall.size
                font.weight: Appearance.typescale.titleSmall.weight
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: root.tstate === "sending" ? Translation.tr("%1 of %2 · %3 MB/s").arg(root.gb(root.transfer.bytes)).arg(root.gb(root.transfer.total)).arg(root.transfer.speed)
                    : root.tstate === "queued" ? Translation.tr("Waiting")
                    : root.tstate === "done" ? Translation.tr("Sent and verified · %1 · %2 MB/s").arg(root.gb(root.transfer.total)).arg(root.transfer.speed)
                    : (root.transfer.error || Translation.tr("Failed"))
                color: root.tstate === "failed" ? Appearance.colors.colError : Appearance.colors.colOnSurfaceVariant
                font.pixelSize: Appearance.typescale.bodySmall.size
            }
        }

        StyledText {
            visible: root.active
            text: `${Math.round((root.transfer.progress ?? 0) * 100)}%`
            color: Appearance.colors.colPrimary
            font.pixelSize: Appearance.typescale.titleMedium.size
            font.weight: Appearance.typescale.titleMedium.weight
        }
    }
}
