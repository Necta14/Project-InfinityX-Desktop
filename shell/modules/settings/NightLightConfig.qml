import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    id: page
    forceWidth: true

    readonly property bool scheduled: Config.options.light.night.automatic
    readonly property int kelvin: Config.options.light.night.colorTemperature

    SettingsTopIntro {
        text: Translation.tr("Night Light tints your screen amber. This makes it easier to look at your screen or read in dim light, and may help you fall asleep more easily.")
    }

    SettingsMainSwitch {
        text: Translation.tr("Use Night Light")
        checked: Hyprsunset.temperatureActive
        onToggled: checked => {
            if (checked !== Hyprsunset.temperatureActive) Hyprsunset.toggleTemperature();
        }
    }

    ContentSection {
        ContentSubsection {
            title: Translation.tr("Schedule")
            ConfigSelectionArray {
                currentValue: page.scheduled ? "custom" : "none"
                onSelected: v => Config.options.light.night.automatic = (v === "custom")
                options: [
                    { displayName: Translation.tr("None"), value: "none" },
                    { displayName: Translation.tr("Turns on at custom time"), value: "custom" }
                ]
            }
        }
        SettingsTimeRow {
            visible: page.scheduled
            title: Translation.tr("Start time")
            time: Config.options.light.night.from
            onPicked: t => Config.options.light.night.from = t
        }
        SettingsTimeRow {
            visible: page.scheduled
            title: Translation.tr("End time")
            time: Config.options.light.night.to
            onPicked: t => Config.options.light.night.to = t
        }
    }

    ContentSection {
        title: Translation.tr("Colour")

        SettingsSliderRow {
            text: Translation.tr("Intensity")
            summary: Translation.tr("Lower values are warmer (more amber), higher values are cooler")
            icon: "thermostat"
            valueText: `${page.kelvin} K`
            from: 2500
            to: 6500
            stepSize: 100
            value: page.kelvin
            onMoved: v => Config.options.light.night.colorTemperature = Math.round(v / 100) * 100
        }
    }

    SettingsFooter {
        text: page.scheduled
            ? Translation.tr("Night Light turns on by itself between %1 and %2 and goes back to normal colours outside that time. Turning it on or off by hand lasts until the next scheduled change.").arg(Config.options.light.night.from).arg(Config.options.light.night.to)
            : Translation.tr("With no schedule, Night Light stays as you set it above.")
    }
}
