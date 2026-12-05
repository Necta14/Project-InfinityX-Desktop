import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock

/**
 * "Themes" of the Infinity Suite: one list that leads to everything about the look, in the order
 * of the phone's Themes page (theme, Settings style, wallpaper styles, fonts, clocks).
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openLabel(string name, string label)

    component LinkRow: SegmentedRow {
        MaterialSymbol {
            text: "chevron_right"
            iconSize: 24
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    ContentSection {
        LinkRow {
            icon: "storefront"
            title: Translation.tr("Theme store")
            subtitle: Translation.tr("Community and local themes")
            onClicked: page.openPage("ThemeStoreConfig")
        }
        LinkRow {
            icon: "palette"
            title: Translation.tr("Colors and dark theme")
            subtitle: Translation.tr("Wallpaper colors, palette type, light or dark")
            onClicked: page.openPage("ColorsConfig")
        }
        LinkRow {
            icon: "settings"
            title: Translation.tr("Settings style")
            subtitle: Translation.tr("Customize Settings UI style")
            onClicked: page.openPage("SettingsStyleConfig")
        }
        LinkRow {
            icon: "wallpaper"
            title: Translation.tr("Wallpaper Styles")
            subtitle: Translation.tr("Configure wallpaper styles and settings")
            onClicked: page.openPage("BackgroundConfig")
        }
        LinkRow {
            icon: "match_case"
            title: Translation.tr("Font style")
            subtitle: Translation.tr("Set system font style")
            onClicked: page.openPage("FontsConfig")
        }
        LinkRow {
            icon: "lock_clock"
            title: Translation.tr("Lock screen clock style")
            subtitle: LockClockStyles.nameOf(Config.options.background.widgets.clock.styleLocked)
            onClicked: page.openPage("LockClockStyleConfig")
        }
        LinkRow {
            icon: "schedule"
            title: Translation.tr("Desktop clock style")
            subtitle: LockClockStyles.nameOf(Config.options.background.widgets.clock.style)
            onClicked: page.openPage("DesktopClockStyleConfig")
        }
        LinkRow {
            icon: "dock_to_bottom"
            title: Translation.tr("Quick settings panel")
            subtitle: Translation.tr("Tile shape, columns, header image")
            onClicked: page.openPage("QsPanelConfig")
        }
    }
}
