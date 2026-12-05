pragma Singleton
pragma ComponentBehavior: Bound

// Per-theme (per-wallpaper) look: light/dark, matugen scheme variant, accent override, shell
// transparency and terminal opacity. Stored in ~/.config/infinityx/theme-profiles.json, keyed by
// wallpaper path. Applied whenever that wallpaper is picked; edited live from the theme picker.
//
// What reruns matugen (switchwall.sh --noswitch, ~1 s, palette morphs): mode, scheme, accent,
// terminalDark. What is instant: shell transparency (Config) and terminal opacity (a kitty include
// file + SIGUSR1, which makes running kitty windows reload their config).

import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // II_THEME_DRYRUN=1 (themepicker-preview.qml): log what would run, touch nothing real.
    // switchwall.sh writes the live palette in ~/.local/state even from a headless test.
    readonly property bool dryRun: Quickshell.env("II_THEME_DRYRUN") === "1"
    readonly property string filePath: `${Directories.shellConfig}/theme-profiles.json`
    readonly property string kittyOpacityFile: `${Directories.config}/kitty/infinityx-opacity.conf`

    readonly property var schemes: [
        { id: "auto", label: Translation.tr("Automatic") },
        { id: "scheme-tonal-spot", label: Translation.tr("Tonal Spot") },
        { id: "scheme-content", label: Translation.tr("Content") },
        { id: "scheme-fidelity", label: Translation.tr("Fidelity") },
        { id: "scheme-expressive", label: Translation.tr("Expressive") },
        { id: "scheme-rainbow", label: Translation.tr("Rainbow") },
        { id: "scheme-fruit-salad", label: Translation.tr("Fruit Salad") },
        { id: "scheme-neutral", label: Translation.tr("Neutral") },
        { id: "scheme-monochrome", label: Translation.tr("Monochrome") }
    ]
    readonly property var accentPresets: ["", "#6750A4", "#3F6AD8", "#00897B", "#43A047", "#F9A825", "#EF6C00", "#E53935", "#D81B60", "#8E24AA"]

    readonly property var defaults: ({
            mode: "auto",            // auto (keep current) | dark | light
            scheme: "auto",
            accent: "",              // "" = from the wallpaper
            transparencyAuto: true,
            backgroundTransparency: 0.11,
            contentTransparency: 0.57,
            terminalOpacity: 0.85,
            terminalDark: false
        })

    property var profiles: ({})
    property int revision: 0 // bump to refresh bindings that read get()

    function keyFor(path: string): string {
        return path ?? "";
    }
    function get(path: string): var {
        const p = root.profiles[keyFor(path)] ?? {};
        const out = {};
        for (const k in root.defaults)
            out[k] = (p[k] !== undefined) ? p[k] : root.defaults[k];
        return out;
    }
    function hasProfile(path: string): bool {
        return root.profiles[keyFor(path)] !== undefined;
    }

    readonly property var matugenKeys: ["mode", "scheme", "accent", "terminalDark"]

    // Change one value; applies live when the profile belongs to the wallpaper on screen
    function set(path: string, key: string, value): void {
        const all = Object.assign({}, root.profiles);
        const p = Object.assign({}, all[keyFor(path)] ?? {});
        p[key] = value;
        all[keyFor(path)] = p;
        root.profiles = all;
        root.revision++;
        saveTimer.restart();
        if (path !== Config.options.background.wallpaperPath)
            return;
        if (root.matugenKeys.includes(key))
            regenTimer.restart();
        else if (key === "terminalOpacity")
            terminalTimer.restart();
        else
            root.applyTransparency(root.get(path));
    }
    function reset(path: string): void {
        const all = Object.assign({}, root.profiles);
        delete all[keyFor(path)];
        root.profiles = all;
        root.revision++;
        saveTimer.restart();
        if (path === Config.options.background.wallpaperPath)
            root.applyFull(path, false);
    }

    // ---------------------------------------------------------------- applying
    function modeFor(p): string {
        if (p.mode === "dark" || p.mode === "light")
            return p.mode;
        return Appearance.m3colors.darkmode ? "dark" : "light";
    }
    function switchArgs(p): list<string> {
        const args = [Directories.wallpaperSwitchScriptPath, "--mode", root.modeFor(p), "--type", p.scheme];
        return args;
    }

    // Full apply: wallpaper (if it changes) + palette + transparency + terminal
    function applyFull(path: string, switchWallpaper: bool): void {
        const p = root.get(path);
        if (switchWallpaper)
            root.prepareReveal(path); // usually cached already by the picker
        Config.options.appearance.wallpaperTheming.terminalGenerationProps.forceDarkMode = p.terminalDark;
        let cmd;
        if (switchWallpaper) {
            // switchwall clears the accent when it gets a new image; set it again afterwards
            cmd = root.shellJoin(root.switchArgs(p).concat(["--image", path]));
            if (p.accent)
                cmd += " && " + root.shellJoin(root.switchArgs(p).concat(["--noswitch", "--color", p.accent]));
        } else {
            cmd = root.shellJoin(root.switchArgs(p).concat(["--noswitch", "--color", p.accent ? p.accent : "clear"]));
        }
        root.runSwitch(cmd);
        root.applyTransparency(p);
        root.applyTerminal(p);
    }

    function regenerate(): void {
        const path = Config.options.background.wallpaperPath;
        const p = root.get(path);
        Config.options.appearance.wallpaperTheming.terminalGenerationProps.forceDarkMode = p.terminalDark;
        root.runSwitch(root.shellJoin(root.switchArgs(p).concat(["--noswitch", "--color", p.accent ? p.accent : "clear"])));
    }

    function applyTransparency(p): void {
        const t = Config.options.appearance.transparency;
        t.automatic = p.transparencyAuto;
        if (!p.transparencyAuto) {
            t.enable = true;
            t.backgroundTransparency = p.backgroundTransparency;
            t.contentTransparency = p.contentTransparency;
        }
    }

    function applyTerminal(p): void {
        const v = Math.max(0.2, Math.min(1, p.terminalOpacity)).toFixed(2);
        if (root.dryRun) {
            console.log("[ThemeProfiles] dry run: kitty opacity", v);
            return;
        }
        terminalWriter.setText(`# Generated by Project InfinityX (theme editor). Overrides background_opacity.\nbackground_opacity ${v}\n`);
        Quickshell.execDetached(["bash", "-c", "sleep 0.1; pkill -USR1 -x kitty || true"]);
    }

    function shellJoin(args): string {
        return args.map(a => `'${String(a).replace(/'/g, "'\\''")}'`).join(" ");
    }

    // One switchwall at a time; a newer request replaces the queued one
    property string pendingSwitch: ""
    function runSwitch(cmd: string): void {
        if (root.dryRun) {
            console.log("[ThemeProfiles] dry run:", cmd);
            return;
        }
        if (switchProc.running) {
            root.pendingSwitch = cmd;
            return;
        }
        switchProc.command = ["bash", "-c", cmd];
        switchProc.running = true;
    }
    readonly property bool busy: switchProc.running
    Process {
        id: switchProc
        onExited: {
            if (root.pendingSwitch.length > 0) {
                const next = root.pendingSwitch;
                root.pendingSwitch = "";
                root.runSwitch(next);
            }
        }
    }

    Timer {
        id: regenTimer
        interval: 350
        onTriggered: root.regenerate()
    }
    Timer {
        id: terminalTimer
        interval: 120
        onTriggered: root.applyTerminal(root.get(Config.options.background.wallpaperPath))
    }

    // ---------------------------------------------------------------- storage
    Timer {
        id: saveTimer
        interval: 400
        onTriggered: store.setText(JSON.stringify({ version: 1, profiles: root.profiles }, null, 2))
    }
    FileView {
        id: store
        path: root.filePath
        blockLoading: true
        printErrors: false
        onLoaded: {
            try {
                const data = JSON.parse(store.text());
                root.profiles = data.profiles ?? {};
                root.revision++;
            } catch (e) {
                root.profiles = {};
            }
        }
    }
    FileView {
        id: terminalWriter
        path: root.kittyOpacityFile
        printErrors: false
    }

    // ---------------------------------------------------------------- transition maps
    // Reveal map for the "outline first" theme transition (scripts/images/reveal-map.py), cached
    // per wallpaper. Background.qml waits for it; the picker prepares the selected one ahead.
    readonly property string revealDir: `${FileUtils.trimFileProtocol(Directories.cache)}/reveal`
    function revealMapFor(path: string): string {
        return `${root.revealDir}/${Qt.md5(path ?? "")}.png`;
    }
    // One map at a time (rembg holds a few hundred MB while it runs); the newest request wins
    property string pendingReveal: ""
    function prepareReveal(path: string): void {
        if (!path || root.dryRun)
            return;
        if (revealProc.running) {
            root.pendingReveal = path;
            return;
        }
        revealProc.command = ["nice", "-n", "10", `${FileUtils.trimFileProtocol(Directories.state)}/.venv/bin/python`, "-I",
            Quickshell.shellPath("scripts/images/reveal-map.py"), path, root.revealMapFor(path),
            Config.options.lock.depth.model || "u2netp"];
        revealProc.running = true;
    }
    Process {
        id: revealProc
        onExited: {
            if (root.pendingReveal.length > 0) {
                const next = root.pendingReveal;
                root.pendingReveal = "";
                root.prepareReveal(next);
            }
        }
    }

    function load(): void {} // force instantiation
}
