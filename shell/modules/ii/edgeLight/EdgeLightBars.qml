import QtQuick
import QtQuick.Shapes

/**
 * Edge light, "default" style: a bar down the left edge and one down the right edge.
 * Draws one frame of the chosen effect from `progress` (0..1); owns no timers except the
 * sparkles' own. Rectangles are used wherever a bar is straight; only the wave needs a Shape.
 */
Item {
    id: root
    property color baseColor: "white"
    property real strokeWidth: 8
    property string effect: "none"
    property real progress: 0
    property bool active: false
    property bool frozen: false

    readonly property real halfStroke: strokeWidth / 2
    readonly property var barCenters: [halfStroke, width - halfStroke]
    // Breathing: 0..1 and back, whole cycle per progress turn
    readonly property real breath: (Math.sin(progress * 2 * Math.PI) + 1) / 2
    readonly property real trackAlpha: ({
        "chase": 50, "comet": 30, "sparkle": 100, "breathing": 155 + 100 * breath
    })[effect] / 255 || 1
    readonly property real trackWidth: effect === "breathing" ? strokeWidth * (0.7 + 0.6 * breath) : strokeWidth
    // The phone uses 5% of the width; capped so a wide monitor does not get a huge swell
    readonly property real waveAmplitude: Math.min(width * 0.05, strokeWidth * 2.5)

    // Dim track under the effect (not under the wave, which draws its own full-strength line)
    Repeater {
        model: root.effect === "wave" ? 0 : 2
        Rectangle {
            required property int index
            width: root.trackWidth
            height: root.height
            x: root.barCenters[index] - width / 2
            color: Qt.alpha(root.baseColor, root.trackAlpha)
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
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: root.wavePoints(root.barCenters[0] + root.waveAmplitude) }
        }
        ShapePath {
            strokeColor: root.baseColor
            strokeWidth: root.strokeWidth
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: root.wavePoints(root.barCenters[1] - root.waveAmplitude) }
        }
    }

    // Both lines are shifted inwards by the swing so the wave stays on screen
    function wavePoints(cx: real): var {
        if (effect !== "wave") return [];
        const pts = [];
        for (let i = 0; i <= 50; i++) {
            const t = i / 50;
            pts.push(Qt.point(cx + Math.sin((progress + t) * 2 * Math.PI) * waveAmplitude, t * height));
        }
        return pts;
    }

    // Chase: three soft pulses running down both bars
    Repeater {
        model: root.effect === "chase" ? 2 : 0
        Item {
            required property int index
            x: root.barCenters[index] - root.strokeWidth / 2
            width: root.strokeWidth
            height: root.height
            clip: true
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    readonly property real trail: root.height * 0.15
                    readonly property real centerY: ((root.progress + index / 3) % 1) * root.height
                    width: root.strokeWidth
                    y: centerY - trail
                    height: trail * 2
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.alpha(root.baseColor, 0) }
                        GradientStop { position: 0.5; color: root.baseColor }
                        GradientStop { position: 1; color: Qt.alpha(root.baseColor, 0) }
                    }
                }
            }
        }
    }

    // Comet: one head with a fading tail, fatter than the bar
    Repeater {
        model: root.effect === "comet" ? 2 : 0
        Rectangle {
            required property int index
            readonly property real head: root.progress * root.height
            width: root.strokeWidth * 1.5
            x: root.barCenters[index] - width / 2
            y: Math.max(head - root.height * 0.25, 0)
            height: head - y
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.alpha(root.baseColor, 0) }
                GradientStop { position: 1; color: root.baseColor }
            }
        }
    }

    Repeater {
        model: root.effect === "sparkle" ? 15 : 0
        EdgeLightSparkle {
            id: sparkle
            required property int index
            readonly property real seed: (index * 0.6180339887) % 1
            baseColor: root.baseColor
            active: root.active
            frozen: root.frozen
            frozenLife: 0.25 + 0.5 * ((index * 0.37) % 1)
            maxSize: root.strokeWidth * 3
            // Frozen sparkles sit at fixed spots that follow the item's size
            Connections {
                target: root
                enabled: root.frozen
                function onHeightChanged() { sparkle.place(sparkle.seed, (sparkle.index % 2) === 0, sparkle.seed); }
                function onWidthChanged() { sparkle.place(sparkle.seed, (sparkle.index % 2) === 0, sparkle.seed); }
            }
            onRespawn: place(Math.random(), Math.random() < 0.5, Math.random())
            function place(r: real, left: bool, sizeR: real) {
                spotX = root.barCenters[left ? 0 : 1];
                spotY = r * root.height;
                maxSize = root.strokeWidth * (2 + sizeR * 2);
            }
        }
    }
}
