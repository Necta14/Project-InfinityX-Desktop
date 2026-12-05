import QtQuick
import QtQuick.Layouts
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Battery Saver: the system power profile (power-profiles-daemon through UPower, the same
 * mechanism as the quick toggle) and what the shell does when the battery runs low.
 */
ContentPage {
    id: page
    forceWidth: true

    SettingsTopIntro {
        text: Translation.tr("The power profile trades speed for battery life. It applies to the whole system.")
    }

    ContentSection {
        title: Translation.tr("Power Profile")

        SettingsRadioRow {
            text: Translation.tr("Performance")
            summary: Translation.tr("Fastest, uses more power and can run the fans louder")
            visible: PowerProfiles.hasPerformanceProfile
            checked: PowerProfiles.profile === PowerProfile.Performance
            onClicked: PowerProfiles.profile = PowerProfile.Performance
        }
        SettingsRadioRow {
            text: Translation.tr("Balanced")
            summary: Translation.tr("Good speed without wasting power")
            checked: PowerProfiles.profile === PowerProfile.Balanced
            onClicked: PowerProfiles.profile = PowerProfile.Balanced
        }
        SettingsRadioRow {
            text: Translation.tr("Power saver")
            summary: Translation.tr("Slows the processor down to make the battery last longer")
            checked: PowerProfiles.profile === PowerProfile.PowerSaver
            onClicked: PowerProfiles.profile = PowerProfile.PowerSaver
        }
    }

    ContentSection {
        visible: Battery.available
        title: Translation.tr("When the battery is low")

        ConfigSpinBox {
            text: Translation.tr("Low battery warning (%)")
            from: 5
            to: 50
            value: Config.options.battery.low
            onValueChanged: Config.options.battery.low = value
        }
        ConfigSpinBox {
            text: Translation.tr("Critical battery warning (%)")
            from: 1
            to: 30
            value: Config.options.battery.critical
            onValueChanged: Config.options.battery.critical = value
        }
        ConfigSwitch {
            text: Translation.tr("Sleep automatically")
            checked: Config.options.battery.automaticSuspend
            onCheckedChanged: Config.options.battery.automaticSuspend = checked
            StyledToolTip {
                text: Translation.tr("Suspend the computer when the battery is almost empty and not charging")
            }
        }
        ConfigSpinBox {
            visible: Config.options.battery.automaticSuspend
            text: Translation.tr("Sleep at (%)")
            from: 1
            to: 20
            value: Config.options.battery.suspend
            onValueChanged: Config.options.battery.suspend = value
        }
        ConfigSpinBox {
            text: Translation.tr("Battery full notification (%)")
            from: 0
            to: 101
            stepSize: 5
            value: Config.options.battery.full
            onValueChanged: Config.options.battery.full = value
        }
    }

    SettingsFooter {
        visible: Battery.available
        text: Translation.tr("Set the battery full notification to 101 to turn it off.")
    }
}
