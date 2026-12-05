import qs.modules.common
import QtQuick
import QtQuick.Controls

/**
 * Material 3 Expressive switch. See https://m3.material.io/components/switch/specs
 * Track 52x32, outline 2. Thumb 16 (off) / 24 (on) / 28 (pressed).
 * With icons the thumb is always 24 and carries a 16px check / close glyph.
 */
Switch {
    id: root
    property real scale: 1
    property bool showCheckIcon: true // Android 16/17: check glyph on the selected thumb
    property bool showIcons: false // Also show a close glyph on the unselected thumb (thumb stays 24)
    implicitHeight: 32 * root.scale
    implicitWidth: 52 * root.scale
    property color activeColor: Appearance?.colors.colPrimary ?? "#685496"
    property color inactiveColor: Appearance?.colors.colSurfaceContainerHighest ?? "#45464F"

    readonly property bool pressedState: root.pressed || root.down
    readonly property bool thumbHasIcon: root.checked ? (root.showCheckIcon || root.showIcons) : root.showIcons
    readonly property real thumbSize: (root.pressedState ? 28 : (root.checked || root.thumbHasIcon) ? 24 : 16) * root.scale

    PointingHandInteraction {}

    // Track
    background: Rectangle {
        width: parent.width
        height: parent.height
        radius: Appearance?.shape.full ?? 9999
        color: root.checked ? root.activeColor : root.inactiveColor
        border.width: 2 * root.scale
        border.color: root.checked ? root.activeColor : Appearance.m3colors.m3outline

        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
        Behavior on border.color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }
    }

    // Thumb
    indicator: Rectangle {
        id: thumb
        width: root.thumbSize
        height: root.thumbSize
        radius: Appearance.shape.full
        color: root.checked ? Appearance.m3colors.m3onPrimary : Appearance.m3colors.m3outline
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        // Thumb stays centered in the track's end cap: 8 / 4 / 2 px inset for 16 / 24 / 28 px thumbs
        anchors.leftMargin: (root.checked ? (root.width - root.height) : 0) + (root.height - root.thumbSize) / 2

        Behavior on anchors.leftMargin {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: Appearance.animationCurves.expressiveFastSpatialDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Behavior on color {
            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
        }

        MaterialSymbol {
            anchors.centerIn: parent
            visible: opacity > 0
            opacity: root.thumbHasIcon ? 1 : 0
            text: root.checked ? "check" : "close"
            iconSize: 16 * root.scale
            fill: 1
            color: root.checked ? Appearance.m3colors.m3onPrimaryContainer : Appearance.m3colors.m3surfaceContainerHighest
            Behavior on opacity {
                animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
            }
        }
    }
}
