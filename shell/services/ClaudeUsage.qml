pragma Singleton

// Claude plan limits for the "Limit usages" tab in Quick Glance.
//
// Opt-in (Config.options.sidebar.claudeUsage.enable, off by default): while it is off nothing
// runs and no file is read.
//
// Primary source: scripts/claude-usage/fetch.sh, run every 60 s. It asks api.anthropic.com
// (/api/oauth/usage) with the Claude Code OAuth token, passed on stdin; the token never reaches
// QML. Result: ~/.cache/claude-usage/oauth.json. Works without any open Claude Code session and
// includes per-model weekly limits (Fable).
// Fallback: ~/.cache/claude-usage/latest.json, written by ~/.claude/statusline-usage.sh from open
// Claude Code sessions (5 h + weekly only). Also gives the current model name.

import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common
import qs.modules.common.functions

Singleton {
    id: root

    readonly property string cacheDir: FileUtils.trimFileProtocol(`${Directories.genericCache}/claude-usage`)
    readonly property string fetchScript: FileUtils.trimFileProtocol(Quickshell.shellPath("scripts/claude-usage/fetch.sh"))
    readonly property bool enabled: Config.options.sidebar.claudeUsage.enable
    readonly property int refreshSeconds: 60
    readonly property int staleSeconds: 10 * 60

    property bool available: false
    property string source: "" // "api" | "session"
    property string error: ""  // last API error code, "" when fine
    property int capturedAt: 0
    property string modelName: ""
    property var fiveHour: null // { used, resetsAt } or null
    property var weekly: null
    property var fable: null
    property int now: Math.floor(Date.now() / 1000)

    property var apiData: null
    property var sessionData: null

    readonly property int age: capturedAt > 0 ? Math.max(0, now - capturedAt) : -1
    readonly property bool stale: age < 0 || age > staleSeconds

    function epoch(v: var): int {
        if (v === undefined || v === null || v === "")
            return 0;
        if (typeof v === "number")
            return Math.floor(v);
        const ms = Date.parse(v);
        return isNaN(ms) ? 0 : Math.floor(ms / 1000);
    }

    function win(used: var, resetsAt: var): var {
        if (used === undefined || used === null)
            return null;
        return {
            used: Math.max(0, Math.min(100, Number(used))),
            resetsAt: epoch(resetsAt)
        };
    }

    function rebuild(): void {
        const api = root.apiData;
        const ses = root.sessionData;
        root.modelName = ses?.model?.display_name ?? "";

        if (api?.ok && api.data) {
            const limits = api.data.limits ?? [];
            const pick = pred => limits.find(pred);
            const pct = l => l ? (l.percent_precise ?? l.percent) : null;
            const s = pick(l => l.kind === "session");
            const w = pick(l => l.kind === "weekly_all");
            const f = pick(l => l.kind === "weekly_scoped" && (l.scope?.model?.display_name ?? "").toLowerCase() === "fable");
            root.fiveHour = s ? win(pct(s), s.resets_at) : win(api.data.five_hour?.utilization, api.data.five_hour?.resets_at);
            root.weekly = w ? win(pct(w), w.resets_at) : win(api.data.seven_day?.utilization, api.data.seven_day?.resets_at);
            root.fable = f ? win(pct(f), f.resets_at) : null;
            root.capturedAt = Number(api.fetched_at ?? 0);
            root.source = "api";
            root.error = "";
        } else {
            root.error = api?.error ?? "";
            const rl = ses?.rate_limits ?? {};
            root.fiveHour = win(rl.five_hour?.used_percentage, rl.five_hour?.resets_at);
            root.weekly = win(rl.seven_day?.used_percentage, rl.seven_day?.resets_at);
            root.fable = null;
            root.capturedAt = Number(ses?.captured_at ?? 0);
            root.source = ses ? "session" : "";
        }
        root.available = root.fiveHour !== null || root.weekly !== null;
    }

    function parseInto(text: string, prop: string): void {
        try {
            root[prop] = JSON.parse(text);
        } catch (e) {
            root[prop] = null;
        }
        rebuild();
    }

    // "in 2 h 14 min", "in 3 d 4 h"
    function formatReset(t: int): string {
        if (!t)
            return "";
        const s = t - root.now;
        if (s <= 0)
            return Translation.tr("now");
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        if (d > 0)
            return Translation.tr("in %1 d %2 h").arg(d).arg(h);
        if (h > 0)
            return Translation.tr("in %1 h %2 min").arg(h).arg(m);
        return Translation.tr("in %1 min").arg(Math.max(1, m));
    }

    // Whole sentence, so translators can reorder the words.
    function formatAge(): string {
        if (root.age < 0)
            return Translation.tr("No data");
        if (root.age < 90)
            return Translation.tr("Updated just now");
        if (root.age < 3600)
            return Translation.tr("Updated %1 min ago").arg(Math.floor(root.age / 60));
        return Translation.tr("Updated %1 h ago").arg(Math.floor(root.age / 3600));
    }

    function errorText(): string {
        switch (root.error) {
        case "token_expired": return Translation.tr("Token expired, open Claude Code");
        case "no_credentials": return Translation.tr("Not signed in to Claude Code");
        case "network": return Translation.tr("No network");
        case "": return "";
        default: return Translation.tr("API error");
        }
    }

    function refresh(): void {
        if (!root.enabled)
            return;
        root.now = Math.floor(Date.now() / 1000);
        if (!fetcher.running)
            fetcher.running = true;
    }

    Process {
        id: fetcher
        command: [root.fetchScript]
        onExited: apiFile.reload()
    }

    FileView {
        id: apiFile
        path: `${root.cacheDir}/oauth.json`
        onLoaded: root.parseInto(text(), "apiData")
        onLoadFailed: root.parseInto("", "apiData")
    }

    FileView {
        id: sessionFile
        path: root.enabled ? `${root.cacheDir}/latest.json` : ""
        watchChanges: root.enabled
        onFileChanged: reload()
        onLoaded: root.parseInto(text(), "sessionData")
        onLoadFailed: root.parseInto("", "sessionData")
    }

    Timer {
        interval: root.refreshSeconds * 1000
        running: root.enabled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
