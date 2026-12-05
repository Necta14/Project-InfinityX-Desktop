import QtQuick
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets

/**
 * A colour option of the phone's Colors sheet: four quadrants (top-left, top-right, bottom-left,
 * bottom-right) in a 54px cell. Unselected it is a circle; selected it sits inside a 3px primary
 * ring with 18px corners and the content turns into a 12px-radius square. Colors re-tint in 500 ms.
 */
Item {
    id: root
    property var colors: [] // 4 colors: TL, TR, BL, BR
    property bool selected: false
    property real cell: 54
    readonly property alias hovered: mouse.containsMouse
    signal clicked()

    implicitWidth: cell
    implicitHeight: cell

    readonly property real inset: 7

    // Selection ring
    Rectangle {
        anchors.fill: parent
        radius: root.selected ? 18 : root.cell / 2
        color: root.selected ? Appearance.colors.colSurfaceBright : "transparent"
        border.width: root.selected ? 3 : 0
        border.color: Appearance.colors.colPrimary
        opacity: root.selected ? 1 : 0
        Behavior on opacity {
            NumberAnimation { duration: 166; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.29, 0, 0.67, 1, 1, 1] }
        }
        Behavior on radius {
            NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
        }
    }

    ClippingRectangle {
        id: face
        anchors {
            fill: parent
            margins: root.inset
        }
        radius: root.selected ? 12 : width / 2
        color: "transparent"
        scale: root.hovered && !root.selected ? 1.06 : 1
        Behavior on radius {
            NumberAnimation { duration: 200; easing.type: Easing.BezierSpline; easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] }
        }
        Behavior on scale {
            NumberAnimation { duration: 120 }
        }

        component Quadrant: Rectangle {
            required property int slot
            readonly property var palette: root.colors
            width: Math.ceil(face.width / 2)
            height: face.height / 2
            x: slot % 2 === 0 ? 0 : face.width - width
            y: slot < 2 ? 0 : face.height - height
            color: palette.length > slot ? palette[slot] : Appearance.colors.colSecondaryContainer
            Behavior on color {
                ColorAnimation { duration: 500 }
            }
        }
        Quadrant { slot: 0 }
        Quadrant { slot: 1 }
        Quadrant { slot: 2 }
        Quadrant { slot: 3 }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
