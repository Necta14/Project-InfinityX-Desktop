import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/** System: language, keyboard, date & time, updates, reset, and the shell's own file and restart. */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)

    property string timeZone: ""

    readonly property string languageSummary: {
        const code = Config.options.language.ui;
        const name = Qt.locale(code === "auto" ? Qt.locale().name : code).nativeLanguageName;
        return name.length > 0 ? name.charAt(0).toUpperCase() + name.slice(1) : Qt.locale().name;
    }
    readonly property string keyboardSummary: HyprlandXkb.layoutCodes.length > 0
        ? HyprlandXkb.layoutCodes.map(c => c.toUpperCase()).join(", ") : Translation.tr("Loading…")
    readonly property string updatesSummary: !Updates.available ? Translation.tr("Check for updates")
        : Updates.checking ? Translation.tr("Checking for updates…")
        : Updates.count > 0 ? Translation.tr("%1 updates available").arg(Updates.count)
        : Translation.tr("Up to date")

    Component.onCompleted: {
        Updates.load();
        zoneProc.running = true;
    }

    Process {
        id: zoneProc
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        stdout: StdioCollector {
            onStreamFinished: page.timeZone = text.trim()
        }
    }

    ContentSection {
        SegmentedRow {
            icon: "language"
            title: Translation.tr("Languages")
            subtitle: page.languageSummary
            onClicked: page.openPage("LanguagesConfig")
        }
        SegmentedRow {
            icon: "keyboard"
            title: Translation.tr("Keyboard")
            subtitle: page.keyboardSummary
            onClicked: page.openPage("KeyboardConfig")
        }
        SegmentedRow {
            icon: "schedule"
            title: Translation.tr("Date & time")
            subtitle: page.timeZone.length > 0 ? page.timeZone.replace(/_/g, " ") : Translation.tr("Loading…")
            onClicked: page.openPage("DateTimeConfig")
        }
        SegmentedRow {
            icon: "system_update"
            title: Translation.tr("Software updates")
            subtitle: page.updatesSummary
            onClicked: page.openPage("UpdatesConfig")
        }
        SegmentedRow {
            icon: "restart_alt"
            title: Translation.tr("Reset options")
            onClicked: page.openPage("ResetConfig")
        }
    }

    ContentSection {
        title: Translation.tr("Shell")

        SegmentedRow {
            icon: "description"
            title: Translation.tr("Open the shell config file")
            subtitle: Directories.shellConfigPath
            onClicked: Quickshell.execDetached(["xdg-open", Directories.shellConfigPath])
        }
        SegmentedRow {
            icon: "refresh"
            title: Translation.tr("Restart the shell")
            subtitle: Translation.tr("Bar, panels and lock screen start again; open windows stay")
            // This window is a separate Quickshell instance, so it keeps running
            onClicked: Quickshell.execDetached(["bash", "-c", "qs -c infinityx kill; sleep 0.5; exec qs -c infinityx -d"])
        }
    }
}
