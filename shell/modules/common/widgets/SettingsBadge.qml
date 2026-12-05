import QtQuick
import QtQuick.Shapes
import qs.modules.common
import qs.modules.common.widgets

/**
 * Category badge of the Settings home list: a 40 px shape with a 24 px glyph, drawn in the
 * icon style chosen under Settings style (see BadgePalette).
 */
Item {
    id: root
    property string key: ""
    property string icon: ""
    property real iconRotation: 0
    property real size: 40

    readonly property var look: BadgePalette.look(root.key, Appearance.colors.colPrimary)
    // Round = full circle; squarish = 15 px corners on the 40 px box
    readonly property real cornerRadius: BadgePalette.squarish ? root.size * 15 / 40 : root.size / 2

    implicitWidth: size
    implicitHeight: size

    Rectangle {
        anchors.fill: parent
        visible: root.look.hasBackground && root.look.gradient === null
        radius: root.cornerRadius
        color: root.look.fill
        border.width: root.look.borderWidth
        border.color: root.look.border
    }

    // Gradient style: top-left to bottom-right, light - base - dark
    Loader {
        anchors.fill: parent
        active: root.look.gradient !== null
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: 0
                strokeColor: "transparent"
                fillGradient: LinearGradient {
                    x1: 0
                    y1: 0
                    x2: root.size
                    y2: root.size
                    GradientStop { position: 0; color: root.look.gradient[0] }
                    GradientStop { position: 0.5; color: root.look.gradient[1] }
                    GradientStop { position: 1; color: root.look.gradient[2] }
                }
                PathRectangle {
                    width: root.size
                    height: root.size
                    radius: root.cornerRadius
                }
            }
        }
    }

    MaterialSymbol {
        anchors.centerIn: parent
        text: root.icon
        rotation: root.iconRotation
        iconSize: Math.round(root.size * 0.6)
        fill: 1
        color: root.look.icon
    }
}
