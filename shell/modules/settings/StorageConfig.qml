import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * Storage: the home filesystem as a usage bar, then one row per category. Category sizes come
 * from scripts/storage/scan.sh, run in the background at low priority after the page shows and
 * cached (with a timestamp) so that reopening the page is instant.
 */
ContentPage {
    id: page
    forceWidth: true
    headerActions: [{ icon: "refresh", tooltip: Translation.tr("Recalculate"), run: () => page.rescan() }]

    signal openPage(string name)
    signal openPageWith(string name, var args)

    readonly property string script: Quickshell.shellPath("scripts/storage/scan.sh")
    readonly property string cacheDir: FileUtils.trimFileProtocol(`${Directories.cache}/storage`)
    readonly property int staleAfter: 600 // seconds

    property var sizes: ({}) // category -> bytes
    property real stamp: 0 // epoch seconds of the cached sizes
    property real fsTotal: 0
    property real fsUsed: 0

    readonly property var categories: [
        { key: "apps", icon: "apps", label: Translation.tr("Apps") },
        { key: "images", icon: "photo_library", label: Translation.tr("Images") },
        { key: "videos", icon: "movie", label: Translation.tr("Videos") },
        { key: "audio", icon: "music_note", label: Translation.tr("Audio") },
        { key: "documents", icon: "description", label: Translation.tr("Documents") },
        { key: "downloads", icon: "download", label: Translation.tr("Downloads") },
        { key: "trash", icon: "delete", label: Translation.tr("Trash") },
        { key: "system", icon: "database", label: Translation.tr("System & other") }
    ]
    readonly property var measuredKeys: ["apps", "images", "videos", "audio", "documents", "downloads", "trash"]

    // System is what is left once the measured categories are taken off the used space
    function sizeOf(key) {
        if (key !== "system") return page.sizes[key];
        if (page.fsUsed <= 0 || page.measuredKeys.some(k => page.sizes[k] === undefined)) return undefined;
        return Math.max(0, page.fsUsed - page.measuredKeys.reduce((sum, k) => sum + page.sizes[k], 0));
    }
    function sizeText(key) {
        const s = page.sizeOf(key);
        return s === undefined ? Translation.tr("Calculating…") : Drives.formatSize(s);
    }
    function ageText() {
        if (page.stamp <= 0) return "";
        const minutes = Math.max(0, Math.round((Date.now() / 1000 - page.stamp) / 60));
        return minutes < 1 ? Translation.tr("Sizes updated just now") : Translation.tr("Sizes updated %1 min ago").arg(minutes);
    }
    function rescan() {
        if (scanProc.running) return;
        scanProc.running = true;
    }
    function put(key, bytes) {
        const copy = Object.assign({}, page.sizes);
        copy[key] = bytes;
        page.sizes = copy;
    }

    // Everything slow starts a moment after the page is on screen
    Timer {
        running: true
        interval: 60
        onTriggered: {
            dfProc.running = true;
            cacheProc.running = true;
        }
    }
    Component.onDestruction: {
        scanProc.running = false;
        cacheProc.running = false;
    }

    Process {
        id: dfProc
        environment: ({ "LC_ALL": "C" })
        command: ["df", "-B1", "--output=size,used", Quickshell.env("HOME")]
        stdout: StdioCollector {
            onStreamFinished: {
                const p = text.trim().split("\n").pop().trim().split(/\s+/);
                page.fsTotal = Number(p[0]) || 0;
                page.fsUsed = Number(p[1]) || 0;
            }
        }
    }

    Process {
        id: cacheProc
        command: ["bash", page.script, "cache", page.cacheDir]
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("# ")) {
                    page.stamp = Number(line.slice(2)) || 0;
                    return;
                }
                const [key, bytes] = line.split("\t");
                if (key && bytes !== "") page.put(key, Number(bytes));
            }
        }
        onExited: {
            if (page.stamp <= 0 || Date.now() / 1000 - page.stamp > page.staleAfter) page.rescan();
        }
    }

    Process {
        id: scanProc
        command: ["bash", page.script, "sizes", page.cacheDir]
        stdout: SplitParser {
            onRead: line => {
                const [key, bytes] = line.split("\t");
                if (key && bytes !== "") page.put(key, Number(bytes));
            }
        }
        onExited: (code, status) => {
            if (code === 0) page.stamp = Date.now() / 1000;
        }
    }

    SettingsUsageBar {
        usedText: page.fsUsed > 0 ? Drives.formatSize(page.fsUsed) : "…"
        usedLabel: Translation.tr("used")
        totalText: page.fsTotal > 0 ? Translation.tr("%1 total").arg(Drives.formatSize(page.fsTotal)) : ""
        fraction: page.fsTotal > 0 ? page.fsUsed / page.fsTotal : 0
    }

    SettingsBanner {
        icon: "delete_sweep"
        title: Translation.tr("Free up space")
        text: Translation.tr("Open the file manager to review and delete files")
        primaryLabel: Translation.tr("Open Files")
        onPrimaryClicked: Quickshell.execDetached(["xdg-open", Quickshell.env("HOME")])
    }

    ContentSection {
        Repeater {
            model: page.categories
            delegate: SegmentedRow {
                required property var modelData
                icon: modelData.icon
                title: modelData.label
                onClicked: page.openPageWith("StorageCategoryConfig", { category: modelData.key })
                StyledText {
                    text: page.sizeText(modelData.key)
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }
        }
    }

    ContentSection {
        id: otherDisks
        // Mounted volumes of the removable drives the shell already tracks
        readonly property var volumes: {
            const list = [];
            for (const d of Drives.drives)
                for (const v of d.volumes)
                    if (v.mounted && v.total > 0) list.push({ drive: d, volume: v });
            return list;
        }
        visible: volumes.length > 0
        title: Translation.tr("Other storage")

        Repeater {
            model: otherDisks.volumes
            delegate: SegmentedRow {
                required property var modelData
                icon: modelData.drive.icon
                title: modelData.volume.name
                subtitle: Translation.tr("%1 free of %2").arg(Drives.formatSize(modelData.volume.avail)).arg(Drives.formatSize(modelData.volume.total))
                onClicked: Drives.open(modelData.volume.mountpoint)
                StyledProgressBar {
                    implicitWidth: 72
                    value: modelData.volume.total > 0 ? modelData.volume.used / modelData.volume.total : 0
                    highlightColor: value > 0.9 ? Appearance.colors.colError : Appearance.colors.colPrimary
                }
            }
        }
    }

    SettingsFooter {
        visible: page.ageText().length > 0
        text: page.ageText()
    }
}
