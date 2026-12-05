pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

/**
 * Automatically reloads generated material colors.
 * It is necessary to run reapplyTheme() on startup because Singletons are lazily loaded.
 */
Singleton {
    id: root
    property string filePath: Directories.generatedMaterialThemePath

    function reapplyTheme() {
        themeFileView.reload()
    }

    // The first load (startup) applies instantly; every later palette (new wallpaper, light/dark)
    // morphs from the colours on screen to the new ones, so the whole shell changes theme smoothly.
    property bool firstLoadDone: false
    property var morphFrom: ({})
    property var morphTo: ({})
    property bool morphDark: false
    property real morph: 1
    property real lastAppliedMorph: 1

    function applyColors(fileContent) {
        let json;
        try {
            json = JSON.parse(fileContent);
        } catch (e) {
            return;
        }
        const target = {};
        for (const key in json) {
            if (json.hasOwnProperty(key)) {
                // Convert snake_case to CamelCase
                const camelCaseKey = key.replace(/_([a-z])/g, (g) => g[1].toUpperCase())
                target[`m3${camelCaseKey}`] = Qt.color(json[key])
            }
        }
        const dark = target.m3background ? target.m3background.hslLightness < 0.5 : Appearance.m3colors.darkmode;

        if (!root.firstLoadDone || !(Config.options?.appearance?.animatePaletteChange ?? true)) {
            root.firstLoadDone = true;
            morphAnim.stop();
            for (const k in target)
                Appearance.m3colors[k] = target[k];
            Appearance.m3colors.darkmode = dark;
            return;
        }

        const from = {};
        for (const k in target)
            from[k] = Qt.color(Appearance.m3colors[k]);
        root.morphFrom = from;
        root.morphTo = target;
        root.morphDark = dark;
        root.lastAppliedMorph = 0;
        root.morph = 0;
        morphAnim.restart();
    }

    function lerpColor(a, b, t) {
        return Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, a.a + (b.a - a.a) * t);
    }

    onMorphChanged: {
        // ~25 steps are enough to look continuous, and keep the rebinding work of the
        // whole shell reasonable on every step.
        if (root.morph < 1 && root.morph - root.lastAppliedMorph < 0.04)
            return;
        root.lastAppliedMorph = root.morph;
        for (const k in root.morphTo) {
            const a = root.morphFrom[k];
            const b = root.morphTo[k];
            if (a && b)
                Appearance.m3colors[k] = root.morph >= 1 ? b : root.lerpColor(a, b, root.morph);
        }
        // Flip dark mode halfway, when the surfaces have crossed over
        if (root.morph >= 0.5 || root.morph >= 1)
            Appearance.m3colors.darkmode = root.morphDark;
    }

    NumberAnimation {
        id: morphAnim
        target: root
        property: "morph"
        from: 0
        to: 1
        duration: 900
        easing.type: Easing.BezierSpline
        easing.bezierCurve: [0.2, 0, 0, 1, 1, 1] // M3 emphasized, same as the wallpaper reveal
    }

    function resetFilePathNextTime() {
        resetFilePathNextWallpaperChange.enabled = true
    }

    Connections {
        id: resetFilePathNextWallpaperChange
        enabled: false
        target: Config.options.background
        function onWallpaperPathChanged() {
            root.filePath = ""
            root.filePath = Directories.generatedMaterialThemePath
            resetFilePathNextWallpaperChange.enabled = false
        }
    }

    Timer {
        id: delayedFileRead
        interval: Config.options?.hacks?.arbitraryRaceConditionDelay ?? 100
        repeat: false
        running: false
        onTriggered: {
            root.applyColors(themeFileView.text())
        }
    }

	FileView { 
        id: themeFileView
        path: Qt.resolvedUrl(root.filePath)
        watchChanges: true
        onFileChanged: {
            this.reload()
            delayedFileRead.start()
        }
        onLoadedChanged: {
            const fileContent = themeFileView.text()
            root.applyColors(fileContent)
        }
        onLoadFailed: root.resetFilePathNextTime();
    }

    function toggleLightDark() {
        const currentlyDark = Appearance.m3colors.darkmode;
        Quickshell.execDetached([Directories.wallpaperSwitchScriptPath, "--mode", currentlyDark ? "light" : "dark", "--noswitch"]);
    }

    GlobalShortcut {
        name: "toggleLightDark"
        description: "Toggles between dark theme and light theme"

        onPressed: {
            root.toggleLightDark();
        }
    }

    IpcHandler {
        target: "theme"

        function toggleLightDark(): void {
            root.toggleLightDark();
        }
    }
}
