import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * The former all-in-one "Interface" page, now an index: its sections live on the pages of the
 * Infinity Suite they belong to.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)

    ContentSection {
        SegmentedRow {
            icon: "dock_to_bottom"
            title: Translation.tr("QS Panel")
            subtitle: Translation.tr("Sidebars, quick settings tiles, header image")
            onClicked: page.openPage("QsPanelConfig")
        }
        SegmentedRow {
            icon: "layers"
            title: Translation.tr("Navigation")
            subtitle: Translation.tr("Dock, overview")
            onClicked: page.openPage("NavigationConfig")
        }
        SegmentedRow {
            icon: "keyboard"
            title: Translation.tr("Buttons")
            subtitle: Translation.tr("On-screen display, keyboard shortcut sheet")
            onClicked: page.openPage("ButtonsConfig")
        }
        SegmentedRow {
            icon: "notifications"
            title: Translation.tr("Notifications")
            subtitle: Translation.tr("Pop-ups, Do Not Disturb")
            onClicked: page.openPage("NotificationsConfig")
        }
        SegmentedRow {
            icon: "handyman"
            title: Translation.tr("Overlays and tools")
            subtitle: Translation.tr("Overlay widgets, crosshair, region selector, wallpaper selector")
            onClicked: page.openPage("ToolsConfig")
        }
        SegmentedRow {
            icon: "match_case"
            title: Translation.tr("Font style")
            subtitle: Translation.tr("Fonts of the shell")
            onClicked: page.openPage("FontsConfig")
        }
    }
}
