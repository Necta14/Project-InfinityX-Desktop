import QtQuick
import QtQuick.Shapes

/**
 * Edge light, "rounded" style: a stroke all the way round the screen, corners rounded.
 * Draws one frame of the chosen effect from `progress` (0..1). Moving segments (chase, comet)
 * are dashes of the one frame path, so nothing is recomputed per frame but a dash offset.
 */
Item {
    id: root
    property color baseColor: "white"
    property real strokeWidth: 8
    property real cornerRadius: 22
    property string effect: "none"
    property real progress: 0
    property bool active: false
    property bool frozen: false

    // Frame rectangle, inset so the stroke stays inside the item
    readonly property real halfStroke: strokeWidth / 2
    readonly property real x0: halfStroke
    readonly property real y0: halfStroke
    readonly property real x1: width - halfStroke
    readonly property real y1: height - halfStroke
    readonly property real r: Math.max(0, Math.min(cornerRadius, (x1 - x0) / 2, (y1 - y0) / 2))
    readonly property real perimeter: 2 * (x1 - x0 - 2 * r) + 2 * (y1 - y0 - 2 * r) + 2 * Math.PI * r
    readonly property string frameSvg: `M ${x0 + r} ${y0} L ${x1 - r} ${y0} A ${r} ${r} 0 0 1 ${x1} ${y0 + r} `
        + `L ${x1} ${y1 - r} A ${r} ${r} 0 0 1 ${x1 - r} ${y1} L ${x0 + r} ${y1} A ${r} ${r} 0 0 1 ${x0} ${y1 - r} `
        + `L ${x0} ${y0 + r} A ${r} ${r} 0 0 1 ${x0 + r} ${y0} Z`

    readonly property real breath: (Math.sin(progress * 2 * Math.PI) + 1) / 2
    readonly property real trackAlpha: ({
        "chase": 50, "comet": 30, "sparkle": 100, "breathing": 155 + 100 * breath
    })[effect] / 255 || 1
    readonly property real trackWidth: effect === "breathing" ? strokeWidth * (0.7 + 0.6 * breath) : strokeWidth

    // Point and inward normal at distance d along the frame, clockwise from the top-left corner's end
    function pointAt(d: real): var {
        const a = x1 - x0 - 2 * r, b = y1 - y0 - 2 * r, q = Math.PI * r / 2;
        d = ((d % perimeter) + perimeter) % perimeter;
        const arc = (cx, cy, a0, len) => {
            const ang = a0 + len / r;
            return [cx + r * Math.cos(ang), cy + r * Math.sin(ang), -Math.cos(ang), -Math.sin(ang)];
        };
        if (d < a) return [x0 + r + d, y0, 0, 1];
        d -= a;
        if (d < q) return arc(x1 - r, y0 + r, -Math.PI / 2, d);
        d -= q;
        if (d < b) return [x1, y0 + r + d, -1, 0];
        d -= b;
        if (d < q) return arc(x1 - r, y1 - r, 0, d);
        d -= q;
        if (d < a) return [x1 - r - d, y1, 0, -1];
        d -= a;
        if (d < q) return arc(x0 + r, y1 - r, Math.PI / 2, d);
        d -= q;
        if (d < b) return [x0, y1 - r - d, 1, 0];
        d -= b;
        return arc(x0 + r, y0 + r, Math.PI, d);
    }

    function wavePoints(): var {
        if (effect !== "wave") return [];
        const pts = [];
        const amp = strokeWidth * 0.5;
        // Enough points that the corner arcs stay round on a big screen
        const n = Math.round(Math.max(100, Math.min(400, perimeter / 8)));
        for (let i = 0; i <= n; i++) {
            const t = i / n;
            const p = pointAt(t * perimeter);
            const off = Math.sin(progress * 2 * Math.PI + t * 4 * Math.PI) * amp;
            pts.push(Qt.point(p[0] + p[2] * off, p[1] + p[3] * off));
        }
        return pts;
    }

    // Base ring (dim for the moving effects)
    Shape {
        anchors.fill: parent
        visible: root.effect !== "wave"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(root.baseColor, root.trackAlpha)
            strokeWidth: root.trackWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathSvg { path: root.frameSvg }
        }
    }

    Shape {
        anchors.fill: parent
        visible: root.effect === "wave"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: root.baseColor
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: root.wavePoints() }
        }
    }

    // Chase: three segments of 30% of the frame, spaced evenly, riding the dash pattern
    Shape {
        anchors.fill: parent
        visible: root.effect === "chase"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            readonly property real unit: Math.max(1, root.strokeWidth)
            strokeColor: root.baseColor
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            strokeStyle: ShapePath.DashLine
            dashPattern: [root.perimeter * 0.3 / unit, root.perimeter * 0.0333 / unit]
            dashOffset: root.effect === "chase" ? (root.perimeter * 0.15 - root.progress * root.perimeter) / unit : 0
            PathSvg { path: root.frameSvg }
        }
    }

    // Comet: one solid segment, thicker, that grows out of the top-left start and runs the frame once
    Shape {
        anchors.fill: parent
        visible: root.effect === "comet"
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            readonly property real w: root.strokeWidth * 1.5
            readonly property real head: root.progress * root.perimeter
            readonly property real len: Math.max(0.01, Math.min(head, root.perimeter * 0.2))
            strokeColor: root.baseColor
            strokeWidth: w
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            strokeStyle: ShapePath.DashLine
            dashPattern: root.effect === "comet" ? [len / w, root.perimeter * 2 / w] : [1, 1]
            dashOffset: root.effect === "comet" ? -(head - len) / w : 0
            PathSvg { path: root.frameSvg }
        }
    }

    Repeater {
        model: root.effect === "sparkle" ? 20 : 0
        EdgeLightSparkle {
            id: sparkle
            required property int index
            readonly property real seed: (index * 0.6180339887) % 1
            baseColor: root.baseColor
            active: root.active
            frozen: root.frozen
            frozenLife: 0.25 + 0.5 * ((index * 0.37) % 1)
            maxSize: root.strokeWidth * 3
            // Frozen sparkles sit at fixed spots that follow the frame's size
            Connections {
                target: root
                enabled: root.frozen
                function onPerimeterChanged() { sparkle.place(sparkle.seed, sparkle.seed); }
            }
            onRespawn: place(Math.random(), Math.random())
            function place(posR: real, sizeR: real) {
                const p = root.pointAt(posR * root.perimeter);
                spotX = p[0];
                spotY = p[1];
                maxSize = root.strokeWidth * (2 + sizeR * 2);
            }
        }
    }
}
