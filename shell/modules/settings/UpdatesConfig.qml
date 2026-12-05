import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Software update: repo packages (checkupdates), AUR (yay -Qua) and Flatpak.
 * Checking needs no privileges; installing runs in a terminal (sudo / fingerprint there).
 */
ContentPage {
    id: page
    forceWidth: true

    property var pacmanUpdates: []
    property var aurUpdates: []
    property var flatpakUpdates: []
    property var ignoredPackages: []
    property string lastChecked: ""
    readonly property bool checking: pacmanProc.running || aurProc.running || flatpakProc.running
    readonly property int total: pacmanUpdates.length + aurUpdates.length + flatpakUpdates.length

    function parsePackageLines(text) {
        return text.split("\n").map(l => l.trim()).filter(l => l.length > 0 && l.includes("->")).map(l => {
            const m = l.match(/^(\S+)\s+(\S+)\s+->\s+(\S+)/);
            return m ? { name: m[1], from: m[2], to: m[3] } : null;
        }).filter(x => x !== null);
    }
    function check() {
        pacmanProc.running = true;
        aurProc.running = true;
        flatpakProc.running = true;
        ignoredProc.running = true;
    }
    function runTask(title, command) {
        taskProc.command = SettingsActions.terminalCommand(title, command);
        taskProc.running = true;
    }

    Component.onCompleted: check()
    onCheckingChanged: if (!checking) lastChecked = Qt.locale().toString(new Date(), "hh:mm")

    Process {
        id: pacmanProc
        environment: ({ "LC_ALL": "C" })
        command: ["bash", "-c", "checkupdates 2>/dev/null; true"]
        stdout: StdioCollector {
            onStreamFinished: page.pacmanUpdates = page.parsePackageLines(text)
        }
    }
    Process {
        id: aurProc
        environment: ({ "LC_ALL": "C" })
        command: ["bash", "-c", "command -v yay >/dev/null && yay -Qua 2>/dev/null; true"]
        stdout: StdioCollector {
            onStreamFinished: page.aurUpdates = page.parsePackageLines(text)
        }
    }
    Process {
        id: flatpakProc
        environment: ({ "LC_ALL": "C" })
        command: ["bash", "-c", "command -v flatpak >/dev/null && flatpak remote-ls --updates --columns=application,version 2>/dev/null; true"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seen = {};
                page.flatpakUpdates = text.split("\n").map(l => l.trim()).filter(l => l.length > 0).map(l => {
                    const [name, version] = l.split("\t");
                    return { name: name, from: "", to: version ?? "" };
                }).filter(u => {
                    if (seen[u.name]) return false; // runtimes can be listed once per branch/arch
                    seen[u.name] = true;
                    return true;
                });
            }
        }
    }
    Process {
        id: ignoredProc
        command: ["pacman-conf", "IgnorePkg"]
        stdout: StdioCollector {
            onStreamFinished: page.ignoredPackages = text.split("\n").map(l => l.trim()).filter(l => l.length > 0)
        }
    }
    // Terminal task; re-check when the window is closed
    Process {
        id: taskProc
        onExited: page.check()
    }

    component UpdateList: ColumnLayout {
        id: updateList
        required property var updates
        property bool showAll: false
        readonly property int limit: 6
        readonly property bool drawsOwnSegment: true // The rows are segments themselves
        Layout.fillWidth: true
        spacing: 2

        Repeater {
            model: updateList.showAll ? updateList.updates : updateList.updates.slice(0, updateList.limit)
            delegate: SegmentedRow {
                required property var modelData
                required property int index
                readonly property bool held: page.ignoredPackages.includes(modelData.name)
                interactive: false
                // Always followed by the section's action row, so only the top is rounded
                segmentFirst: index === 0
                segmentLast: false
                title: modelData.name
                subtitle: (modelData.from ? `${modelData.from}  →  ${modelData.to}` : modelData.to)
                    + (held ? "  ·  " + Translation.tr("held back (IgnorePkg)") : "")
                colFill: Appearance.colors.colSurfaceContainerHigh
            }
        }
        SegmentedRow {
            visible: updateList.updates.length > updateList.limit
            segmentFirst: false
            segmentLast: false
            icon: updateList.showAll ? "expand_less" : "expand_more"
            title: updateList.showAll ? Translation.tr("Show less") : Translation.tr("Show all %1").arg(updateList.updates.length)
            colFill: Appearance.colors.colSurfaceContainerHigh
            onClicked: updateList.showAll = !updateList.showAll
        }
    }

    // Overall status and the main actions
    SettingsBanner {
        tone: page.total > 0 && !page.checking ? "primary" : "surface"
        icon: page.checking ? "sync" : page.total > 0 ? "system_update" : "verified"
        title: page.checking ? Translation.tr("Checking for updates…")
            : page.total > 0 ? Translation.tr("%1 updates available").arg(page.total)
            : Translation.tr("Your system is up to date")
        text: Translation.tr("%1 system · %2 AUR · %3 Flatpak").arg(page.pacmanUpdates.length).arg(page.aurUpdates.length).arg(page.flatpakUpdates.length)
            + (page.lastChecked ? "  ·  " + Translation.tr("checked at %1").arg(page.lastChecked) : "")
        secondaryLabel: page.checking ? "" : Translation.tr("Check again")
        primaryLabel: page.total > 0 && !page.checking ? Translation.tr("Update") : ""
        onSecondaryClicked: page.check()
        onPrimaryClicked: page.runTask(Translation.tr("System update"), "yay -Syu; command -v flatpak >/dev/null && flatpak update")
    }

    ContentSection {
        visible: page.pacmanUpdates.length > 0
        title: Translation.tr("System packages (%1)").arg(page.pacmanUpdates.length)
        UpdateList {
            updates: page.pacmanUpdates
        }
        SegmentedRow {
            icon: "deployed_code_update"
            title: Translation.tr("Update system packages only")
            subtitle: "sudo pacman -Syu"
            onClicked: page.runTask(Translation.tr("System packages"), "sudo pacman -Syu")
        }
    }

    ContentSection {
        visible: page.aurUpdates.length > 0
        title: Translation.tr("AUR (%1)").arg(page.aurUpdates.length)
        UpdateList {
            updates: page.aurUpdates
        }
        SegmentedRow {
            icon: "package_2"
            title: Translation.tr("Update AUR packages only")
            subtitle: "yay -Sua"
            onClicked: page.runTask(Translation.tr("AUR packages"), "yay -Sua")
        }
    }

    ContentSection {
        visible: page.flatpakUpdates.length > 0
        title: Translation.tr("Flatpak (%1)").arg(page.flatpakUpdates.length)
        UpdateList {
            updates: page.flatpakUpdates
        }
        SegmentedRow {
            icon: "apps"
            title: Translation.tr("Update Flatpak apps only")
            subtitle: "flatpak update"
            onClicked: page.runTask(Translation.tr("Flatpak"), "flatpak update")
        }
    }

    ContentSection {
        title: Translation.tr("Maintenance")
        SegmentedRow {
            icon: "cleaning_services"
            title: Translation.tr("Remove orphan packages")
            subtitle: Translation.tr("Dependencies nothing needs anymore")
            onClicked: page.runTask(Translation.tr("Orphan packages"), "orphans=$(pacman -Qdtq); if [ -n \"$orphans\" ]; then sudo pacman -Rns $orphans; else echo " + SettingsActions.shellQuote(Translation.tr("No orphan packages.")) + "; fi")
        }
        SegmentedRow {
            icon: "inventory_2"
            title: Translation.tr("Clean package cache")
            subtitle: Translation.tr("Keep the last 2 versions, drop uninstalled ones")
            onClicked: page.runTask(Translation.tr("Package cache"), "sudo paccache -rk2 && sudo paccache -ruk0")
        }
        SegmentedRow {
            icon: "layers_clear"
            title: Translation.tr("Remove unused Flatpak runtimes")
            onClicked: page.runTask(Translation.tr("Flatpak runtimes"), "flatpak uninstall --unused")
        }
        SegmentedRow {
            icon: "speed"
            title: Translation.tr("Rank mirrors")
            subtitle: Translation.tr("Pick the fastest CachyOS / Arch mirrors")
            onClicked: page.runTask(Translation.tr("Mirrors"), "sudo cachyos-rate-mirrors")
        }
        SegmentedRow {
            icon: "history"
            title: Translation.tr("Update history")
            subtitle: "/var/log/pacman.log"
            onClicked: page.runTask(Translation.tr("Update history"), "grep -E '\\[ALPM\\] (upgraded|installed|removed)' /var/log/pacman.log | tail -n 300 | less +G")
        }
    }

    ContentSection {
        title: Translation.tr("Notifications")
        ConfigSwitch {
            buttonIcon: "notifications"
            text: Translation.tr("Check for updates in the background")
            checked: Config.options.updates.enableCheck
            onCheckedChanged: Config.options.updates.enableCheck = checked
        }
        ConfigSpinBox {
            visible: Config.options.updates.enableCheck
            icon: "schedule"
            text: Translation.tr("Check every (minutes)")
            from: 15
            to: 1440
            stepSize: 15
            value: Config.options.updates.checkInterval
            onValueChanged: Config.options.updates.checkInterval = value
        }
    }
}
