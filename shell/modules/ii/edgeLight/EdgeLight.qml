import qs
import qs.modules.common
import qs.services
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland

/**
 * Edge light: a light that runs around the screen edge when a notification arrives, after the
 * Infinity X ROM. One click-through overlay window per screen, created only while the light
 * plays and destroyed right after, so at rest this costs nothing but the notification hook.
 */
Scope {
    id: root

    readonly property var options: Config.options.edgeLight
    property bool playing: false
    // Bumped per run so a repeated notification restarts the light
    property int runId: 0
    property bool lastUrgent: false
    property string lastText: ""
    property double lastTime: 0

    function play() {
        root.runId++;
        root.playing = true;
    }

    function shouldPlayFor(notif: var): bool {
        if (!options.enable) return false;
        lastUrgent = notif?.notification?.urgency === NotificationUrgency.Critical;
        if (options.skipWhenSilent && Notifications.silent) return false;
        if (options.onlyWhenLocked && !GlobalStates.screenLocked) return false;
        // The phone ignores the same notification repeating within 3 s
        const text = `${notif?.appName}|${notif?.summary}|${notif?.body}`;
        const now = Date.now();
        const repeated = text === lastText && now - lastTime < 3000;
        lastText = text;
        lastTime = now;
        return !repeated;
    }

    Connections {
        target: Notifications
        function onNotify(notif) {
            if (root.shouldPlayFor(notif)) root.play();
        }
    }

    // Wallpaper colour is only worked out while that mode is selected
    LazyLoader {
        id: wallpaperLoader
        active: root.options.colorMode === "wallpaper"
        WallpaperColor {}
    }

    Variants {
        model: Quickshell.screens
        delegate: Scope {
            id: screenScope
            required property var modelData
            // Fullscreen on this screen's active workspace
            readonly property var monitor: Hyprland.monitorFor(modelData)
            readonly property bool fullscreen: (monitor?.activeWorkspace?.toplevels?.values ?? []).some(w => w.wayland?.fullscreen)

            LazyLoader {
                active: root.playing && (root.options.overFullscreen || !screenScope.fullscreen)
                component: PanelWindow {
                    screen: screenScope.modelData
                    exclusionMode: ExclusionMode.Ignore
                    WlrLayershell.namespace: "quickshell:edgeLight"
                    WlrLayershell.layer: WlrLayer.Overlay
                    color: "transparent"
                    mask: Region {}
                    anchors {
                        top: true
                        bottom: true
                        left: true
                        right: true
                    }

                    EdgeLightEffect {
                        id: light
                        anchors.fill: parent
                        style: root.options.style
                        effect: root.options.effect
                        colorMode: root.options.colorMode
                        customColor: root.options.customColor
                        wallpaperColor: wallpaperLoader.item?.color ?? Appearance.colors.colPrimary
                        // The desktop has no per-app notification colour: urgent ones turn red
                        notificationColor: root.lastUrgent ? Appearance.colors.colError : Appearance.colors.colPrimary
                        strokeWidth: root.options.strokeWidth
                        cornerRadius: root.options.cornerRadius
                        pulseCount: root.options.pulseCount
                        onFinished: root.playing = false
                        Component.onCompleted: play()
                        Connections {
                            target: root
                            function onRunIdChanged() { light.play(); }
                        }
                    }
                }
            }
        }
    }

    IpcHandler {
        target: "edgeLight"

        // Plays the light once with the current settings, even when the feature is off
        function trigger() {
            root.play();
        }
    }
}
