import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * "Miscellaneous" of the Infinity Suite: the pages that do not belong to a visual area.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openLabel(string name, string label)

    component LinkRow: SegmentedRow {}

    ContentSection {
        LinkRow {
            icon: "settings_suggest"
            title: Translation.tr("Services")
            subtitle: Translation.tr("AI, weather, search, music recognition, save paths")
            onClicked: page.openPage("ServicesConfig")
        }
        LinkRow {
            icon: "browse"
            title: Translation.tr("General")
            subtitle: Translation.tr("Audio, battery warnings, language, time, sounds")
            onClicked: page.openPage("GeneralConfig")
        }
        LinkRow {
            icon: "construction"
            title: Translation.tr("Advanced")
            subtitle: Translation.tr("Color generation")
            onClicked: page.openPage("AdvancedConfig")
        }
        LinkRow {
            icon: "border_outer"
            title: Translation.tr("Edge light")
            subtitle: Translation.tr("Light around the screen edge for new notifications")
            onClicked: page.openPage("EdgeLightConfig")
        }
        LinkRow {
            icon: "handyman"
            title: Translation.tr("Overlays and tools")
            subtitle: Translation.tr("Overlay widgets, crosshair, region selector, wallpaper selector")
            onClicked: page.openPage("ToolsConfig")
        }
    }
}
