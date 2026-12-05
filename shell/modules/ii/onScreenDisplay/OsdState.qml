import qs.services
import QtQuick

// What the OSD shows, read from the real services. LabState (OSD lab) has the same shape.
QtObject {
    id: root

    // "volume" | "brightness" | "dnd" | "fan"
    property string kind: "volume"
    property bool shown: false
    property var brightnessMonitor

    readonly property bool isVolume: kind === "volume"
    readonly property bool isBrightness: kind === "brightness"
    readonly property bool isDnd: kind === "dnd"
    readonly property bool isFan: kind === "fan"

    readonly property real volume: Audio.sink?.audio.volume ?? 0
    readonly property bool muted: Audio.sink?.audio.muted ?? false
    readonly property real brightness: brightnessMonitor?.brightness ?? 0
    readonly property bool dnd: Notifications.silent
    readonly property int fanIndex: Math.max(0, Fan.profileIndex)

    // 0..1 level of whatever is on screen
    readonly property real level: {
        if (isVolume)
            return muted ? 0 : Math.max(0, Math.min(1, volume));
        if (isBrightness)
            return Math.max(0, Math.min(1, brightness));
        if (isDnd)
            return dnd ? 1 : 0;
        return Fan.available ? (fanIndex + 1) / 4 : 0;
    }

    readonly property string label: isVolume ? Translation.tr("Volume") : isBrightness ? Translation.tr("Brightness") : isDnd ? Translation.tr("Do Not Disturb") : Translation.tr("Fan")
    readonly property string icon: {
        if (isVolume)
            return muted ? "volume_off" : volume < 0.35 ? "volume_mute" : volume < 0.7 ? "volume_down" : "volume_up";
        if (isBrightness)
            return Hyprsunset.temperatureActive ? "routine" : brightness < 0.4 ? "brightness_low" : brightness < 0.75 ? "brightness_medium" : "brightness_high";
        if (isDnd)
            return dnd ? "notifications_paused" : "notifications_active";
        return Fan.available ? Fan.current.icon : "mode_fan_off";
    }
    readonly property string valueText: {
        if (isVolume)
            return muted ? Translation.tr("Muted") : `${Math.round(volume * 100)}`;
        if (isBrightness)
            return `${Math.round(brightness * 100)}`;
        if (isDnd)
            return dnd ? Translation.tr("On") : Translation.tr("Off");
        return Fan.available ? Fan.current.label : Translation.tr("Unavailable");
    }
    readonly property bool valueIsNumber: (isVolume && !muted) || isBrightness
    readonly property string detail: {
        if (!isFan)
            return "";
        if (!Fan.available)
            return Translation.tr("fan-curve.service is not running");
        const reading = `${Fan.temp} °C · ${Fan.rpm} RPM`;
        return Fan.safety ? Translation.tr("Too hot · %1").arg(reading) : reading;
    }
    readonly property bool warning: isFan && (!Fan.available || Fan.safety)

    // Bumped on every change, for the little "tick" animation
    property int pulse: 0
    onVolumeChanged: pulse++
    onMutedChanged: pulse++
    onBrightnessChanged: pulse++
    onDndChanged: pulse++
    onFanIndexChanged: pulse++
    onKindChanged: pulse++
}
