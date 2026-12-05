import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Reset options: only the shell's own settings. Nothing here touches other programs or files;
 * "Reset shell settings" moves config.json aside (dated copy next to it), never deletes it.
 */
ContentPage {
    id: page
    forceWidth: true

    readonly property string stamp: Qt.formatDateTime(new Date(), "yyyyMMdd-hhmmss")
    readonly property string backupPath: `${Directories.shellConfigPath}.bak-reset-${page.stamp}`
    property string result: ""

    function resetStyle() {
        const s = Config.options.appearance.settingsStyle;
        s.greetings = true;
        s.header = true;
        s.headerBlur = false;
        s.iconStyle = 0;
        s.iconCorner = 0;
        s.iconRandomColors = false;
        s.motion = true;
        s.displayName = "";
        s.avatarPath = "";
        page.result = Translation.tr("Settings style is back to its defaults.");
    }
    function resetSettings() {
        // Renaming keeps every old value recoverable; the running shell recreates defaults when the file is gone
        backupProc.command = ["mv", "--no-clobber", Directories.shellConfigPath, page.backupPath];
        backupProc.running = true;
    }
    function restartShell() {
        Quickshell.execDetached(["bash", "-c", "qs -c infinityx kill; sleep 0.5; exec qs -c infinityx -d"]);
    }

    Process {
        id: backupProc
        onExited: (code) => {
            page.result = code === 0
                ? Translation.tr("Your settings were saved to %1. Restart the shell to start with the defaults.").arg(page.backupPath)
                : Translation.tr("Could not move the config file.");
        }
    }

    SettingsDialog {
        id: styleDialog
        title: Translation.tr("Reset Settings style?")
        acceptText: Translation.tr("Reset")
        onAccepted: page.resetStyle()
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: Translation.tr("The look of this app (greeting, header banner, icon style, motion, name and picture) goes back to the defaults. Other settings stay as they are.")
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
    SettingsDialog {
        id: settingsDialog
        title: Translation.tr("Reset shell settings?")
        acceptText: Translation.tr("Reset")
        onAccepted: page.resetSettings()
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: Translation.tr("All shell settings return to the defaults. Your current settings are kept in %1 so you can bring them back.").arg(page.backupPath)
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    SettingsBanner {
        visible: page.result.length > 0
        tone: "primary"
        icon: "check_circle"
        title: Translation.tr("Done")
        text: page.result
    }

    ContentSection {
        SegmentedRow {
            icon: "palette"
            title: Translation.tr("Reset Settings style")
            subtitle: Translation.tr("Greeting, header, icon style and motion of this app")
            onClicked: styleDialog.open()
        }
        SegmentedRow {
            icon: "settings_backup_restore"
            title: Translation.tr("Reset shell settings")
            subtitle: Translation.tr("Back to defaults; the old file is kept as a backup")
            onClicked: settingsDialog.open()
        }
        SegmentedRow {
            icon: "refresh"
            title: Translation.tr("Restart the shell")
            subtitle: Translation.tr("Bar, panels and lock screen start again; open windows stay")
            onClicked: page.restartShell()
        }
    }

    SettingsFooter {
        text: Translation.tr("Only the shell's own settings are reset. Your files, apps and system settings are not touched.")
    }
}
