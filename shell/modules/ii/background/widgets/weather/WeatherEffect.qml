import QtQuick
import qs.services
import qs.modules.common
import qs.modules.common.functions

/**
 * Animated weather layer drawn over the wallpaper on the lock screen (and in the settings preview):
 * rain, snow, fog/clouds, clear sky with a soft glow, storm. Chosen from services/Weather.qml
 * or forced with `effect`.
 *
 * Built to be cheap on a battery: a few dozen plain rectangles moved by NumberAnimations
 * (no shaders, no Canvas redraws, no particle system), and nothing is instantiated while
 * `running` is false, so a hidden layer costs nothing.
 */
Item {
    id: root

    // "auto" follows the weather; otherwise one of rain, snow, fog, clear, storm
    property string effect: "auto"
    property real intensity: 0.5 // 0..1
    property bool running: true
    clip: true

    // wttr.in / WorldWeatherOnline condition codes
    readonly property var snowCodes: [179, 227, 230, 320, 323, 326, 329, 332, 335, 338, 368, 371, 392, 395]
    readonly property var stormCodes: [200, 386, 389]
    readonly property var fogCodes: [119, 122, 143, 248, 260]
    readonly property var clearCodes: [113, 116]
    function kindForCode(code) {
        const c = Number(code);
        if (!(c > 0)) return "clear";
        if (stormCodes.indexOf(c) >= 0) return "storm";
        if (snowCodes.indexOf(c) >= 0) return "snow";
        if (fogCodes.indexOf(c) >= 0) return "fog";
        if (clearCodes.indexOf(c) >= 0) return "clear";
        return "rain";
    }
    readonly property string kind: effect === "auto" ? kindForCode(Weather.data?.wCode) : effect
    readonly property real level: Math.max(0.05, Math.min(1, intensity))

    // The same pseudo-random number for the same particle every time (no Math.random in bindings)
    function rnd(i, salt) {
        const v = Math.sin(i * 12.9898 + salt * 78.233) * 43758.5453;
        return v - Math.floor(v);
    }

    readonly property color tint: Appearance.m3colors.m3onSurface
    readonly property color glowColor: Appearance.m3colors.m3tertiaryFixed

    Loader {
        anchors.fill: parent
        active: root.running && root.width > 0 && root.height > 0
        sourceComponent: {
            switch (root.kind) {
            case "snow": return snow;
            case "fog": return fog;
            case "clear": return clear;
            case "storm": return storm;
            default: return rain;
            }
        }
    }

    // Falling streaks. `tilt` leans them; `fast` shortens the fall time.
    component Drops: Item {
        id: drops
        property int count: 60
        property real tilt: 0.19
        property real speed: 1
        anchors.fill: parent
        Repeater {
            model: drops.count
            delegate: Rectangle {
                id: drop
                required property int index
                readonly property real r1: root.rnd(index, 1)
                readonly property real r2: root.rnd(index, 2)
                readonly property real r3: root.rnd(index, 3)
                readonly property real fall: drops.height + 160
                width: 2
                height: 34 + r2 * 40
                radius: 1
                rotation: -Math.atan(drops.tilt) * 180 / Math.PI
                color: ColorUtils.transparentize(root.tint, 0.62 - 0.22 * r3)
                readonly property real baseX: r1 * (drops.width + fall * drops.tilt) - fall * drops.tilt
                x: baseX
                y: -100

                ParallelAnimation {
                    running: true
                    loops: Animation.Infinite
                    NumberAnimation {
                        target: drop
                        property: "y"
                        from: -100 - drop.r3 * 400
                        to: drops.height + 60
                        duration: (620 + drop.r2 * 480) / drops.speed
                    }
                    NumberAnimation {
                        target: drop
                        property: "x"
                        from: drop.baseX
                        to: drop.baseX + drop.fall * drops.tilt
                        duration: (620 + drop.r2 * 480) / drops.speed
                    }
                }
            }
        }
    }

    Component {
        id: rain
        Drops {
            count: Math.round(25 + 75 * root.level)
            speed: 1
        }
    }

    Component {
        id: storm
        Item {
            Drops {
                count: Math.round(50 + 110 * root.level)
                tilt: 0.34
                speed: 1.5
            }
            // A soft, infrequent flash (never a strobe: about one every 7 s, at most 22% white)
            Rectangle {
                id: flash
                anchors.fill: parent
                color: root.tint
                opacity: 0
                SequentialAnimation on opacity {
                    running: true
                    loops: Animation.Infinite
                    PauseAnimation { duration: 6500 }
                    NumberAnimation { to: 0.22; duration: 70 }
                    NumberAnimation { to: 0.04; duration: 90 }
                    NumberAnimation { to: 0.15; duration: 60 }
                    NumberAnimation { to: 0; duration: 420; easing.type: Easing.OutQuad }
                }
            }
        }
    }

    Component {
        id: snow
        Item {
            id: snowRoot
            Repeater {
                model: Math.round(18 + 62 * root.level)
                delegate: Rectangle {
                    id: flake
                    required property int index
                    readonly property real r1: root.rnd(index, 4)
                    readonly property real r2: root.rnd(index, 5)
                    readonly property real r3: root.rnd(index, 6)
                    width: 4 + r2 * 7
                    height: width
                    radius: width / 2
                    color: ColorUtils.transparentize(root.tint, 0.2 + 0.4 * (1 - r2))
                    x: r1 * snowRoot.width
                    y: -20

                    NumberAnimation on y {
                        running: true
                        loops: Animation.Infinite
                        from: -20 - flake.r3 * 300
                        to: snowRoot.height + 20
                        duration: 6500 + flake.r2 * 7000
                    }
                    SequentialAnimation on x {
                        running: true
                        loops: Animation.Infinite
                        NumberAnimation { to: flake.r1 * snowRoot.width + 18 + flake.r3 * 30; duration: 2200 + flake.r2 * 1800; easing.type: Easing.InOutSine }
                        NumberAnimation { to: flake.r1 * snowRoot.width - 18 - flake.r3 * 30; duration: 2200 + flake.r2 * 1800; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }

    // Wide soft bands drifting slowly sideways: fog and low clouds
    Component {
        id: fog
        Item {
            id: fogRoot
            Repeater {
                model: 4
                delegate: Rectangle {
                    id: band
                    required property int index
                    readonly property real r1: root.rnd(index, 7)
                    width: fogRoot.width * 1.7
                    height: 220 + r1 * 160
                    y: (fogRoot.height - height) * (0.1 + 0.8 * index / 3)
                    gradient: Gradient {
                        GradientStop { position: 0; color: ColorUtils.transparentize(root.tint, 1) }
                        GradientStop { position: 0.5; color: ColorUtils.transparentize(root.tint, 0.93 - 0.14 * root.level - 0.03 * band.r1) }
                        GradientStop { position: 1; color: ColorUtils.transparentize(root.tint, 1) }
                    }
                    SequentialAnimation on x {
                        running: true
                        loops: Animation.Infinite
                        NumberAnimation { from: -fogRoot.width * 0.7 * (band.index % 2); to: -fogRoot.width * 0.7 * ((band.index + 1) % 2); duration: 42000 + band.r1 * 30000; easing.type: Easing.InOutSine }
                        NumberAnimation { to: -fogRoot.width * 0.7 * (band.index % 2); duration: 42000 + band.r1 * 30000; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }

    // Clear sky: one soft warm glow in the upper right that slowly breathes.
    // Drawn once into an image (Canvas) and only faded/scaled afterwards.
    Component {
        id: clear
        Item {
            id: clearRoot
            Canvas {
                id: glow
                readonly property real size: Math.max(clearRoot.width, clearRoot.height) * 0.8
                width: size
                height: size
                x: clearRoot.width * 0.8 - size / 2
                y: clearRoot.height * 0.08 - size / 2
                renderTarget: Canvas.Image
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const g = ctx.createRadialGradient(width / 2, height / 2, 0, width / 2, height / 2, width / 2);
                    const c = root.glowColor;
                    const a = 0.16 + 0.3 * root.level;
                    g.addColorStop(0, Qt.rgba(c.r, c.g, c.b, a));
                    g.addColorStop(0.35, Qt.rgba(c.r, c.g, c.b, a * 0.4));
                    g.addColorStop(1, Qt.rgba(c.r, c.g, c.b, 0));
                    ctx.fillStyle = g;
                    ctx.fillRect(0, 0, width, height);
                }
                onSizeChanged: requestPaint()
                Connections {
                    target: root
                    function onLevelChanged() { glow.requestPaint(); }
                    function onGlowColorChanged() { glow.requestPaint(); }
                }
                ParallelAnimation {
                    running: true
                    loops: Animation.Infinite
                    SequentialAnimation {
                        NumberAnimation { target: glow; property: "opacity"; from: 0.65; to: 1; duration: 6000; easing.type: Easing.InOutSine }
                        NumberAnimation { target: glow; property: "opacity"; to: 0.65; duration: 6000; easing.type: Easing.InOutSine }
                    }
                    SequentialAnimation {
                        NumberAnimation { target: glow; property: "scale"; from: 0.94; to: 1.06; duration: 6000; easing.type: Easing.InOutSine }
                        NumberAnimation { target: glow; property: "scale"; to: 0.94; duration: 6000; easing.type: Easing.InOutSine }
                    }
                }
            }
        }
    }
}
