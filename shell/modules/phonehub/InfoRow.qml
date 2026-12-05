import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// One line of phone details: tonal icon, label, value, optional progress (segmented list row)
Rectangle {
    id: root
    property string icon
    property string label
    property string value
    property real progress: -1 // 0..1 shows a bar
    property bool first: false
    property bool last: false

    Layout.fillWidth: true
    implicitHeight: row.implicitHeight + 24
    color: Appearance.colors.colSegmentFill
    topLeftRadius: first ? 24 : 6
    topRightRadius: first ? 24 : 6
    bottomLeftRadius: last ? 24 : 6
    bottomRightRadius: last ? 24 : 6

    RowLayout {
        id: row
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: 16
            rightMargin: 18
        }
        spacing: 16
        Rectangle {
            implicitWidth: 40
            implicitHeight: 40
            radius: 14
            color: Appearance.colors.colSecondaryContainer
            MaterialSymbol {
                anchors.centerIn: parent
                text: root.icon
                iconSize: 22
                color: Appearance.colors.colOnSecondaryContainer
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 4
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: root.label
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                }
                StyledText {
                    text: root.value
                    color: Appearance.colors.colOnSurface
                    font.pixelSize: Appearance.typescale.titleSmall.size
                    font.weight: Appearance.typescale.titleSmall.weight
                }
            }
            StyledProgressBar {
                Layout.fillWidth: true
                visible: root.progress >= 0
                value: Math.max(0, root.progress)
            }
        }
    }
}
