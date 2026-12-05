pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

// The on-screen display ("Shape Shift"): a soft M3 Expressive shape near the bottom centre that morphs into a
// different shape for each case and is filled with "liquid" up to the level.
// The fan spins the shape faster with every profile.
// Outlines are continuous polar curves (no corners) and the liquid is clipped
// geometrically, so every edge is a single antialiased vector edge (no bitmap mask).
Item {
    id: root
    required property var osd // OsdState, or LabState in the OSD lab
    property real bottomGap: 96
    property alias body: body
    anchors.fill: parent

    readonly property real size: 184
    readonly property int samples: 240

    // [lobes, lobe depth, superellipse exponent (2 = round, higher = squarer)]
    readonly property var shapeSpec: {
        if (osd.isVolume)
            return osd.muted ? [0, 0, 4] : [9, 0.042, 2];
        if (osd.isBrightness)
            return [8, osd.brightness > 0.75 ? 0.082 : 0.062, 2];
        if (osd.isDnd)
            return osd.dnd ? [0, 0, 3.2] : [0, 0, 2];
        return [[3, 0.065, 2], [4, 0.085, 2], [6, 0.07, 2], [8, 0.078, 2]][Math.max(0, Math.min(3, osd.fanIndex))];
    }

    function radii(spec) {
        const n = spec[0], depth = spec[1], e = spec[2];
        const out = [];
        let max = 0;
        for (let i = 0; i < samples; i++) {
            const t = i / samples * 2 * Math.PI;
            let r = Math.pow(Math.pow(Math.abs(Math.cos(t)), e) + Math.pow(Math.abs(Math.sin(t)), e), -1 / e);
            if (e > 2)
                r *= 0.92; // keep the squarer shapes optically the same size
            else
                r *= 1 + depth * Math.cos(n * (t + Math.PI / 2));
            out.push(r);
            max = Math.max(max, r);
        }
        const k = 1 / Math.max(1, max);
        return out.map(r => r * k);
    }

    // Morph between outlines
    property var fromRadii: radii(shapeSpec)
    property var toRadii: fromRadii
    property real morph: 1
    function currentRadii() {
        return toRadii.map((r, i) => fromRadii[i] + (r - fromRadii[i]) * morph);
    }
    onShapeSpecChanged: {
        if (!toRadii)
            return;
        const now = currentRadii();
        morphAnim.stop();
        fromRadii = now;
        toRadii = radii(shapeSpec);
        morph = 0;
        morphAnim.start();
    }
    NumberAnimation {
        id: morphAnim
        target: root
        property: "morph"
        to: 1
        duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
    }

    // Geometry, in shapeBox coordinates
    property var outline: []
    property var waveBack: []
    property var waveFront: []
    property real waterY: size

    // Part of the outline below the surface y = f(x), closed along the surface
    function clipBelow(pts, f) {
        const n = pts.length;
        const g = pts.map(p => p.y - f(p.x));
        const start = g.findIndex(v => v < 0);
        if (start < 0)
            return pts.concat([pts[0]]); // completely full
        const out = [];
        let exit = null;
        const surface = (x0, x1) => {
            const steps = Math.max(1, Math.ceil(Math.abs(x1 - x0) / 3));
            for (let s = 0; s <= steps; s++) {
                const x = x0 + (x1 - x0) * s / steps;
                out.push(Qt.point(x, f(x)));
            }
        };
        let first = null;
        for (let k = 0; k < n; k++) {
            const i = (start + k) % n, j = (i + 1) % n;
            const a = pts[i], b = pts[j];
            if (g[i] >= 0)
                out.push(a);
            if ((g[i] >= 0) !== (g[j] >= 0)) {
                const t = g[i] / (g[i] - g[j]);
                const x = a.x + (b.x - a.x) * t;
                if (g[i] < 0) { // entering the liquid
                    if (exit !== null)
                        surface(exit, x);
                    else
                        first = x;
                    exit = null;
                } else {
                    exit = x;
                }
            }
        }
        if (exit !== null && first !== null)
            surface(exit, first);
        if (out.length)
            out.push(out[0]);
        return out;
    }

    function rebuild() {
        const c = size / 2, R = size / 2 - 2;
        const rr = currentRadii();
        const rot = spin * Math.PI / 180;
        const pts = rr.map((r, i) => {
            const t = i / samples * 2 * Math.PI + rot;
            return Qt.point(c + R * r * Math.cos(t), c + R * r * Math.sin(t));
        });
        outline = pts.concat([pts[0]]);

        const lv = Math.max(0, Math.min(1, level));
        if (lv <= 0.001) {
            waveBack = [];
            waveFront = [];
            waterY = size;
            return;
        }
        const full = lv >= 0.995;
        const amp = full ? 0 : 5 * Math.min(1, lv * 6, (1 - lv) * 6);
        const top = full ? -20 : size - 2 - (size - 4) * lv;
        const wave = (ph, a) => x => top + a * Math.sin(x / size * Math.PI * 2.4 + ph);
        waveBack = clipBelow(pts, wave(-phase * 0.8 + 1.7, amp * 1.4));
        waveFront = clipBelow(pts, wave(phase, amp));
        waterY = top;
    }

    readonly property color liquidColor: osd.isDnd && osd.dnd ? Appearance.colors.colTertiary : Appearance.colors.colPrimary
    readonly property color glassColor: Appearance.m3colors.m3secondaryContainer

    property real level: osd.level
    Behavior on level {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveSlowSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }

    // The fan spins the shape, faster with every profile; other cases settle back upright
    property real spinSpeed: osd.isFan ? ([40, 110, 240, 480][osd.fanIndex] ?? 0) : 0 // degrees per second
    Behavior on spinSpeed {
        NumberAnimation {
            duration: 900
            easing.type: Easing.OutCubic
        }
    }
    property real spin: 0
    property real phase: 0
    Component.onCompleted: rebuild()
    FrameAnimation {
        running: root.osd.shown || body.opacity > 0
        onTriggered: {
            if (root.osd.isFan) {
                root.spin = (root.spin + frameTime * root.spinSpeed) % 360;
            } else if (root.spin !== 0) {
                const s = root.spin > 180 ? root.spin - 360 : root.spin;
                root.spin = Math.abs(s) < 0.3 ? 0 : s * (1 - Math.min(1, frameTime * 5));
            }
            root.phase += frameTime * 3.2;
            root.rebuild();
        }
    }

    Item {
        id: body
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.bottomGap
        width: 300
        height: root.size + 16 + caption.height

        opacity: root.osd.shown ? 1 : 0
        scale: root.osd.shown ? 1 : 0.55
        transformOrigin: Item.Bottom
        Behavior on opacity {
            NumberAnimation {
                duration: root.osd.shown ? 180 : 220
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatialDuration : 260
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }

        Item {
            id: shapeBox
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.size
            height: root.size

            readonly property real pad: 32
            // Little squash on every change
            property real bump: 1
            scale: bump
            SequentialAnimation {
                id: bumpAnim
                NumberAnimation {
                    target: shapeBox
                    property: "bump"
                    to: 0.95
                    duration: 110
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: shapeBox
                    property: "bump"
                    to: 1
                    duration: Appearance.animationCurves.expressiveFastSpatialDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
                }
            }
            Connections {
                target: root.osd
                function onPulseChanged() {
                    if (root.osd.shown)
                        bumpAnim.restart();
                }
            }

            // Glass + two liquid layers, multisampled, with one soft shadow under it all
            Shape {
                id: art
                anchors.fill: parent
                preferredRendererType: Shape.GeometryRenderer
                layer.enabled: true
                layer.samples: 8
                layer.smooth: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowColor: Appearance.colors.colShadow
                    shadowOpacity: 0.55
                    shadowBlur: 0.9
                    shadowVerticalOffset: 6
                    autoPaddingEnabled: true
                }
                ShapePath {
                    strokeWidth: -1
                    fillColor: root.glassColor
                    PathPolyline {
                        path: root.outline
                    }
                }
                ShapePath {
                    strokeWidth: -1
                    fillColor: ColorUtils.mix(root.liquidColor, root.glassColor, 0.5)
                    PathPolyline {
                        path: root.waveBack
                    }
                }
                ShapePath {
                    strokeWidth: -1
                    fillColor: root.liquidColor
                    PathPolyline {
                        path: root.waveFront
                    }
                }
            }

            // Icon in two tones, split at the surface of the liquid
            MaterialSymbol {
                id: iconDry
                anchors.centerIn: parent
                text: root.osd.icon
                iconSize: 56
                fill: 1
                color: Appearance.colors.colOnSecondaryContainer
            }
            Item {
                x: 0
                y: Math.max(0, Math.min(parent.height, root.waterY))
                width: parent.width
                height: parent.height - y
                clip: true
                MaterialSymbol {
                    x: iconDry.x
                    y: iconDry.y - parent.y
                    text: root.osd.icon
                    iconSize: 56
                    fill: 1
                    color: root.osd.isDnd && root.osd.dnd ? Appearance.colors.colOnTertiary : Appearance.colors.colOnPrimary
                }
            }
        }

        // Label pill under the shape
        Rectangle {
            id: caption
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: shapeBox.bottom
            anchors.topMargin: 16
            width: captionRow.implicitWidth + 40
            height: 44
            radius: height / 2
            color: Appearance.m3colors.m3surfaceContainerHigh
            Behavior on width {
                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
            }
            clip: true

            RowLayout {
                id: captionRow
                anchors.centerIn: parent
                spacing: 10
                StyledText {
                    Layout.alignment: Qt.AlignBaseline
                    text: root.osd.label
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.labelLarge.size
                    font.weight: Font.Medium
                }
                StyledText {
                    Layout.alignment: Qt.AlignBaseline
                    text: root.osd.valueIsNumber ? `${root.osd.valueText}%` : root.osd.valueText
                    color: Appearance.colors.colOnSurface
                    font.pixelSize: Appearance.typescale.titleMedium.size
                    font.weight: Font.DemiBold
                }
                StyledText {
                    Layout.alignment: Qt.AlignBaseline
                    visible: root.osd.isFan
                    text: root.osd.detail
                    color: (root.osd.warning ?? false) ? Appearance.m3colors.m3error : Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.bodySmall.size
                }
            }
        }
    }
}
