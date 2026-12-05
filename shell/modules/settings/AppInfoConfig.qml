import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * App info (pageArgs.id = desktop entry id), as the phone's: header, Open / Uninstall / Force stop,
 * then permissions (Flatpak), storage, open by default, autostart and the package details.
 * Nothing changes until a button is clicked; uninstalling asks first and only touches pacman or Flatpak.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openPageWith(string name, var args)
    signal goBack()

    readonly property string appId: pageArgs?.id ?? ""
    // Looked up in the entry list itself so it also resolves when the entries finish loading later
    readonly property var entry: DesktopEntries.applications.values.find(a => a.id === appId) ?? null
    pageTitle: entry?.name ?? appId

    property var info: null // output of apps-info.py
    property bool autostartOn: false
    property bool autostartFileExists: false
    property string taskError: ""
    property bool taskRunning: false

    readonly property string source: info?.source ?? ""
    readonly property string packageName: info?.package ?? ""
    // Packages that would break the system or this shell when removed
    readonly property bool protectedPackage: ["pacman", "base", "systemd", "bash", "glibc", "filesystem", "linux", "hyprland",
        "quickshell", "quickshell-git", "polkit", "sudo", "networkmanager"].includes(packageName) || packageName.startsWith("linux-")
    readonly property bool canUninstall: !taskRunning && packageName.length > 0 && !protectedPackage
        && (source === "pacman" || source === "aur" || source === "flatpak")

    // Windows of this app, matched by window class (Hyprland), so Force stop has something to stop
    readonly property var appWindows: {
        const wanted = [appId, entry?.startupClass, entry?.icon, entry?.name].filter(x => x && x.length > 0).map(x => x.toLowerCase());
        return HyprlandData.windowList.filter(w => wanted.includes((w.class ?? "").toLowerCase()) || wanted.includes((w.initialClass ?? "").toLowerCase()));
    }
    readonly property bool running: appWindows.length > 0

    function permissionSummary() {
        const p = info?.permissions ?? [];
        return p.length === 0 ? Translation.tr("No special permissions") : p.slice(0, 3).join(", ") + (p.length > 3 ? "…" : "");
    }
    function openByDefaultSummary() {
        const all = (info?.types ?? []).concat(info?.schemes ?? []);
        if (all.length === 0) return Translation.tr("Does not open files or links");
        const def = all.filter(t => t.isDefault).length;
        return def === 0 ? Translation.tr("Not the default for any of %1 types").arg(all.length)
            : Translation.tr("Default for %1 of %2 types").arg(def).arg(all.length);
    }
    function setAutostart(on) {
        autostartOn = on;
        autostartProc.command = autostartFileExists
            ? ["python3", `${AppsUtil.scripts}/autostart.py`, "set", `${appId}.desktop`, on ? "on" : "off"]
            : ["python3", `${AppsUtil.scripts}/autostart.py`, "add", appId];
        autostartProc.running = true;
    }
    function uninstall() {
        taskError = "";
        taskRunning = true;
        uninstallProc.command = source === "flatpak"
            ? ["flatpak", "uninstall", "-y", "--noninteractive", packageName]
            : ["pkexec", "pacman", "-R", "--noconfirm", "--", packageName];
        uninstallProc.running = true;
    }
    function forceStop() {
        if (source === "flatpak") {
            Quickshell.execDetached(["flatpak", "kill", appId]);
        } else {
            const pids = appWindows.map(w => String(w.pid)).filter(p => p !== "0" && p !== "undefined");
            if (pids.length > 0) Quickshell.execDetached(["kill", "-KILL"].concat(pids));
        }
        HyprlandData.updateWindowList();
    }

    // Look-ups start after the first frame, so the page is on screen immediately
    Timer {
        interval: 1
        running: true
        onTriggered: {
            infoProc.running = true;
            autostartListProc.running = true;
        }
    }
    Process {
        id: infoProc
        command: ["python3", `${AppsUtil.scripts}/apps-info.py`, page.appId]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.info = JSON.parse(text);
                } catch (e) {
                    page.info = ({});
                }
            }
        }
    }
    Process {
        id: autostartListProc
        command: ["python3", `${AppsUtil.scripts}/autostart.py`, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const mine = JSON.parse(text).entries.find(e => e.file === `${page.appId}.desktop`);
                    page.autostartFileExists = mine !== undefined;
                    page.autostartOn = mine?.enabled ?? false;
                } catch (e) {
                    page.autostartOn = false;
                }
            }
        }
    }
    Process {
        id: autostartProc
        onExited: autostartListProc.running = true
    }
    Process {
        id: uninstallProc
        stderr: StdioCollector { id: uninstallErr }
        onExited: code => {
            page.taskRunning = false;
            if (code === 0) page.goBack();
            else page.taskError = code === 126 || code === 127 ? Translation.tr("The authentication was cancelled.")
                : (uninstallErr.text.trim().split("\n").pop() || Translation.tr("The app could not be removed."));
        }
    }

    SettingsHeader {
        appIconName: page.entry?.icon ?? ""
        icon: page.entry ? "" : "apps"
        title: page.entry?.name ?? page.appId
        summary: (page.info?.version ?? "").length > 0 ? Translation.tr("Version %1").arg(page.info.version) : ""
    }

    SettingsActionButtons {
        actions: [
            { icon: "open_in_new", label: Translation.tr("Open"), enabled: page.entry !== null, run: () => page.entry.execute() },
            { icon: "delete", label: Translation.tr("Uninstall"), enabled: page.canUninstall, danger: true, run: () => uninstallDialog.open() },
            { icon: "block", label: Translation.tr("Force stop"), enabled: page.running, run: () => stopDialog.open() }
        ]
    }

    SettingsBanner {
        visible: page.taskError.length > 0
        tone: "error"
        icon: "error"
        title: Translation.tr("Could not uninstall")
        text: page.taskError
        primaryLabel: Translation.tr("Dismiss")
        onPrimaryClicked: page.taskError = ""
    }

    ContentSection {
        SegmentedRow {
            visible: page.source === "flatpak"
            title: Translation.tr("Permissions")
            subtitle: page.permissionSummary()
            onClicked: permissionsDialog.open()
        }
        SegmentedRow {
            visible: (page.info?.size ?? 0) > 0
            interactive: false
            title: Translation.tr("Storage")
            subtitle: Translation.tr("%1 used").arg(AppsUtil.formatBytes(page.info?.size ?? 0))
        }
        SegmentedRow {
            visible: page.info !== null && ((page.info.types ?? []).length + (page.info.schemes ?? []).length) > 0
            title: Translation.tr("Open by default")
            subtitle: page.openByDefaultSummary()
            onClicked: defaultsDialog.open()
        }
        ConfigSwitch {
            id: autostartSwitch
            text: Translation.tr("Start at login")
            summary: Translation.tr("Open this app when you sign in")
            checked: page.autostartOn
            onCheckedChanged: if (checked !== page.autostartOn) page.setAutostart(checked)
            Binding {
                target: autostartSwitch
                property: "checked"
                value: page.autostartOn
            }
        }
    }

    ContentSection {
        title: Translation.tr("Package")
        visible: page.info !== null

        SegmentedRow {
            interactive: false
            title: Translation.tr("Source")
            subtitle: {
                const label = AppsUtil.sourceLabel(page.source);
                const repo = page.info?.repo ?? "";
                return repo.length > 0 && repo !== label ? `${label} · ${repo}` : label;
            }
        }
        SegmentedRow {
            visible: page.packageName.length > 0
            interactive: false
            title: Translation.tr("Package name")
            subtitle: page.packageName
        }
        SegmentedRow {
            visible: (page.info?.date ?? 0) > 0
            interactive: false
            title: page.source === "pacman" || page.source === "aur" || page.source === "flatpak"
                ? Translation.tr("Installed on") : Translation.tr("Added on")
            subtitle: AppsUtil.formatDate(page.info?.date ?? 0)
        }
        SegmentedRow {
            visible: (page.info?.url ?? "").length > 0
            title: Translation.tr("Website")
            subtitle: page.info?.url ?? ""
            onClicked: Qt.openUrlExternally(page.info.url)
        }
    }

    ContentSection {
        visible: (page.info?.version ?? "").length > 0
        SegmentedRow {
            interactive: false
            title: Translation.tr("version %1").arg(page.info?.version ?? "")
        }
    }

    SettingsDialog {
        id: uninstallDialog
        title: Translation.tr("Uninstall %1?").arg(page.entry?.name ?? page.appId)
        acceptText: Translation.tr("Uninstall")
        onAccepted: page.uninstall()
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnSurfaceVariant
            font.pixelSize: Appearance.typescale.bodyMedium.size
            text: page.source === "flatpak"
                ? Translation.tr("The Flatpak app %1 will be removed.").arg(page.packageName)
                : Translation.tr("The package %1 will be removed from the system. You will be asked for your password.").arg(page.packageName)
        }
    }

    SettingsDialog {
        id: stopDialog
        title: Translation.tr("Force stop?")
        acceptText: Translation.tr("Force stop")
        onAccepted: page.forceStop()
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnSurfaceVariant
            font.pixelSize: Appearance.typescale.bodyMedium.size
            text: Translation.tr("If you force stop an app, it may misbehave and unsaved work is lost.")
        }
    }

    SettingsDialog {
        id: permissionsDialog
        title: Translation.tr("Permissions")
        showAccept: false
        Repeater {
            model: page.info?.permissions ?? []
            delegate: StyledText {
                required property string modelData
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.bottomMargin: 10
                text: modelData
                font.pixelSize: Appearance.typescale.bodyLarge.size
                color: Appearance.colors.colOnSurface
            }
        }
    }

    SettingsDialog {
        id: defaultsDialog
        title: Translation.tr("Open by default")
        showAccept: false
        Repeater {
            model: (page.info?.schemes ?? []).map(s => ({ label: `${s.type}://`, isDefault: s.isDefault }))
                .concat((page.info?.types ?? []).map(t => ({ label: t.type, isDefault: t.isDefault })))
            delegate: RowLayout {
                required property var modelData
                Layout.fillWidth: true
                Layout.leftMargin: 24
                Layout.rightMargin: 24
                Layout.bottomMargin: 10
                spacing: 12
                StyledText {
                    Layout.fillWidth: true
                    text: modelData.label
                    elide: Text.ElideMiddle
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                    color: Appearance.colors.colOnSurface
                }
                StyledText {
                    text: modelData.isDefault ? Translation.tr("Default") : Translation.tr("Not default")
                    font.pixelSize: Appearance.typescale.bodySmall.size
                    color: modelData.isDefault ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant
                }
            }
        }
    }
}
