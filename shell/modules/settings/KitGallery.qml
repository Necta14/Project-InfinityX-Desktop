import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Living style guide of the settings UI kit (docs/settings-ui-kit.md): every component once,
 * in the arrangement Android Settings uses. Open with II_SETTINGS_PAGE=KitGallery.
 */
ContentPage {
    id: page
    forceWidth: true
    pageTitle: "UI kit"
    headerActions: [
        { icon: "search", tooltip: "Search", run: () => console.log("search") },
        { icon: "more_vert", tooltip: "More", run: () => console.log("more") }
    ]

    signal openPage(string name)
    signal openPageWith(string name, var args)

    property bool feature: true
    property real level: 0.6
    property int choice: 1
    property string filter: "all"

    SettingsTopIntro {
        text: "TopIntro: one paragraph under the title that says what the page is for."
    }

    SettingsMainSwitch {
        text: "Use the feature"
        checked: page.feature
        onToggled: checked => page.feature = checked
    }

    ContentSection {
        title: "Rows"
        SegmentedRow {
            icon: "wifi"
            title: "Link row"
            subtitle: "Opens another page; no chevron, as on the phone"
            onClicked: page.openPage("ThemesConfig")
        }
        SettingsTwoTargetRow {
            icon: "bluetooth"
            text: "Two-target row"
            summary: "Click the text to open, the switch to toggle"
            checked: page.feature
            onToggled: checked => page.feature = checked
        }
        ConfigSwitch {
            text: "Switch row"
            checked: page.feature
            onCheckedChanged: page.feature = checked
            StyledToolTip {
                text: "The summary is a StyledToolTip child"
            }
        }
        ContentSubsection {
            title: "List row (opens a dialog)"
            ConfigSelectionArray {
                currentValue: page.choice
                onSelected: newValue => page.choice = newValue
                options: [
                    { displayName: "First", value: 0 },
                    { displayName: "Second", value: 1 },
                    { displayName: "Third", value: 2 }
                ]
            }
        }
        SettingsSliderRow {
            text: "Slider row"
            icon: page.level > 0 ? "volume_up" : "volume_off"
            iconInteractive: true
            valueText: `${Math.round(page.level * 100)}%`
            value: page.level
            onMoved: value => page.level = value
            onIconClicked: page.level = page.level > 0 ? 0 : 0.6
        }
        ConfigSpinBox {
            text: "Number row"
            value: 12
            from: 0
            to: 40
        }
    }

    ContentSection {
        title: "Single choice"
        SettingsRadioRow {
            text: "Radio row"
            summary: "With a summary"
            checked: page.choice === 0
            onClicked: page.choice = 0
        }
        SettingsRadioRow {
            text: "Another option"
            checked: page.choice === 1
            onClicked: page.choice = 1
        }
    }

    SettingsHeader {
        appIconName: "org.kde.dolphin"
        title: "Entity header"
        summary: "Version 1.2.3"
    }
    SettingsActionButtons {
        actions: [
            { icon: "open_in_new", label: "Open", run: () => console.log("open") },
            { icon: "delete", label: "Uninstall", danger: true, run: () => console.log("uninstall") },
            { icon: "block", label: "Force stop", enabled: false, run: () => console.log("stop") }
        ]
    }

    SettingsUsageBar {
        usedText: "114 GB"
        usedLabel: "used"
        totalText: "238 GB total"
        fraction: 0.48
    }
    SettingsUsageBar {
        usedText: "7.6 GB"
        usedLabel: "used"
        totalText: "15.3 GB total"
        segments: [
            { fraction: 0.3, color: Appearance.colors.colPrimary },
            { fraction: 0.15, color: Appearance.colors.colTertiary },
            { fraction: 0.05, color: Appearance.colors.colSecondary }
        ]
    }

    SettingsBanner {
        icon: "system_update"
        title: "Banner"
        text: "Something the user should know or do, with up to two buttons."
        primaryLabel: "Update"
        secondaryLabel: "Later"
    }
    SettingsBanner {
        tone: "primary"
        icon: "check_circle"
        title: "Tonal banner"
        text: "tone: primary, tertiary or error."
    }

    SettingsSearchField {
        placeholder: "Search field"
    }
    SettingsFilterChips {
        options: [
            { label: "All", value: "all" },
            { label: "Native", value: "native", icon: "inventory_2" },
            { label: "Flatpak", value: "flatpak", icon: "deployed_code" }
        ]
        current: page.filter
        onSelected: value => page.filter = value
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        M3Button { variant: "filled"; label: "Filled" }
        M3Button { variant: "tonal"; label: "Tonal" }
        M3Button { variant: "outlined"; label: "Outlined" }
        M3Button { variant: "text"; label: "Text" }
        M3Button { variant: "filled"; danger: true; iconName: "delete"; label: "Danger" }
    }

    SettingsEmptyState {
        icon: "inbox"
        title: "Empty state"
        text: "What a list shows when it has nothing to show."
    }

    SettingsFooter {
        text: "Footer: an info glyph and an explanatory text at the end of a page."
    }
}
