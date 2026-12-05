import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.modules.common

/**
 * The Infinity X edge light for a rectangle of any size: a glowing line that pulses along the
 * border (left/right bars or a rounded frame), with six motion styles and five colour modes.
 * No window code. Idle cost is nil: when nothing plays the item is invisible and every
 * animation is stopped. `play()` runs the pulses once (or forever with `loop`).
 */
Item {
    id: root

    property string style: "default" // default | rounded
    property string effect: "none" // none | breathing | wave | sparkle | chase | comet
    property string colorMode: "accent" // accent | notification | wallpaper | rainbow | custom
    property color customColor: "#ffffff"
    property color accentColor: Appearance.colors.colPrimary
    property color wallpaperColor: accentColor
    property color notificationColor: accentColor
    property real strokeWidth: 8
    property real cornerRadius: 22
    property int pulseCount: 3
    property int duration: 6000 // whole run, all pulses
    property bool loop: false
    // 0..1 freezes the effect at that progress with the pulse fully lit (previews and screenshots)
    property real frozenProgress: -1

    readonly property bool running: pulseAnim.running
    readonly property bool frozen: frozenProgress >= 0
    readonly property bool rainbow: colorMode === "rainbow"
    readonly property color solidColor: colorMode === "custom" ? customColor
        : colorMode === "wallpaper" ? wallpaperColor
        : colorMode === "notification" ? notificationColor : accentColor

    signal finished()

    function play() {
        effectProgress = 0;
        restarting = true; // a restart briefly stops the animation: not a finish
        pulseAnim.restart();
        restarting = false;
    }
    function stop() {
        pulseAnim.stop();
    }

    // Pulse envelope: the run is cut into max(count, 3) equal slots; the pulses sit in the slots
    // spread evenly, each fading in over the first 20% of its slot and out over the last 20%
    readonly property int clampedCount: Math.max(1, Math.min(5, pulseCount))
    readonly property int slotCount: Math.max(clampedCount, 3)
    property real pulseValue: 0
    property bool restarting: false
    property real effectProgress: 0
    property real rainbowTurn: 0 // gradient position, one full turn per unit
    readonly property real envelope: {
        if (frozen) return 1;
        const slot = Math.max(0, Math.min(slotCount - 1, Math.floor(pulseValue)));
        const lit = [];
        for (let i = 0; i < clampedCount; i++) lit.push(Math.floor((i + 0.5) * slotCount / clampedCount));
        if (lit.indexOf(slot) < 0) return 0;
        const f = pulseValue - slot;
        return f < 0.2 ? f / 0.2 : f > 0.8 ? (1 - f) / 0.2 : 1;
    }
    readonly property real progress: frozen ? frozenProgress : effectProgress
    readonly property int effectDuration: ({ "breathing": 3000, "wave": 2000, "chase": 2500, "comet": 2000 })[effect] ?? 0

    visible: running || frozen
    opacity: envelope

    NumberAnimation {
        id: pulseAnim
        target: root
        property: "pulseValue"
        from: 0
        to: root.slotCount
        duration: root.duration
        easing.type: Easing.InOutSine
        loops: root.loop ? Animation.Infinite : 1
        onRunningChanged: if (!running && !root.restarting) root.finished()
    }
    // Sparkles run their own clocks; "none" has nothing to animate
    NumberAnimation {
        target: root
        property: "effectProgress"
        from: 0
        to: 1
        duration: Math.max(1, root.effectDuration)
        loops: Animation.Infinite
        running: root.running && !root.frozen && root.effectDuration > 0
    }
    // The rainbow slowly turns, except under the moving effects
    NumberAnimation {
        target: root
        property: "rainbowTurn"
        from: 0
        to: 1
        duration: 6000
        loops: Animation.Infinite
        running: root.running && !root.frozen && root.rainbow && ["none", "breathing"].indexOf(root.effect) >= 0
    }

    // The drawing, in one solid colour; under the rainbow it is only the mask for the gradient
    Item {
        id: content
        anchors.fill: parent
        visible: !root.rainbow
        layer.enabled: root.rainbow
        Loader {
            anchors.fill: parent
            active: root.visible && root.style !== "rounded"
            sourceComponent: EdgeLightBars {
                baseColor: root.rainbow ? "white" : root.solidColor
                strokeWidth: root.strokeWidth
                effect: root.effect
                progress: root.progress
                active: root.visible
                frozen: root.frozen
            }
        }
        Loader {
            anchors.fill: parent
            active: root.visible && root.style === "rounded"
            sourceComponent: EdgeLightFrame {
                baseColor: root.rainbow ? "white" : root.solidColor
                strokeWidth: root.strokeWidth
                cornerRadius: root.cornerRadius
                effect: root.effect
                progress: root.progress
                active: root.visible
                frozen: root.frozen
            }
        }
    }

    Loader {
        id: rainbowLoader
        anchors.fill: parent
        active: root.rainbow && root.visible
        sourceComponent: Item {
            readonly property real turn: root.frozen ? root.frozenProgress : root.rainbowTurn
            Item {
                id: rainbowSource
                anchors.fill: parent
                visible: false
                layer.enabled: true
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: "transparent"
                        fillGradient: root.style === "rounded" ? conical : linear
                        PathRectangle { width: rainbowSource.width; height: rainbowSource.height }
                    }
                    ConicalGradient {
                        id: conical
                        centerX: rainbowSource.width / 2
                        centerY: rainbowSource.height / 2
                        angle: turn * 360
                        GradientStop { position: 0; color: "#ff0000" }
                        GradientStop { position: 1 / 7; color: "#ff7f00" }
                        GradientStop { position: 2 / 7; color: "#ffff00" }
                        GradientStop { position: 3 / 7; color: "#00ff00" }
                        GradientStop { position: 4 / 7; color: "#0000ff" }
                        GradientStop { position: 5 / 7; color: "#4b0082" }
                        GradientStop { position: 6 / 7; color: "#9400d3" }
                        GradientStop { position: 1; color: "#ff0000" }
                    }
                    LinearGradient {
                        id: linear
                        x1: 0
                        y1: -turn * rainbowSource.height
                        x2: 0
                        y2: rainbowSource.height * (1 - turn)
                        spread: ShapeGradient.RepeatSpread
                        GradientStop { position: 0; color: "#ff0000" }
                        GradientStop { position: 1 / 7; color: "#ff7f00" }
                        GradientStop { position: 2 / 7; color: "#ffff00" }
                        GradientStop { position: 3 / 7; color: "#00ff00" }
                        GradientStop { position: 4 / 7; color: "#0000ff" }
                        GradientStop { position: 5 / 7; color: "#4b0082" }
                        GradientStop { position: 6 / 7; color: "#9400d3" }
                        GradientStop { position: 1; color: "#ff0000" }
                    }
                }
            }
            MultiEffect {
                anchors.fill: parent
                source: rainbowSource
                maskEnabled: true
                maskSource: content
            }
        }
    }
}
