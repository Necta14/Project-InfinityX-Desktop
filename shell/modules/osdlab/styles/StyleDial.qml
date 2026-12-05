pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.osdlab

// 4 · Dial — a round gauge in the middle of the screen: a 270° arc with a handle, tick
// marks that light up and digits that count to the value. The fan splits the arc into
// four segments, one per profile. Enters with a twist.
Item {
    id: root
    required property LabState osd
    anchors.fill: parent

    readonly property real dialSize: 288
    readonly property real arcRadius: 108
    readonly property real arcWidth: 16
    readonly property real startAngle: 135
    readonly property real sweep: 270
    readonly property color accent: osd.isDnd && osd.dnd ? Appearance.colors.colTertiary : Appearance.colors.colPrimary
    readonly property color track: Appearance.colors.colSecondaryContainer

    property real level: osd.level
    Behavior on level {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveSlowSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }
    readonly property real clamped: Math.max(0, Math.min(1, level))
    property real segmentsOpacity: osd.isFan ? 1 : 0
    Behavior on segmentsOpacity {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    Item {
        id: dial
        anchors.centerIn: parent
        width: root.dialSize
        height: root.dialSize

        opacity: root.osd.shown ? 1 : 0
        scale: root.osd.shown ? 1 : 0.7
        rotation: root.osd.shown ? 0 : -50
        Behavior on opacity {
            NumberAnimation {
                duration: root.osd.shown ? 160 : 220
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatialDuration : 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }
        Behavior on rotation {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveSlowSpatialDuration : 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveSlowSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }

        StyledRectangularShadow {
            target: face
        }
        Rectangle {
            id: face
            anchors.fill: parent
            radius: width / 2
            color: Appearance.colors.colSurfaceContainer
            border.width: 1
            border.color: Appearance.colors.colOutlineVariant
        }

        // Ticks (continuous cases only)
        Canvas {
            id: ticks
            anchors.fill: parent
            opacity: 1 - root.segmentsOpacity
            property real lit: root.clamped
            property color on: root.accent
            property color off: Appearance.colors.colOutlineVariant
            onLitChanged: requestPaint()
            onOnChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const c = width / 2;
                const n = 30;
                ctx.lineCap = "round";
                for (let i = 0; i <= n; i++) {
                    const f = i / n;
                    const a = (root.startAngle + root.sweep * f) * Math.PI / 180;
                    const major = i % 5 === 0;
                    const r1 = root.arcRadius + root.arcWidth / 2 + 7;
                    const r2 = r1 + (major ? 9 : 5);
                    ctx.strokeStyle = f <= lit + 0.0001 && lit > 0 ? on : off;
                    ctx.lineWidth = major ? 3 : 2;
                    ctx.beginPath();
                    ctx.moveTo(c + r1 * Math.cos(a), c + r1 * Math.sin(a));
                    ctx.lineTo(c + r2 * Math.cos(a), c + r2 * Math.sin(a));
                    ctx.stroke();
                }
            }
        }

        // Continuous arc: track + progress
        Shape {
            anchors.fill: parent
            opacity: 1 - root.segmentsOpacity
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                // Hidden once the progress has eaten the whole track (else the round cap leaves a dot)
                strokeColor: root.sweep * (1 - root.clamped) - (root.clamped > 0 ? 12 : 0) > 2 ? root.track : "transparent"
                strokeWidth: root.arcWidth
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                PathAngleArc {
                    centerX: root.dialSize / 2
                    centerY: root.dialSize / 2
                    radiusX: root.arcRadius
                    radiusY: root.arcRadius
                    startAngle: root.startAngle + root.sweep * root.clamped + (root.clamped > 0 ? 12 : 0)
                    sweepAngle: Math.max(0.01, root.sweep * (1 - root.clamped) - (root.clamped > 0 ? 12 : 0))
                }
            }
            ShapePath {
                strokeColor: root.clamped > 0.001 ? root.accent : "transparent"
                strokeWidth: root.arcWidth
                capStyle: ShapePath.RoundCap
                fillColor: "transparent"
                PathAngleArc {
                    centerX: root.dialSize / 2
                    centerY: root.dialSize / 2
                    radiusX: root.arcRadius
                    radiusY: root.arcRadius
                    startAngle: root.startAngle
                    sweepAngle: Math.max(0.01, root.sweep * root.clamped)
                }
            }
        }

        // Fan: four segments
        Repeater {
            model: 4
            Shape {
                id: seg
                required property int index
                readonly property real gap: 10
                readonly property real segSweep: (root.sweep - 3 * gap) / 4
                readonly property bool lit: root.osd.fanIndex >= index
                property color segColor: lit ? root.accent : root.track
                property real segWidth: root.osd.fanIndex === index ? root.arcWidth + 6 : root.arcWidth
                Behavior on segColor {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
                Behavior on segWidth {
                    animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                }
                anchors.fill: parent
                opacity: root.segmentsOpacity
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: seg.segColor
                    strokeWidth: seg.segWidth
                    capStyle: ShapePath.RoundCap
                    fillColor: "transparent"
                    PathAngleArc {
                        centerX: root.dialSize / 2
                        centerY: root.dialSize / 2
                        radiusX: root.arcRadius
                        radiusY: root.arcRadius
                        startAngle: root.startAngle + seg.index * (seg.segSweep + seg.gap)
                        sweepAngle: seg.segSweep
                    }
                }
            }
        }

        // Fan: profile initials outside the segments
        Repeater {
            model: root.osd.profiles
            StyledText {
                id: initial
                required property var modelData
                required property int index
                readonly property real a: (root.startAngle + (index + 0.5) * root.sweep / 4) * Math.PI / 180
                readonly property real r: root.arcRadius + root.arcWidth / 2 + 14
                opacity: root.segmentsOpacity
                x: root.dialSize / 2 + r * Math.cos(a) - width / 2
                y: root.dialSize / 2 + r * Math.sin(a) - height / 2
                text: modelData.label[0]
                color: root.osd.fanIndex === index ? root.accent : Appearance.colors.colOnSurfaceVariant
                font.pixelSize: Appearance.typescale.labelMedium.size
                font.weight: Font.Bold
            }
        }

        // Handle at the end of the progress
        Rectangle {
            readonly property real a: (root.startAngle + root.sweep * root.clamped) * Math.PI / 180
            visible: !root.osd.isFan
            width: 30
            height: 30
            radius: 15
            x: root.dialSize / 2 + root.arcRadius * Math.cos(a) - width / 2
            y: root.dialSize / 2 + root.arcRadius * Math.sin(a) - height / 2
            color: root.accent
            border.width: 5
            border.color: face.color
        }

        // Centre
        Column {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: 4
            spacing: 0
            MaterialSymbol {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.osd.icon
                iconSize: 30
                fill: 1
                color: root.accent
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.osd.valueIsNumber ? `${Math.round(root.clamped * 100)}` : root.osd.valueText
                color: Appearance.colors.colOnSurface
                font.family: Appearance.font.family.numbers
                font.pixelSize: root.osd.valueIsNumber ? 64 : 40
                font.weight: Font.DemiBold
                font.variableAxes: ({ "wght": 600, "wdth": 100 })
            }
            StyledText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.osd.isFan ? root.osd.detail : root.osd.isDnd ? "Do Not Disturb" : root.osd.label
                color: Appearance.colors.colOnSurfaceVariant
                font.pixelSize: Appearance.typescale.labelLarge.size
            }
        }
    }
}
