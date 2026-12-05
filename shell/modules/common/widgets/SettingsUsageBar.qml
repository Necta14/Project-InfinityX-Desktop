import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's UsageProgressBarPreference (storage, data usage): a big "used" figure with the
 * total next to it, over a thick rounded bar. The bar fills from empty in one second.
 * segments (optional): [{ fraction, color }] drawn side by side instead of one fill.
 */
ColumnLayout {
    id: root
    readonly property bool drawsOwnSegment: true
    property string usedText: "" // "114 GB"
    property string usedLabel: "" // "used"
    property string totalText: "" // "238 GB total"
    property real fraction: 0
    property var segments: []
    property color fillColor: Appearance.colors.colPrimary

    Layout.fillWidth: true
    spacing: 10

    RowLayout {
        Layout.fillWidth: true
        spacing: 6
        StyledText {
            text: root.usedText
            font.family: Appearance.font.family.title
            font.pixelSize: Appearance.typescale.displaySmall.size
            color: Appearance.colors.colOnSurface
        }
        StyledText {
            Layout.alignment: Qt.AlignBaseline
            visible: root.usedLabel.length > 0
            text: root.usedLabel
            font.pixelSize: Appearance.typescale.bodyLarge.size
            color: Appearance.colors.colOnSurface
        }
        Item { Layout.fillWidth: true }
        StyledText {
            Layout.alignment: Qt.AlignBaseline
            text: root.totalText
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
    Rectangle {
        id: track
        Layout.fillWidth: true
        implicitHeight: 12
        radius: 6
        color: Appearance.colors.colSecondaryContainer
        clip: true

        Rectangle { // single fill
            visible: root.segments.length === 0
            width: track.width * Math.max(0, Math.min(1, root.fraction))
            height: parent.height
            radius: parent.radius
            color: root.fillColor
            Behavior on width {
                NumberAnimation { duration: 1000; easing.type: Easing.InOutSine }
            }
        }
        Row { // categories side by side
            visible: root.segments.length > 0
            height: parent.height
            spacing: 2
            Repeater {
                model: root.segments
                delegate: Rectangle {
                    required property var modelData
                    width: Math.max(0, track.width * Math.max(0, Math.min(1, modelData.fraction)) - 2)
                    height: track.height
                    radius: 2
                    color: modelData.color
                    Behavior on width {
                        NumberAnimation { duration: 1000; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }
}
