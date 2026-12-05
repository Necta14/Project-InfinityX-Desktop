import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openPageWith(string name, var args)

    MonitorModel {
        id: monitorModel
    }

    readonly property var monitorList: monitorModel.monitors ?? []
    // With II_MONITORS_FAKE the brightness rows follow the fake monitors and write nothing
    readonly property var brightnessModel: monitorModel.fake ? monitorList.map(m => m.name) : Brightness.monitors
    property bool hasArrangeTool: false

    Process {
        command: ["which", "nwg-displays"]
        running: true
        onExited: code => page.hasArrangeTool = (code === 0)
    }

    ContentSection {
        title: Translation.tr("Brightness")

        Repeater {
            model: page.brightnessModel
            delegate: SettingsSliderRow {
                id: brightnessRow
                required property var modelData
                readonly property bool fakeRow: typeof modelData === "string"
                property real fakeValue: 0.6
                readonly property real level: fakeRow ? fakeValue : (modelData.brightness ?? 0)
                text: page.brightnessModel.length > 1
                    ? (fakeRow ? modelData : (modelData.screen?.name ?? Translation.tr("Display")))
                    : Translation.tr("Brightness level")
                icon: level > 0.5 ? "brightness_high" : "brightness_medium"
                valueText: `${Math.round(level * 100)}%`
                value: level
                onMoved: v => {
                    if (fakeRow) fakeValue = v;
                    else modelData.setBrightness(v);
                }
            }
        }
    }

    ContentSection {
        title: Translation.tr("Lock display")

        SegmentedRow {
            icon: "lock"
            title: Translation.tr("Lock screen")
            subtitle: Translation.tr("Clock style, background and security")
            onClicked: page.openPage("LockScreenConfig")
        }
    }

    ContentSection {
        title: Translation.tr("Appearance")

        SettingsTwoTargetRow {
            icon: Appearance.m3colors.darkmode ? "dark_mode" : "light_mode"
            text: Translation.tr("Dark theme")
            summary: Appearance.m3colors.darkmode ? Translation.tr("On") : Translation.tr("Off")
            checked: Appearance.m3colors.darkmode
            onClicked: page.openPage("DarkThemeConfig")
            onToggled: checked => Quickshell.execDetached(["bash", "-c", `${Directories.wallpaperSwitchScriptPath} --mode ${checked ? "dark" : "light"} --noswitch`])
        }
        SettingsTwoTargetRow {
            icon: "nightlight"
            text: Translation.tr("Night Light")
            summary: (Hyprsunset.temperatureActive ? Translation.tr("On") : Translation.tr("Off"))
                + (Config.options.light.night.automatic ? " · " + Translation.tr("%1 – %2").arg(Config.options.light.night.from).arg(Config.options.light.night.to) : "")
            checked: Hyprsunset.temperatureActive
            onClicked: page.openPage("NightLightConfig")
            onToggled: Hyprsunset.toggleTemperature()
        }
        ConfigSwitch {
            text: Translation.tr("Anti-flashbang")
            checked: Config.options.light.antiFlashbang.enable
            onCheckedChanged: Config.options.light.antiFlashbang.enable = checked
            StyledToolTip {
                text: Translation.tr("Dims the screen when a very bright window appears while the dark theme is on")
            }
        }
    }

    ContentSection {
        title: Translation.tr("Displays")

        Repeater {
            model: page.monitorList
            delegate: SegmentedRow {
                required property var modelData
                icon: modelData.name?.startsWith("eDP") ? "laptop" : "monitor"
                title: modelData.name
                subtitle: Translation.tr("%1 × %2 at %3 Hz · scale %4").arg(modelData.width).arg(modelData.height)
                    .arg(Math.round(modelData.refreshRate)).arg(Number(modelData.scale).toFixed(2))
                onClicked: page.openPageWith("MonitorConfig", { name: modelData.name })
            }
        }
        SegmentedRow {
            visible: page.hasArrangeTool
            icon: "display_settings"
            title: Translation.tr("Arrange displays")
            subtitle: Translation.tr("Position of the displays relative to each other")
            onClicked: Quickshell.execDetached(["nwg-displays"])
        }
    }
}
