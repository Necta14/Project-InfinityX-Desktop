pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions

/**
 * Theme store (docs/theme-packs.md): the catalog of approved community themes (a JSON file on
 * GitHub, with the last good copy cached for offline use), the themes installed on this device,
 * downloads, and applying / restoring a look. Packs are handled by scripts/themes/theme-pack.py,
 * which validates everything; this service only talks to it and to the shell's own config.
 *
 * Nothing here runs on load except reading local files: the catalog is fetched when a store page
 * calls refresh(), and a look is applied only from apply() (an explicit click).
 *
 * Test hooks (read-only, for headless screenshots): II_THEMESTORE_CATALOG (catalog URL, file://),
 * II_THEMESTORE_DEST / _CACHE / _STATE (folders), II_THEMESTORE_FAKE=loading|offline|empty,
 * II_THEMESTORE_FORCE=<install state> and II_THEMESTORE_FORCE_RESTORE=1 (detail button states),
 * II_THEMESTORE_NOAPPLY=1 (the switch script is only logged, never run; config changes still happen, so run it on a copy of the config).
 */
Singleton {
    id: root

    readonly property string tool: Quickshell.shellPath("scripts/themes/theme-pack.py")
    // The community catalog. The config option is empty unless the user points the store elsewhere,
    // so a new default reaches everyone (configs written before this stored the first address).
    readonly property string defaultCatalogUrl: "https://raw.githubusercontent.com/Necta14/Project-InfinityX-Desktop-Themes/main/index.json"
    readonly property string configuredCatalogUrl: {
        const url = (Config.options.themeStore.catalogUrl ?? "").trim();
        return url.endsWith("/Necta14/Project-InfinityX-Themes/main/index.json") ? "" : url;
    }
    readonly property string catalogUrl: Quickshell.env("II_THEMESTORE_CATALOG") || configuredCatalogUrl || defaultCatalogUrl
    readonly property string destDir: Quickshell.env("II_THEMESTORE_DEST") || `${Quickshell.env("XDG_DATA_HOME") || FileUtils.trimFileProtocol(Directories.home) + "/.local/share"}/infinityx/themes`
    readonly property string cacheDir: Quickshell.env("II_THEMESTORE_CACHE") || `${FileUtils.trimFileProtocol(Directories.cache)}/theme-store`
    readonly property string stateDir: Quickshell.env("II_THEMESTORE_STATE") || `${FileUtils.trimFileProtocol(Directories.state)}/user/theme-store`
    readonly property string fake: Quickshell.env("II_THEMESTORE_FAKE") ?? ""
    readonly property bool noApply: (Quickshell.env("II_THEMESTORE_NOAPPLY") ?? "").length > 0

    // Catalog: "idle" | "loading" | "ready" | "offline" (the cached copy is shown) | "error" (nothing to show)
    property string catalogState: "idle"
    property string catalogError: ""
    property string catalogUpdated: ""
    property var catalog: [] // normalised themes, source "catalog"
    property var installed: [] // themes on this device (output of `list`)
    property var origins: ({}) // id -> "catalog" for themes downloaded from the store (the others are "on this device")
    property var snapshot: null // { themeId, keys: {path: value|null}, wallpaper, dark } while a store theme is applied
    property string appliedId: ""
    property var jobs: ({}) // id -> { phase: "downloading" | "installing" | "error", progress: 0..1, error }
    property string busyId: ""
    property string finishing: ""
    property string importStatus: ""
    property bool importBusy: false
    readonly property bool hasSnapshot: snapshot !== null || (Quickshell.env("II_THEMESTORE_FORCE_RESTORE") ?? "").length > 0

    signal catalogLoaded()

    // ---- helpers -------------------------------------------------------------------------

    function imageUrl(s) {
        if (!s) return "";
        return s.startsWith("/") ? `file://${s}` : s;
    }

    function formatSize(bytes) {
        if (!bytes) return "";
        if (bytes < 1024) return `${bytes} B`;
        if (bytes < 1024 * 1024) return `${Math.round(bytes / 1024)} KB`;
        return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
    }

    // "1.10" > "1.9": dotted numbers compared part by part
    function versionNewer(a, b) {
        const pa = String(a).split(/[.+-]/).map(x => parseInt(x) || 0);
        const pb = String(b).split(/[.+-]/).map(x => parseInt(x) || 0);
        for (let i = 0; i < Math.max(pa.length, pb.length); i++) {
            const d = (pa[i] ?? 0) - (pb[i] ?? 0);
            if (d !== 0) return d > 0;
        }
        return false;
    }

    function normalise(t, source) {
        return {
            id: String(t.id ?? ""), name: String(t.name ?? t.id ?? ""), author: String(t.author ?? ""),
            version: String(t.version ?? ""), description: String(t.description ?? ""),
            tags: Array.isArray(t.tags) ? t.tags.map(String) : [], category: String(t.category ?? ""),
            previews: (Array.isArray(t.previews) ? t.previews : []).map(p => root.imageUrl(String(p))),
            download: String(t.download ?? ""), sha256: String(t.sha256 ?? ""), size: Number(t.size ?? 0),
            animated: !!t.animated, source: source
        };
    }

    function installedTheme(id) {
        return installed.find(t => t.id === id) ?? null;
    }
    function catalogTheme(id) {
        return catalog.find(t => t.id === id) ?? null;
    }
    // Themes downloaded from the store, and those added from a file
    readonly property var storeInstalled: installed.filter(t => origins[t.id] === "catalog")
    readonly property var localInstalled: installed.filter(t => origins[t.id] !== "catalog")

    // Install state of a theme: notInstalled | downloading | installing | installed | update | applied | error
    function stateOf(id) {
        const forced = Quickshell.env("II_THEMESTORE_FORCE") ?? "";
        if (forced.length > 0) return forced;
        const job = jobs[id];
        if (job) return job.phase;
        const have = installedTheme(id);
        if (!have) return "notInstalled";
        const cat = catalogTheme(id);
        if (cat && versionNewer(cat.version, have.version)) return "update";
        return appliedId === id ? "applied" : "installed";
    }
    function progressOf(id) {
        const forced = Quickshell.env("II_THEMESTORE_FORCE") ?? "";
        if (forced === "downloading") return 0.42;
        return jobs[id]?.progress ?? 0;
    }
    function errorOf(id) {
        return jobs[id]?.error ?? "";
    }
    function setJob(id, job) {
        const copy = Object.assign({}, jobs);
        if (job) copy[id] = job; else delete copy[id];
        jobs = copy;
    }

    // ---- catalog -------------------------------------------------------------------------

    function refresh() {
        if (catalogState === "loading") return;
        catalogState = "loading";
        catalogError = "";
        if (fake === "loading") return; // stays loading (screenshots)
        if (fake === "offline") {
            loadCache();
            return;
        }
        if (fake === "empty") {
            applyCatalog('{"format":1,"updated":"","themes":[]}', false);
            return;
        }
        fetchProc.command = ["curl", "-fsSL", "--max-time", "10", "-H", "Accept: application/json", "-H", "Cache-Control: no-cache", catalogUrl];
        fetchProc.running = true;
    }

    // Parses a catalog; returns false when it is not one
    function applyCatalog(text, fresh) {
        let doc;
        try {
            doc = JSON.parse(text);
        } catch (e) {
            return false;
        }
        if (!doc || doc.format !== 1 || !Array.isArray(doc.themes)) return false;
        const seen = {};
        const list = [];
        for (const t of doc.themes) {
            if (!t || typeof t.id !== "string" || !/^[a-z0-9][a-z0-9-]{0,47}$/.test(t.id) || seen[t.id]) continue;
            seen[t.id] = true;
            list.push(root.normalise(t, "catalog"));
        }
        catalog = list;
        catalogUpdated = String(doc.updated ?? "");
        catalogState = fresh ? "ready" : (fake === "empty" ? "ready" : "offline");
        if (fresh) cacheFile.setText(text);
        catalogLoaded();
        return true;
    }

    function loadCache() {
        cacheFile.wanted = true;
        cacheFile.reload();
    }

    Process {
        id: fetchProc
        stdout: StdioCollector {
            id: fetchOut
        }
        stderr: StdioCollector {
            id: fetchErr
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && root.applyCatalog(fetchOut.text, true)) return;
            root.catalogError = exitCode === 0 ? Translation.tr("The catalog is not in the expected format.")
                : Translation.tr("Could not reach the theme server.") + (fetchErr.text.trim().length > 0 ? ` (${fetchErr.text.trim().replace(/^curl: /, "")})` : "");
            root.loadCache();
        }
    }

    FileView {
        id: cacheFile
        property bool wanted: false // the file also loads by itself at start; only a request counts
        path: `${root.cacheDir}/catalog.json`
        printErrors: false
        onLoaded: {
            if (wanted && root.catalogState === "loading" && !root.applyCatalog(text(), false)) root.catalogState = "error";
            wanted = false;
        }
        onLoadFailed: error => {
            if (wanted && root.catalogState === "loading") root.catalogState = "error";
            wanted = false;
        }
    }

    // ---- installed themes ----------------------------------------------------------------

    function refreshInstalled() {
        listProc.running = true;
    }

    Process {
        id: listProc
        command: ["python3", "-I", root.tool, "list", "--dest", root.destDir]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.installed = JSON.parse(text).map(t => root.normalise(t, "installed"));
                } catch (e) {
                    root.installed = [];
                }
                if (root.finishing.length > 0) {
                    root.setJob(root.finishing, null);
                    root.finishing = "";
                }
            }
        }
    }

    // ---- downloads and install -----------------------------------------------------------

    function download(theme) {
        if (busyId.length > 0 || !theme.download) return;
        busyId = theme.id;
        setJob(theme.id, { phase: "downloading", progress: 0, error: "" });
        downloadProc.theme = theme;
        downloadProc.zip = `${cacheDir}/downloads/${theme.id}.zip`;
        // curl draws "###  12.3%" on stderr: the progress bar of the page
        downloadProc.command = ["curl", "-fL", "--max-time", "300", "--create-dirs", "-#", "-o", downloadProc.zip, theme.download];
        downloadProc.running = true;
    }

    Process {
        id: downloadProc
        property var theme: ({})
        property string zip: ""
        property string errorText: ""
        stderr: SplitParser {
            splitMarker: "\r"
            onRead: data => {
                const m = /(\d+(?:\.\d+)?)%/.exec(data);
                if (m) root.setJob(downloadProc.theme.id, { phase: "downloading", progress: Math.min(1, Number(m[1]) / 100), error: "" });
                else if (data.trim().length > 0 && !/^[#\s]/.test(data)) downloadProc.errorText = data.trim();
            }
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.failJob(theme.id, errorText || Translation.tr("The download failed."));
                return;
            }
            root.setJob(theme.id, { phase: "installing", progress: 1, error: "" });
            // The pack must match the catalog's checksum and id before anything is unpacked
            installProc.themeId = theme.id;
            installProc.fromStore = true;
            installProc.command = ["python3", "-I", root.tool, "install", zip, "--dest", root.destDir, "--sha256", theme.sha256, "--expect-id", theme.id];
            installProc.running = true;
        }
    }

    function failJob(id, message) {
        setJob(id, { phase: "error", progress: 0, error: message });
        if (busyId === id) busyId = "";
    }

    Process {
        id: installProc
        property string themeId: ""
        property bool fromStore: false
        stdout: StdioCollector {
            id: installOut
        }
        stderr: StdioCollector {
            id: installErr
        }
        onExited: (exitCode, exitStatus) => {
            const id = themeId;
            if (exitCode !== 0) {
                const message = installErr.text.trim().replace(/^invalid: /, "");
                if (fromStore) root.failJob(id, message);
                else root.importStatus = Translation.tr("Could not add the theme: %1").arg(message);
                root.importBusy = false;
                return;
            }
            let info = {};
            try {
                info = JSON.parse(installOut.text);
            } catch (e) {}
            const origin = Object.assign({}, root.origins);
            if (fromStore) origin[info.id ?? id] = "catalog"; else delete origin[info.id ?? id];
            root.origins = origin;
            root.saveState();
            if (fromStore) {
                root.finishing = id; // the job stays until the installed list has it, so the button never flickers back to Download
                root.busyId = "";
            } else {
                root.importStatus = Translation.tr("Added “%1”.").arg(info.name ?? "");
                root.importBusy = false;
            }
            root.refreshInstalled();
        }
    }

    // ---- import from a file --------------------------------------------------------------

    function pickAndImport() {
        if (importBusy) return;
        pickProc.running = true;
    }
    function importFile(path) {
        importBusy = true;
        importStatus = Translation.tr("Checking the theme…");
        checkProc.zip = path;
        checkProc.command = ["python3", "-I", root.tool, "check", path];
        checkProc.running = true;
    }

    Process {
        id: pickProc
        command: ["kdialog", "--title", Translation.tr("Choose a theme pack"), "--getopenfilename", FileUtils.trimFileProtocol(Directories.home), "*.zip|Theme pack (*.zip)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0) root.importFile(path);
            }
        }
    }
    Process {
        id: checkProc
        property string zip: ""
        stderr: StdioCollector {
            id: checkErr
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.importStatus = Translation.tr("Could not add the theme: %1").arg(checkErr.text.trim().replace(/^invalid: /, ""));
                root.importBusy = false;
                return;
            }
            installProc.themeId = "";
            installProc.fromStore = false;
            installProc.command = ["python3", "-I", root.tool, "install", zip, "--dest", root.destDir];
            installProc.running = true;
        }
    }

    // ---- remove --------------------------------------------------------------------------

    function remove(id) {
        removeProc.themeId = id;
        removeProc.command = ["python3", "-I", root.tool, "remove", id, "--dest", root.destDir];
        removeProc.running = true;
    }
    Process {
        id: removeProc
        property string themeId: ""
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                const origin = Object.assign({}, root.origins);
                delete origin[themeId];
                root.origins = origin;
                // The wallpaper of a deleted theme would vanish: forget the applied mark, keep the snapshot to restore
                if (root.appliedId === themeId) root.appliedId = "";
                root.saveState();
            }
            root.refreshInstalled();
        }
    }

    // ---- export the current look ---------------------------------------------------------

    function exportLook(name, author, outPath) {
        exportProc.outPath = outPath;
        const mode = Appearance.m3colors.darkmode ? "dark" : "light";
        exportProc.command = ["python3", "-I", root.tool, "make", "--config", Directories.shellConfigPath, "-o", outPath,
            "--name", name, "--author", author, "--mode", mode];
        importBusy = true;
        importStatus = Translation.tr("Exporting your look…");
        exportProc.running = true;
    }
    Process {
        id: exportProc
        property string outPath: ""
        stderr: StdioCollector {
            id: exportErr
        }
        onExited: (exitCode, exitStatus) => {
            root.importBusy = false;
            root.importStatus = exitCode === 0 ? Translation.tr("Saved to %1").arg(outPath)
                : Translation.tr("Could not export: %1").arg(exportErr.text.trim());
        }
    }
    function pickExportPath(name, author) {
        exportPick.name = name;
        exportPick.author = author;
        exportPick.running = true;
    }
    Process {
        id: exportPick
        property string name: ""
        property string author: ""
        command: ["kdialog", "--title", Translation.tr("Save theme pack"), "--getsavefilename", `${FileUtils.trimFileProtocol(Directories.home)}/${name.toLowerCase().replace(/[^a-z0-9]+/g, "-")}.zip`, "*.zip|Theme pack (*.zip)"]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0) root.exportLook(exportPick.name, exportPick.author, path);
            }
        }
    }

    // ---- apply and restore ---------------------------------------------------------------

    function getOption(path) {
        let node = Config.options;
        for (const part of path.split(".")) {
            if (node === undefined || node === null) return null;
            node = node[part];
        }
        return node === undefined ? null : node;
    }

    // Steps run one after another: ["set", [[path, value], ...]] writes the config (then waits for
    // it to reach the file, which switchwall.sh reads); ["script", [args]] runs the shell's own switch script.
    property var steps: []
    property int stepIndex: 0

    function runSteps(list) {
        steps = list;
        stepIndex = 0;
        nextStep();
    }
    function nextStep() {
        if (stepIndex >= steps.length) return;
        const step = steps[stepIndex++];
        if (step[0] === "set") {
            for (const [path, value] of step[1]) if (value !== null) Config.setNestedValue(path, value);
            settleTimer.restart();
        } else if (noApply) {
            console.log(`[ThemeStore] NOAPPLY: would run switchwall.sh ${step[1].join(" ")}`);
            nextStep();
        } else {
            scriptProc.command = [Directories.wallpaperSwitchScriptPath, ...step[1]];
            scriptProc.running = true;
        }
    }
    Timer {
        id: settleTimer
        interval: 350 // the config is written 50 ms after a change
        onTriggered: root.nextStep()
    }
    Process {
        id: scriptProc
        onExited: root.nextStep()
    }

    // Plan of an installed theme as the tool validated it (a fresh read: the folder may have changed)
    property var pendingPlan: null
    property string planFor: ""
    property string planError: ""
    property bool planApplyWhenReady: false

    function requestPlan(id, thenApply) {
        planFor = id;
        planError = "";
        planApplyWhenReady = thenApply;
        planProc.command = ["python3", "-I", root.tool, "plan", id, "--dest", root.destDir];
        planProc.running = true;
    }
    Process {
        id: planProc
        stdout: StdioCollector {
            id: planOut
        }
        stderr: StdioCollector {
            id: planErr
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.pendingPlan = null;
                root.planError = planErr.text.trim().replace(/^invalid: /, "");
                return;
            }
            try {
                root.pendingPlan = JSON.parse(planOut.text);
            } catch (e) {
                root.pendingPlan = null;
                return;
            }
            if (root.planApplyWhenReady) root.applyPlan(root.pendingPlan);
        }
    }

    // The explicit user action: remember what is about to change, then change it
    function apply(id) {
        requestPlan(id, true);
    }

    function applyPlan(plan) {
        const dark = Appearance.m3colors.darkmode;
        const touchesLook = plan.wallpaper || plan.colors.mode !== "keep" || plan.colors.scheme !== "keep" || plan.colors.accent;
        const keys = plan.settings.map(s => s.key);
        if (touchesLook) for (const extra of ["background.wallpaperPath", "background.animatedLayers.enable", "appearance.palette.type", "appearance.palette.accentColor"]) if (keys.indexOf(extra) < 0) keys.push(extra);

        // Keep the very first look: applying a second theme still restores to the look before the store
        const snap = snapshot ?? { themeId: plan.id, keys: {}, dark: dark };
        for (const k of keys) if (!(k in snap.keys)) snap.keys[k] = getOption(k);
        snap.themeId = plan.id;

        snapshot = snap;
        appliedId = plan.id;
        saveState();

        const mode = plan.colors.mode !== "keep" ? plan.colors.mode : (dark ? "dark" : "light");
        const list = [["set", plan.settings.map(s => [s.key, s.value])]];
        if (plan.wallpaper) {
            list.push(["script", ["--mode", mode, "--image", plan.wallpaper]]); // clears the accent, like choosing any wallpaper
            if (plan.colors.accent) {
                list.push(["set", [["appearance.palette.accentColor", plan.colors.accent]]]);
                list.push(["script", ["--noswitch", "--mode", mode]]);
            }
        } else if (touchesLook) {
            list.push(["script", plan.colors.mode !== "keep" ? ["--noswitch", "--mode", mode] : ["--noswitch"]]);
        }
        runSteps(list);
    }

    function restore() {
        if (!snapshot) return;
        const snap = snapshot;
        const pairs = Object.keys(snap.keys).filter(k => k !== "background.wallpaperPath").map(k => [k, snap.keys[k]]);
        const mode = snap.dark ? "dark" : "light";
        const oldWallpaper = snap.keys["background.wallpaperPath"] ?? "";
        const oldAccent = snap.keys["appearance.palette.accentColor"] ?? "";
        const list = [["set", pairs]];
        if (oldWallpaper.length > 0) {
            list.push(["script", ["--mode", mode, "--image", oldWallpaper]]);
            if (oldAccent.length > 0) {
                list.push(["set", [["appearance.palette.accentColor", oldAccent]]]);
                list.push(["script", ["--noswitch", "--mode", mode]]);
            }
        } else {
            list.push(["script", ["--noswitch", "--mode", mode]]);
        }
        snapshot = null;
        appliedId = "";
        saveState();
        runSteps(list);
    }

    // ---- state file ----------------------------------------------------------------------

    function saveState() {
        stateFile.setText(JSON.stringify({ appliedId: appliedId, snapshot: snapshot, origins: origins }, null, 2));
    }

    FileView {
        id: stateFile
        path: `${root.stateDir}/state.json`
        printErrors: false
        onLoaded: {
            try {
                const doc = JSON.parse(text());
                root.appliedId = doc.appliedId ?? "";
                root.snapshot = doc.snapshot ?? null;
                root.origins = doc.origins ?? ({});
            } catch (e) {}
        }
    }

    Process {
        id: prepareDirs
        command: ["mkdir", "-p", root.cacheDir, root.stateDir]
        running: true
    }

    Component.onCompleted: refreshInstalled()
}
