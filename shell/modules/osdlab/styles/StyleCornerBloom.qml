pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.osdlab

// 8 · Corner Bloom — concentric quarter circles that bloom out of the bottom-right screen
// corner. A core holds the text; the coloured ring grows with the level. The fan turns the
// ring into four bands and sends ripples outwards, faster with every profile.
Item {
    id: root
    required property LabState osd
    anchors.fill: parent

    readonly property real rCore: 214
    readonly property real rMax: 380
    readonly property color accent: osd.isDnd && osd.dnd ? Appearance.colors.colTertiary : Appearance.colors.colPrimary

    property real level: osd.level
    Behavior on level {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveSlowSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }
    readonly property real clamped: Math.max(0, Math.min(1.04, level))

    // Staggered bloom: core first, then the ring, then the track
    property real tCore: osd.shown ? 1 : 0
    property real tTrack: osd.shown ? 1 : 0
    Behavior on tCore {
        NumberAnimation {
            duration: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatialDuration : 260
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
        }
    }
    Behavior on tTrack {
        NumberAnimation {
            duration: root.osd.shown ? 750 : 220
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveSlowSpatial : Appearance.animationCurves.emphasizedAccel
        }
    }
    property real bandsOpacity: osd.isFan ? 1 : 0
    Behavior on bandsOpacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    // Ripples (fan)
    property real ripplePhase: 0
    property real rippleSpeed: osd.isFan ? [0.25, 0.45, 0.8, 1.4][osd.fanIndex] : 0.2 // cycles/s
    Behavior on rippleSpeed {
        NumberAnimation {
            duration: 600
        }
    }
    FrameAnimation {
        running: root.osd.isFan && root.tTrack > 0
        onTriggered: root.ripplePhase = (root.ripplePhase + frameTime * root.rippleSpeed) % 1
    }

    component QuarterDisc: Rectangle {
        required property real r
        // Centre sits on the corner; the window clips the other three quarters
        x: corner.width - r
        y: corner.height - r
        width: 2 * r
        height: 2 * r
        radius: r
        visible: r > 0.5
    }

    Item {
        id: corner
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        width: root.rMax + 40
        height: root.rMax + 40
        clip: true

        // Track
        QuarterDisc {
            r: root.rMax * root.tTrack
            color: Appearance.m3colors.m3surfaceContainerHigh
            border.width: 1
            border.color: Appearance.colors.colOutlineVariant
        }

        // Level ring (continuous cases)
        QuarterDisc {
            r: (root.rCore + (root.rMax - root.rCore) * root.clamped) * root.tTrack
            color: root.accent
            opacity: 1 - root.bandsOpacity
            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }

        // Fan bands
        Repeater {
            model: 4
            QuarterDisc {
                id: band
                required property int index
                readonly property real bandWidth: (root.rMax - root.rCore) / 4
                readonly property bool lit: root.osd.fanIndex >= index
                r: (root.rCore + bandWidth * (index + 1) - 3) * root.tTrack
                color: "transparent"
                border.width: Math.max(0, bandWidth - 6) * root.tTrack
                border.color: lit ? root.accent : Appearance.colors.colSecondaryContainer
                opacity: root.bandsOpacity
                Behavior on border.color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
            }
        }

        // Ripples
        Repeater {
            model: 3
            QuarterDisc {
                id: ripple
                required property int index
                readonly property real t: (root.ripplePhase + index / 3) % 1
                r: (root.rCore + (root.rMax + 30 - root.rCore) * t) * root.tTrack
                color: "transparent"
                border.width: 3
                border.color: root.accent
                opacity: root.bandsOpacity * (1 - t) * 0.7
            }
        }

        // Core
        QuarterDisc {
            id: core
            r: root.rCore * root.tCore
            color: root.osd.isDnd && root.osd.dnd ? Appearance.colors.colTertiaryContainer : Appearance.colors.colPrimaryContainer
            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
        }

        Column {
            id: texts
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.rightMargin: 40
            anchors.bottomMargin: 34
            spacing: 0
            opacity: root.tCore > 0.6 ? 1 : 0
            Behavior on opacity {
                NumberAnimation {
                    duration: 150
                }
            }
            readonly property color ink: root.osd.isDnd && root.osd.dnd ? Appearance.colors.colOnTertiaryContainer : Appearance.colors.colOnPrimaryContainer

            MaterialSymbol {
                anchors.right: parent.right
                text: root.osd.icon
                iconSize: 32
                fill: 1
                color: texts.ink
            }
            StyledText {
                anchors.right: parent.right
                text: root.osd.valueIsNumber ? `${root.osd.valueText}%` : root.osd.valueText
                color: texts.ink
                font.pixelSize: 44
                font.weight: Font.Bold
            }
            StyledText {
                anchors.right: parent.right
                text: root.osd.isFan ? root.osd.detail : root.osd.isDnd ? "Do Not Disturb" : root.osd.label
                color: texts.ink
                opacity: 0.8
                font.pixelSize: Appearance.typescale.labelLarge.size
            }
        }
    }
}
