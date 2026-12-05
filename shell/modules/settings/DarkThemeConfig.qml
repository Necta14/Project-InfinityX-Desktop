import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    forceWidth: true

    SettingsTopIntro {
        text: Translation.tr("Dark theme uses a dark background in the shell and in the apps that follow its colours. It can make the screen easier to look at in low light and saves some battery on OLED screens.")
    }

    SettingsMainSwitch {
        text: Translation.tr("Use Dark theme")
        checked: Appearance.m3colors.darkmode
        // Same call as the quick settings: only the colour mode changes, not the wallpaper
        onToggled: checked => Quickshell.execDetached(["bash", "-c", `${Directories.wallpaperSwitchScriptPath} --mode ${checked ? "dark" : "light"} --noswitch`])
    }

    SettingsFooter {
        text: Translation.tr("The colours are regenerated from the wallpaper when the theme changes, so the switch can take a moment.")
    }
}
