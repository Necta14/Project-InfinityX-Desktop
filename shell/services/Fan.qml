pragma Singleton

// Laptop fan, driven by an optional external fan-curve.service (runs as root).
// State: /run/fan-curve/state (JSON, rewritten every 2 s). Requested profile: /run/fan-curve/profile
// (owned by the user). Profiles reset to "automat" (the curve) on every boot.
// Same files and profile ids as the fan-curve service (the ids are part of its protocol).

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // The F12 cycle. "echilibrat" (fixed step 4) is still understood when set by older tooling.
    readonly property var profiles: [
        { id: "silentios", label: Translation.tr("Silent"), icon: "bedtime", hint: Translation.tr("Max step 2") },
        { id: "automat", label: Translation.tr("Normal"), icon: "mode_fan", hint: Translation.tr("Temperature curve") },
        { id: "rapid", label: Translation.tr("Fast"), icon: "speed", hint: Translation.tr("Curve + 2 steps") },
        { id: "full", label: Translation.tr("Ultra"), icon: "air", hint: "100%" }
    ]
    readonly property var extraProfiles: [
        { id: "echilibrat", label: Translation.tr("Balanced"), icon: "balance", hint: Translation.tr("Fixed step 4") }
    ]

    property bool available: false
    property string profile: "automat"
    property string level: "auto"
    property int temp: 0
    property int rpm: 0
    property int maxRpm: 0
    property bool safety: false // the override yielded to the curve because it is too hot

    readonly property int percent: maxRpm > 0 ? Math.min(100, Math.round(rpm / maxRpm * 100)) : -1
    readonly property int profileIndex: profiles.findIndex(p => p.id === profile)
    readonly property var current: profileInfo(profile)

    function profileInfo(id: string): var {
        return profiles.find(p => p.id === id) ?? extraProfiles.find(p => p.id === id) ?? { id: id, label: id, icon: "mode_fan", hint: "" };
    }

    function setProfile(id: string): void {
        if (!profiles.some(p => p.id === id) && !extraProfiles.some(p => p.id === id))
            return;
        profile = id; // immediately in the UI; the service confirms within 2 s
        writer.exec(["sh", "-c", 'printf "%s\\n" "$0" > /run/fan-curve/profile', id]);
        holdTimer.restart();
    }

    function cycle(): void {
        // Balanced sits between Silent and Normal, so the next step from it is Normal
        const i = profileIndex < 0 ? 0 : profileIndex;
        setProfile(profiles[(i + 1) % profiles.length].id);
    }

    Process {
        id: writer
    }

    // After a change, ignore one stale state file so the OSD does not flicker back
    Timer {
        id: holdTimer
        interval: 2500
    }

    FileView {
        id: stateFile
        path: "/run/fan-curve/state"
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (!holdTimer.running || d.profile === root.profile)
                    root.profile = d.profile;
                root.level = d.level;
                root.temp = d.temp;
                root.rpm = d.rpm;
                root.maxRpm = d.maxRpm;
                root.safety = d.safety;
                root.available = true;
            } catch (e) {
                root.available = false;
            }
        }
        onLoadFailed: root.available = false
    }

    // The file is replaced atomically every 2 s, so poll instead of watching
    Timer {
        running: true
        repeat: true
        triggeredOnStart: true
        interval: 2000
        onTriggered: stateFile.reload()
    }

    IpcHandler {
        target: "fan"

        function cycle(): void {
            root.cycle();
        }
        function set(id: string): void {
            root.setProfile(id);
        }
        function get(): string {
            return root.profile;
        }
    }
}
