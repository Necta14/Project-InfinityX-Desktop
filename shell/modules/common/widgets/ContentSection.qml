import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * A settings section in the Android 16/17 style: a primary-colored category title
 * above a segmented list. Every visible child row gets a card segment behind it
 * (28px outer corners on the first/last row, 4px inner corners, 2px gaps).
 * A child can opt out with `property bool drawsOwnSegment: true`.
 */
ColumnLayout {
    id: root
    property string title
    property string icon: "" // Kept for compatibility; Android section headers are text-only
    // A section nested in another section keeps its own segments instead of becoming one big row
    readonly property bool drawsOwnSegment: true
    default property alias contentData: sectionContent.data

    readonly property real outerRadius: Appearance.shape.extraLarge
    readonly property real innerRadius: Appearance.shape.extraSmall

    Layout.fillWidth: true
    spacing: 8

    StyledText {
        visible: root.title.length > 0
        Layout.leftMargin: 16
        Layout.topMargin: 4
        text: root.title
        font.pixelSize: Appearance.typescale.titleSmall.size
        font.weight: Font.Medium
        color: Appearance.colors.colPrimary
    }

    Item {
        Layout.fillWidth: true
        implicitWidth: sectionContent.implicitWidth
        implicitHeight: sectionContent.implicitHeight

        // Visible rows, in order (reading width/height keeps this binding live)
        readonly property var segments: {
            const result = [];
            const kids = sectionContent.visibleChildren;
            for (let i = 0; i < kids.length; i++) {
                const c = kids[i];
                if (c.width > 0 && c.height > 0) result.push(c);
            }
            return result;
        }

        Repeater {
            model: parent.segments
            delegate: Rectangle {
                id: segment
                required property var modelData
                required property int index
                readonly property int count: parent.segments.length
                readonly property bool isFirst: index === 0
                readonly property bool isLast: index === count - 1
                readonly property bool rowHovered: modelData.hovered ?? false
                readonly property bool rowDown: modelData.down ?? false

                visible: !(modelData.drawsOwnSegment ?? false)
                x: modelData.x
                y: modelData.y
                width: modelData.width
                height: modelData.height
                topLeftRadius: isFirst ? root.outerRadius : root.innerRadius
                topRightRadius: isFirst ? root.outerRadius : root.innerRadius
                bottomLeftRadius: isLast ? root.outerRadius : root.innerRadius
                bottomRightRadius: isLast ? root.outerRadius : root.innerRadius
                color: rowDown ? Appearance.colors.colSettingsCardActive
                    : rowHovered ? Appearance.colors.colSettingsCardHover
                    : Appearance.colors.colSettingsCard

                Behavior on color {
                    animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                }

                // Groups of rows (ConfigRow) learn that they sit directly in a section
                Binding {
                    when: segment.modelData.sectionManaged !== undefined
                    target: segment.modelData
                    property: "sectionManaged"
                    value: true
                }
                // Rows that draw their own segment (SegmentedRow) still get the group's corner shape
                Binding {
                    when: segment.modelData.segmentFirst !== undefined && segment.modelData.drawsOwnSegment === true && segment.modelData.autoSegment !== false
                    target: segment.modelData
                    property: "segmentFirst"
                    value: segment.isFirst
                }
                Binding {
                    when: segment.modelData.segmentLast !== undefined && segment.modelData.drawsOwnSegment === true && segment.modelData.autoSegment !== false
                    target: segment.modelData
                    property: "segmentLast"
                    value: segment.isLast
                }
            }
        }

        ColumnLayout {
            id: sectionContent
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
            }
            spacing: 2
        }
    }
}
