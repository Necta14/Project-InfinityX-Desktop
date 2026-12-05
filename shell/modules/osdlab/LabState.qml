import QtQuick

// Simulated OSD state for the OSD lab. Nothing here touches the real volume, brightness,
// notifications or fan: the lab only plays values into this object and the styles draw them.
QtObject {
    id: root

    // "volume" | "brightness" | "dnd" | "fan"
    property string kind: "volume"
    property bool shown: false

    property real volume: 0.4
    property bool muted: false
    property real brightness: 0.5
    property bool dnd: false
    property int fanIndex: 1
    property int temp: 52
    property int rpm: 2900

    // Same order, labels and icons as services/Fan.qml (fan cycle)
    readonly property var profiles: [
        { id: "silentios", label: "Silent", icon: "bedtime" },
        { id: "automat", label: "Normal", icon: "mode_fan" },
        { id: "rapid", label: "Fast", icon: "speed" },
        { id: "full", label: "Ultra", icon: "air" }
    ]
    readonly property var cases: ["volume", "brightness", "dnd", "fan"]
    readonly property var caseLabels: ({ volume: "Volume", brightness: "Brightness", dnd: "Do Not Disturb", fan: "Fan" })

    readonly property bool isVolume: kind === "volume"
    readonly property bool isBrightness: kind === "brightness"
    readonly property bool isDnd: kind === "dnd"
    readonly property bool isFan: kind === "fan"
    readonly property bool isValue: isVolume || isBrightness
    readonly property var profile: profiles[Math.max(0, Math.min(3, fanIndex))]

    // 0..1 level of whatever is on screen
    readonly property real level: isVolume ? (muted ? 0 : volume) : isBrightness ? brightness : isDnd ? (dnd ? 1 : 0) : (fanIndex + 1) / 4
    readonly property int percent: Math.round(level * 100)

    readonly property string label: caseLabels[kind] ?? kind
    readonly property string icon: {
        if (isVolume)
            return muted ? "volume_off" : volume < 0.35 ? "volume_mute" : volume < 0.7 ? "volume_down" : "volume_up";
        if (isBrightness)
            return brightness < 0.4 ? "brightness_low" : brightness < 0.75 ? "brightness_medium" : "brightness_high";
        if (isDnd)
            return dnd ? "notifications_paused" : "notifications_active";
        return profile.icon;
    }
    // Short main value: "72", "Muted", "On", "Ultra"
    readonly property string valueText: {
        if (isVolume)
            return muted ? "Muted" : `${percent}`;
        if (isBrightness)
            return `${percent}`;
        if (isDnd)
            return dnd ? "On" : "Off";
        return profile.label;
    }
    readonly property bool valueIsNumber: (isVolume && !muted) || isBrightness
    // Secondary line
    readonly property string detail: {
        if (isVolume)
            return muted ? "Output muted" : "Speakers";
        if (isBrightness)
            return "Built-in display";
        if (isDnd)
            return dnd ? "Pop-ups are muted" : "Notifications on";
        return `${temp} °C · ${rpm} RPM`;
    }

    // Bumped on every simulated change, so styles can play a small "tick" animation
    property int pulse: 0
    onVolumeChanged: pulse++
    onMutedChanged: pulse++
    onBrightnessChanged: pulse++
    onDndChanged: pulse++
    onFanIndexChanged: pulse++
    onKindChanged: pulse++
}
