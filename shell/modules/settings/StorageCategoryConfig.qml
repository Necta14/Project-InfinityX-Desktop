import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * One storage category (pageArgs.category): its size, folders, the largest items and the
 * cleanup it allows (empty the trash, clean the pacman cache). Measuring runs in the background.
 */
ContentPage {
    id: page
    forceWidth: true
    pageTitle: page.meta.label

    readonly property string category: pageArgs.category ?? "downloads"
    readonly property string script: Quickshell.shellPath("scripts/storage/scan.sh")
    readonly property string cacheDir: FileUtils.trimFileProtocol(`${Directories.cache}/storage`)
    readonly property string home: Quickshell.env("HOME")

    readonly property var infos: ({
        "apps": { label: Translation.tr("Apps"), icon: "apps", note: Translation.tr("Installed packages and Flatpak apps") },
        "images": { label: Translation.tr("Images"), icon: "photo_library" },
        "videos": { label: Translation.tr("Videos"), icon: "movie" },
        "audio": { label: Translation.tr("Audio"), icon: "music_note" },
        "documents": { label: Translation.tr("Documents"), icon: "description" },
        "downloads": { label: Translation.tr("Downloads"), icon: "download" },
        "trash": { label: Translation.tr("Trash"), icon: "delete" },
        "system": { label: Translation.tr("System & other"), icon: "database", note: Translation.tr("Everything else: system files, logs, caches and the rest of your home folder") }
    })
    readonly property var meta: infos[category] ?? infos.downloads

    property real total: -1
    property var dirs: []
    property var largest: [] // [{ bytes, path }]
    property bool topLoaded: false
    property bool hasPaccache: false
    property string message: ""
    property bool messageIsError: false

    // Pacman cache dry run
    property string cacheReport: ""
    property bool cacheCalculating: false
    property bool cacheHasCandidates: false

    function pretty(path) {
        return path.startsWith(page.home) ? "~" + path.slice(page.home.length) : path;
    }
    function baseName(path) {
        return path.slice(path.lastIndexOf("/") + 1);
    }
    function parentName(path) {
        return page.pretty(path.slice(0, path.lastIndexOf("/")));
    }

    // Slow work starts after the page is on screen
    Timer {
        running: true
        interval: 60
        onTriggered: {
            dirsProc.running = true;
            totalProc.running = true;
            topProc.running = true;
            if (page.category === "apps") paccacheCheck.running = true;
        }
    }
    Component.onDestruction: {
        totalProc.running = false;
        topProc.running = false;
        dryRun.running = false;
    }

    Process {
        id: dirsProc
        command: ["bash", page.script, "dirs", page.category]
        stdout: StdioCollector {
            onStreamFinished: page.dirs = text.split("\n").filter(l => l.length > 0)
        }
    }
    // The cache has the total already; measure only when it has not
    Process {
        id: totalProc
        command: ["bash", "-c", `l=$(bash "$1" cache "$2" | grep -P "^$3\\t"); if [ -n "$l" ] || [ "$3" = system ]; then printf '%s\\n' "$l"; else bash "$1" one "$3"; fi`, "sh", page.script, page.cacheDir, page.category]
        stdout: SplitParser {
            onRead: line => {
                const bytes = line.split("\t")[1];
                if (bytes !== undefined && bytes !== "") page.total = Number(bytes);
            }
        }
        onExited: {
            // System has no cached size of its own: used space minus the measured categories
            if (page.category === "system" && page.total < 0) systemTotal.running = true;
        }
    }
    Process {
        id: systemTotal
        environment: ({ "LC_ALL": "C" })
        command: ["bash", "-c", `u=$(df -B1 --output=used "$HOME" | tail -1); s=0; n=0; while IFS=$'\\t' read -r k v; do case "$k" in "#"*|"") ;; *) s=$((s + v)); n=$((n + 1));; esac; done < <(bash "$1" cache "$2"); [ "$n" -ge 7 ] && echo $((u - s)) || echo -1`, "sh", page.script, page.cacheDir]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = Number(text.trim());
                if (v >= 0) page.total = v;
            }
        }
    }
    Process {
        id: topProc
        command: ["bash", page.script, "top", page.category]
        stdout: StdioCollector {
            onStreamFinished: {
                page.largest = text.split("\n").filter(l => l.length > 0).map(l => {
                    const i = l.indexOf("\t");
                    return { bytes: Number(l.slice(0, i)), path: l.slice(i + 1) };
                });
                page.topLoaded = true;
            }
        }
    }

    // ---- Cleanup ----

    function invalidateCache() {
        Quickshell.execDetached(["bash", page.script, "invalidate", page.cacheDir]);
    }
    function refreshAfterCleanup() {
        page.invalidateCache();
        page.total = -1;
        page.topLoaded = false;
        totalProc.running = true;
        topProc.running = true;
    }

    Process {
        id: emptyTrash
        command: ["gio", "trash", "--empty"]
        onExited: (code, status) => {
            page.messageIsError = code !== 0;
            page.message = code === 0 ? Translation.tr("Trash emptied.") : Translation.tr("The trash could not be emptied.");
            page.refreshAfterCleanup();
        }
    }

    Process {
        id: paccacheCheck
        command: ["bash", "-c", "command -v paccache"]
        onExited: (code, status) => page.hasPaccache = code === 0
    }
    // Read-only: -d lists what -r would remove
    Process {
        id: dryRun
        command: ["paccache", "-dk1"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.cacheCalculating = false;
                const m = text.match(/finished dry run: (\d+) candidates? \(disk space saved: ([^)]+)\)/);
                page.cacheHasCandidates = !!m && Number(m[1]) > 0;
                page.cacheReport = page.cacheHasCandidates
                    ? Translation.tr("This removes %1 old package files and frees about %2. The latest version of every package is kept.").arg(m[1]).arg(m[2])
                    : Translation.tr("There is nothing to clean.");
            }
        }
    }
    Process {
        id: cleanCache
        command: ["pkexec", "paccache", "-rk1"]
        onExited: (code, status) => {
            page.messageIsError = code !== 0;
            page.message = code === 0 ? Translation.tr("Package cache cleaned.")
                : (code === 126 || code === 127 ? Translation.tr("Nothing was changed: permission was not granted.") : Translation.tr("The package cache could not be cleaned."));
            page.refreshAfterCleanup();
        }
    }

    SettingsHeader {
        icon: page.meta.icon
        title: page.total >= 0 ? Drives.formatSize(page.total) : Translation.tr("Calculating…")
        summary: ""
    }

    SettingsBanner {
        visible: page.message.length > 0
        tone: page.messageIsError ? "error" : "primary"
        icon: page.messageIsError ? "error" : "check_circle"
        title: page.message
    }

    ContentSection {
        title: Translation.tr("Location")

        SegmentedRow {
            visible: page.meta.note !== undefined
            interactive: false
            title: page.meta.note ?? ""
        }
        Repeater {
            model: page.category === "apps" || page.category === "system" ? [] : page.dirs
            delegate: SegmentedRow {
                required property string modelData
                icon: "folder"
                title: page.pretty(modelData)
                onClicked: Quickshell.execDetached(["xdg-open", modelData])
            }
        }
        SegmentedRow {
            visible: page.category === "system"
            icon: "folder"
            title: Translation.tr("Home folder")
            subtitle: page.pretty(page.home)
            onClicked: Quickshell.execDetached(["xdg-open", page.home])
        }
    }

    ContentSection {
        title: Translation.tr("Largest items")

        SegmentedRow {
            visible: !page.topLoaded
            interactive: false
            title: Translation.tr("Calculating…")
        }
        SegmentedRow {
            visible: page.topLoaded && page.largest.length === 0
            interactive: false
            title: Translation.tr("Nothing here!")
        }
        Repeater {
            model: page.largest
            delegate: SegmentedRow {
                required property var modelData
                interactive: false
                title: page.category === "apps" ? modelData.path : page.baseName(modelData.path)
                subtitle: page.category === "apps" ? "" : page.parentName(modelData.path)
                StyledText {
                    text: Drives.formatSize(modelData.bytes)
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }
        }
    }

    ContentSection {
        visible: page.category === "trash" || (page.category === "apps" && page.hasPaccache)
        title: Translation.tr("Free up space")

        SegmentedRow {
            visible: page.category === "trash"
            icon: "delete_forever"
            title: Translation.tr("Empty trash")
            subtitle: page.total >= 0 ? Translation.tr("Frees %1").arg(Drives.formatSize(page.total)) : ""
            onClicked: confirmTrash.open()
        }
        SegmentedRow {
            visible: page.category === "apps" && page.hasPaccache
            icon: "cleaning_services"
            title: Translation.tr("Clean package cache")
            subtitle: Translation.tr("Removes downloaded package files that are no longer the latest version")
            onClicked: {
                page.cacheReport = "";
                page.cacheHasCandidates = false;
                page.cacheCalculating = true;
                dryRun.running = true;
                confirmCache.open();
            }
        }
    }

    ContentSection {
        visible: page.category !== "apps"
        SegmentedRow {
            icon: "folder_open"
            title: Translation.tr("Open in File Manager")
            onClicked: Quickshell.execDetached(["xdg-open", page.category === "system" ? page.home : (page.dirs[0] ?? page.home)])
        }
    }

    SettingsDialog {
        id: confirmTrash
        title: Translation.tr("Empty trash?")
        acceptText: Translation.tr("Empty trash")
        onAccepted: emptyTrash.running = true
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: Translation.tr("Everything in the trash will be deleted permanently. This cannot be undone.")
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    SettingsDialog {
        id: confirmCache
        title: Translation.tr("Clean package cache?")
        acceptText: Translation.tr("Clean")
        showAccept: page.cacheHasCandidates && !cleanCache.running
        onAccepted: cleanCache.running = true
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: page.cacheCalculating ? Translation.tr("Calculating…")
                : (page.cacheReport + (page.cacheHasCandidates ? " " + Translation.tr("Administrator permission is needed.") : ""))
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
}
