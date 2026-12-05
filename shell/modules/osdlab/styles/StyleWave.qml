pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.osdlab

// 6 · Wave — a wide pill at the bottom centre with an M3 Expressive wavy progress line.
// The wave gets taller with the volume, goes flat when muted or when DND silences things,
// and runs faster and tighter with every fan profile. Unrolls from a circle.
Item {
    id: root
    required property LabState osd
    anchors.fill: parent

    readonly property real pillHeight: 80
    readonly property real pillWidth: 600
    readonly property color accent: osd.isDnd && osd.dnd ? Appearance.colors.colTertiary : Appearance.colors.colPrimary

    // Wave parameters, all smoothed
    property real progress: osd.isDnd ? 1 : osd.level
    property real amplitude: {
        if (osd.isVolume)
            return osd.muted ? 0 : 2 + 8 * osd.volume;
        if (osd.isBrightness)
            return 3 + 4 * osd.brightness;
        if (osd.isDnd)
            return osd.dnd ? 0 : 6;
        return [3, 5, 7, 9][osd.fanIndex];
    }
    property real wavelength: osd.isFan ? [70, 52, 38, 26][osd.fanIndex] : osd.isBrightness ? 64 : 40
    property real speed: osd.isFan ? [2, 4, 8, 15][osd.fanIndex] : osd.isDnd && osd.dnd ? 0.6 : 4 // rad/s
    Behavior on progress {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }
    Behavior on amplitude {
        NumberAnimation {
            duration: 500
            easing.type: Easing.OutCubic
        }
    }
    Behavior on wavelength {
        NumberAnimation {
            duration: 600
            easing.type: Easing.OutCubic
        }
    }
    Behavior on speed {
        NumberAnimation {
            duration: 600
            easing.type: Easing.OutCubic
        }
    }
    property real phase: 0
    FrameAnimation {
        running: pill.opacity > 0
        onTriggered: {
            root.phase += frameTime * root.speed;
            wave.requestPaint();
        }
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.osd.shown ? 56 : 24
        height: root.pillHeight
        width: root.osd.shown ? root.pillWidth : root.pillHeight
        radius: height / 2
        color: Appearance.colors.colSurfaceContainer
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
        clip: true
        opacity: root.osd.shown ? 1 : 0

        Behavior on width {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveSlowSpatialDuration : 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveSlowSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }
        Behavior on anchors.bottomMargin {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatialDuration : 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation {
                    duration: root.osd.shown ? 0 : 160
                }
                NumberAnimation {
                    duration: 160
                }
            }
        }

        Rectangle {
            id: iconCircle
            x: 12
            anchors.verticalCenter: parent.verticalCenter
            width: 56
            height: 56
            radius: 28
            color: root.osd.isDnd && root.osd.dnd ? Appearance.colors.colTertiaryContainer : Appearance.colors.colPrimaryContainer
            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
            MaterialSymbol {
                anchors.centerIn: parent
                text: root.osd.icon
                iconSize: 28
                fill: 1
                color: root.osd.isDnd && root.osd.dnd ? Appearance.colors.colOnTertiaryContainer : Appearance.colors.colOnPrimaryContainer
            }
        }

        Item {
            id: inner
            anchors.fill: parent
            opacity: root.osd.shown ? 1 : 0
            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation {
                        duration: root.osd.shown ? 160 : 0
                    }
                    NumberAnimation {
                        duration: 160
                    }
                }
            }

            Canvas {
                id: wave
                anchors.left: parent.left
                anchors.leftMargin: 86
                anchors.right: texts.left
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                height: 40
                property color on: root.accent
                property color off: Appearance.colors.colSecondaryContainer
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.reset();
                    const w = width, cy = height / 2, lw = 6, gap = 10;
                    const p = Math.max(0, Math.min(1, root.progress));
                    const end = lw / 2 + (w - lw) * p;
                    ctx.lineCap = "round";
                    ctx.lineWidth = lw;
                    // Active, wavy part (amplitude eases in from the left end)
                    if (p > 0.001) {
                        ctx.strokeStyle = on;
                        ctx.beginPath();
                        for (let x = lw / 2; x <= end; x += 2) {
                            const ramp = Math.min(1, (x - lw / 2) / 24, (end - x) / 24 + 0.35);
                            const y = cy + root.amplitude * ramp * Math.sin(x / root.wavelength * 2 * Math.PI - root.phase);
                            if (x === lw / 2)
                                ctx.moveTo(x, y);
                            else
                                ctx.lineTo(x, y);
                        }
                        ctx.stroke();
                    }
                    // Inactive, straight track
                    const start = p > 0.001 ? end + gap : lw / 2;
                    if (start < w - lw / 2) {
                        ctx.strokeStyle = off;
                        ctx.beginPath();
                        ctx.moveTo(start, cy);
                        ctx.lineTo(w - lw / 2, cy);
                        ctx.stroke();
                    }
                    // Stop dots: end of track, plus the fan's step marks
                    ctx.fillStyle = on;
                    const dots = root.osd.isFan ? [0.25, 0.5, 0.75, 1] : [1];
                    for (const d of dots) {
                        const dx = lw / 2 + (w - lw) * d;
                        if (dx > start + 4 || d === 1 && p < 0.999) {
                            ctx.beginPath();
                            ctx.arc(Math.min(dx, w - 3), cy, 3, 0, 2 * Math.PI);
                            ctx.fill();
                        }
                    }
                }
            }

            ColumnLayout {
                id: texts
                anchors.right: parent.right
                anchors.rightMargin: 28
                anchors.verticalCenter: parent.verticalCenter
                width: 120
                spacing: -2
                StyledText {
                    Layout.alignment: Qt.AlignRight
                    text: root.osd.valueIsNumber ? `${root.osd.valueText}%` : root.osd.valueText
                    color: Appearance.colors.colOnSurface
                    font.pixelSize: Appearance.typescale.headlineSmall.size
                    font.weight: Font.DemiBold
                }
                StyledText {
                    Layout.alignment: Qt.AlignRight
                    text: root.osd.isFan ? root.osd.detail : root.osd.isDnd ? "Do Not Disturb" : root.osd.label
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.labelMedium.size
                }
            }
        }
    }
}
