pragma Singleton
pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

/**
 * Category badge colours of the Settings app, computed the way Infinity X Settings does it
 * (IconTinterUtils): every entry gets one of ten pastel colours picked from the hash of its key,
 * then the chosen icon style decides how that colour is used. The pastels intentionally do not
 * follow the wallpaper palette and are the same in light and dark mode.
 */
Singleton {
    id: root

    // Order matters: the index comes from the key's hash
    readonly property var pastels: ["#4A97FF", "#FF6B8E", "#A375FF", "#FFC700", "#1DB180", "#FF8F1A", "#6AC732", "#FF7AA8", "#2AD5C2", "#FF8066"]
    readonly property var pastelNames: ["blue", "pink", "purple", "yellow", "green", "orange", "lime", "rose", "teal", "coral"]

    // Icon styles (appearance.settingsStyle.iconStyle)
    readonly property int styleSolid: 0 // solid background, white icon
    readonly property int styleGradient: 1 // gradient background, white icon
    readonly property int styleAlpha: 2 // translucent background, coloured icon
    readonly property int styleAccentOutline: 3 // accent outline, accent icon
    readonly property int styleSolidOutline: 4 // coloured outline, coloured icon
    readonly property int styleNoBackground: 5 // coloured icon only
    readonly property int styleDisabled: 6 // accent icon only

    readonly property int iconStyle: Config.options?.appearance?.settingsStyle?.iconStyle ?? 0
    readonly property bool squarish: (Config.options?.appearance?.settingsStyle?.iconCorner ?? 0) === 1
    readonly property bool randomColors: Config.options?.appearance?.settingsStyle?.iconRandomColors ?? false
    // New random colours every time the option is switched on or the app starts
    property var randomPick: ({})
    onRandomColorsChanged: randomPick = ({})

    // Java's String.hashCode, so the same key gets the same colour as on the phone
    function javaHash(text) {
        let h = 0;
        for (let i = 0; i < text.length; i++) h = (Math.imul(31, h) + text.charCodeAt(i)) | 0;
        return h;
    }
    function pastelIndex(key) {
        if (root.randomColors) {
            if (root.randomPick[key] === undefined) root.randomPick[key] = Math.floor(Math.random() * root.pastels.length);
            return root.randomPick[key];
        }
        return Math.abs(root.javaHash(key)) % root.pastels.length;
    }
    function pastel(key) {
        return Qt.color(root.pastels[root.pastelIndex(key)]);
    }

    // HSV helpers; the hue is never touched
    function hsv(c, saturationDelta, valueDelta) {
        const base = Qt.color(c);
        const s = Math.max(0, Math.min(1, base.hsvSaturation + saturationDelta));
        const v = Math.max(0, Math.min(1, base.hsvValue + valueDelta));
        return Qt.hsva(Math.max(0, base.hsvHue), s, v, 1);
    }
    function solidOf(c) {
        return root.hsv(c, 0.5, 0);
    }
    function vividOf(c) {
        return root.hsv(c, 0.3, 0);
    }

    // How a badge is drawn: { fill, gradient (3 stops or null), border, borderWidth, icon, hasBackground }
    function look(key, accent) {
        const base = root.pastel(key);
        const none = Qt.rgba(0, 0, 0, 0);
        switch (root.iconStyle) {
        case root.styleGradient:
            return { fill: base, gradient: [root.hsv(root.hsv(base, 0, 0.5), -0.5, 0), base, root.hsv(root.hsv(base, 0, -0.5), 0.5, 0)], border: none, borderWidth: 0, icon: "#FFFFFF", hasBackground: true };
        case root.styleAlpha:
            return { fill: Qt.rgba(base.r, base.g, base.b, 0.4), gradient: null, border: none, borderWidth: 0, icon: root.vividOf(base), hasBackground: true };
        case root.styleAccentOutline:
            return { fill: none, gradient: null, border: accent, borderWidth: 2, icon: accent, hasBackground: true };
        case root.styleSolidOutline:
            return { fill: none, gradient: null, border: root.vividOf(base), borderWidth: 2, icon: root.vividOf(base), hasBackground: true };
        case root.styleNoBackground:
            return { fill: none, gradient: null, border: none, borderWidth: 0, icon: root.vividOf(base), hasBackground: false };
        case root.styleDisabled:
            return { fill: none, gradient: null, border: none, borderWidth: 0, icon: accent, hasBackground: false };
        default:
            return { fill: root.solidOf(base), gradient: null, border: none, borderWidth: 0, icon: "#FFFFFF", hasBackground: true };
        }
    }

    // Named hues for badges outside the home list: always the solid look
    readonly property var hueAlias: ({ "cyan": "teal", "red": "coral" })
    function circle(hue) {
        const at = root.pastelNames.indexOf(root.hueAlias[hue] ?? hue);
        return at < 0 ? Qt.color("#6F7479") : root.solidOf(root.pastels[at]);
    }
    function icon(hue) {
        return Qt.color("#FFFFFF");
    }
}
