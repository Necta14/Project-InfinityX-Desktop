import qs.modules.common
import qs.services
import QtQuick

/**
 * Thin battery-level line for the screen edge of the bar (after the phone's battery bar).
 * Colours come from theme roles, never fixed values. Properties below `cfg` can be
 * overridden (the preview does).
 */
Item {
    id: root

    readonly property var cfg: Config.options.bar.batteryBar
    property real level: Battery.percentage // 0..1
    property bool charging: Battery.isCharging
    property int style: cfg.style // 0: regular | 1: center mirrored | 2: reversed
    property int thickness: cfg.thickness
    property bool blendColors: cfg.blendColors
    property bool blendReverse: cfg.blendReverse
    property string colorRole: cfg.color
    property string lowColorRole: cfg.lowColor
    property bool animate: cfg.animate
    property bool customChargingColor: cfg.customChargingColor
    property string chargingColorRole: cfg.chargingColor

    readonly property real clampedLevel: Math.max(0, Math.min(1, level))
    readonly property real fillWidth: width * clampedLevel
    readonly property bool animating: animate && charging && clampedLevel < 1 && visible && width > 0
    readonly property real chargerWidth: 16

    implicitHeight: thickness

    function roleColor(role: string): color {
        switch (role) {
        case "secondary": return Appearance.m3colors.m3secondary;
        case "tertiary": return Appearance.m3colors.m3tertiary;
        case "error": return Appearance.m3colors.m3error;
        default: return Appearance.m3colors.m3primary;
        }
    }

    // Blend between the low and the full colour by level, going through hue like the phone does
    function blend(full: color, empty: color, fraction: real, reversed: bool): color {
        let hf = Math.max(0, full.hsvHue) * 360;
        let he = Math.max(0, empty.hsvHue) * 360;
        let h;
        if (reversed) {
            if (he < hf) he += 360;
            h = he - (he - hf) * fraction;
        } else {
            if (he > hf) hf += 360;
            h = he + (hf - he) * fraction;
        }
        h = ((h % 360) + 360) % 360;
        return Qt.hsva(h / 360,
            empty.hsvSaturation + (full.hsvSaturation - empty.hsvSaturation) * fraction,
            empty.hsvValue + (full.hsvValue - empty.hsvValue) * fraction, 1);
    }

    readonly property color barColor: {
        if (charging && customChargingColor) return roleColor(chargingColorRole);
        const full = roleColor(colorRole), low = roleColor(lowColorRole);
        if (blendColors) return blend(full, low, clampedLevel, blendReverse);
        return clampedLevel > Config.options.battery.low / 100 ? full : low;
    }

    // The filled part: regular grows from the left, reversed from the right, mirrored from the middle
    Rectangle {
        id: fill
        height: parent.height
        width: root.fillWidth
        x: root.style === 2 ? root.width - width : root.style === 1 ? (root.width - width) / 2 : 0
        color: root.barColor
    }

    // Charging: a short block runs from the empty end towards the fill edge, speeding up
    component Charger: Rectangle {
        id: charger
        required property bool fromRight // runs towards the left (otherwise towards the right)
        required property real targetX // x where it stops, in root coordinates
        width: root.chargerWidth
        height: root.height
        color: root.barColor
        readonly property real startX: fromRight ? root.width : -width
        SequentialAnimation on x {
            running: charger.visible
            loops: Animation.Infinite
            NumberAnimation {
                from: charger.startX
                to: charger.targetX
                duration: 1000
                easing.type: Easing.InQuad
            }
        }
    }

    Item {
        anchors.fill: parent
        clip: true
        // From the empty end to the fill edge: the right end for regular/mirrored, the left end for reversed
        Charger {
            visible: root.animating
            fromRight: root.style !== 2
            targetX: root.style === 2 ? root.width - root.fillWidth - root.chargerWidth
                : root.style === 1 ? (root.width + root.fillWidth) / 2 : root.fillWidth
        }
        // Mirrored: a second block comes from the left end
        Charger {
            visible: root.animating && root.style === 1
            fromRight: false
            targetX: (root.width - root.fillWidth) / 2 - root.chargerWidth
        }
    }
}
