import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.UPower
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Battery: the phone's page. Level hero, links to Battery Saver and Charging,
 * a few session options and the read-only battery information.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)

    BatteryInfo { id: info }

    function formatDuration(seconds) {
        if (!seconds || seconds <= 0) return "";
        const h = Math.floor(seconds / 3600);
        const m = Math.round((seconds % 3600) / 60);
        return h > 0 ? Translation.tr("%1 h %2 min").arg(h).arg(m) : Translation.tr("%1 min").arg(m);
    }

    readonly property string statusLine: {
        const dev = UPower.displayDevice;
        if (Battery.isCharging) {
            const t = formatDuration(dev.timeToFull);
            return t ? Translation.tr("Charging · %1 until full").arg(t) : Translation.tr("Charging");
        }
        if (Battery.isPluggedIn) return Translation.tr("Plugged in · not charging");
        if (Battery.percentage >= 0.995) return Translation.tr("Fully charged");
        const t = formatDuration(dev.timeToEmpty);
        return t ? Translation.tr("About %1 left").arg(t) : Translation.tr("On battery");
    }
    readonly property color levelColor: Battery.isLow && !Battery.isCharging ? Appearance.colors.colError : Appearance.colors.colPrimary

    readonly property string profileName: {
        switch (PowerProfiles.profile) {
        case PowerProfile.PowerSaver: return Translation.tr("Power saver");
        case PowerProfile.Performance: return Translation.tr("Performance");
        default: return Translation.tr("Balanced");
        }
    }
    readonly property string chargingSummary: {
        if (info.hasLimit) return Translation.tr("Charge limit %1%").arg(info.endThreshold);
        if (info.healthPercent >= 0) return Translation.tr("Battery health %1%").arg(Math.round(info.healthPercent));
        return "";
    }

    // Hero: big percentage, thick level bar and the time estimate
    ColumnLayout {
        visible: Battery.available
        Layout.fillWidth: true
        spacing: 14

        StyledText {
            Layout.leftMargin: 8
            text: `${Math.round(Battery.percentage * 100)}%`
            font.family: Appearance.font.family.numbers
            font.pixelSize: Appearance.typescale.displayMedium.size
            font.variableAxes: ({ "wght": 620, "wdth": 100 })
            color: Appearance.colors.colOnSurface
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 64
            radius: Appearance.shape.extraLarge
            color: Appearance.colors.colSecondaryContainer

            Rectangle {
                width: Math.max(parent.radius * 2, parent.width * Math.max(0, Math.min(1, Battery.percentage)))
                height: parent.height
                radius: parent.radius
                color: page.levelColor
                Behavior on width {
                    animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                }
            }
        }

        StyledText {
            Layout.leftMargin: 8
            text: page.statusLine
            font.pixelSize: Appearance.typescale.titleMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    SettingsEmptyState {
        visible: !Battery.available
        icon: "battery_unknown"
        title: Translation.tr("No battery")
        text: Translation.tr("This computer runs on AC power.")
    }

    ContentSection {
        SegmentedRow {
            icon: "energy_savings_leaf"
            title: Translation.tr("Battery Saver")
            subtitle: page.profileName
            onClicked: page.openPage("BatterySaverConfig")
        }
        SegmentedRow {
            visible: Battery.available && page.chargingSummary.length > 0
            icon: "battery_charging_full"
            title: Translation.tr("Charging")
            subtitle: page.chargingSummary
            onClicked: page.openPage("ChargingConfig")
        }
    }

    ContentSection {
        title: Translation.tr("Sleep and idle")

        ConfigSwitch {
            text: Translation.tr("Keep awake")
            checked: Idle.inhibit
            onCheckedChanged: if (checked !== Idle.inhibit) Idle.toggleInhibit(checked)
            StyledToolTip {
                text: Translation.tr("Do not dim the screen, lock or sleep while this is on")
            }
        }
        SegmentedRow {
            icon: "lock"
            title: Translation.tr("Lock screen")
            subtitle: Translation.tr("Lock the session now")
            onClicked: SettingsActions.launch("qs -c infinityx ipc call lock activate")
        }
        SegmentedRow {
            icon: "dark_mode"
            title: Translation.tr("Sleep")
            subtitle: Translation.tr("Suspend the computer now")
            onClicked: SettingsActions.launch("systemctl suspend")
        }
    }

    ContentSection {
        visible: Battery.available
        title: Translation.tr("Battery information")

        SegmentedRow {
            visible: info.healthPercent >= 0
            interactive: false
            title: Translation.tr("Health")
            subtitle: Translation.tr("%1% · holds %2 Wh of %3 Wh when new").arg(Math.round(info.healthPercent)).arg(info.fullWh.toFixed(1)).arg(info.designWh.toFixed(1))
        }
        SegmentedRow {
            visible: info.cycles >= 0
            interactive: false
            title: Translation.tr("Cycle count")
            subtitle: String(info.cycles)
        }
        SegmentedRow {
            visible: info.technology.length > 0
            interactive: false
            title: Translation.tr("Technology")
            subtitle: info.technology
        }
        SegmentedRow {
            visible: info.temperature >= 0
            interactive: false
            title: Translation.tr("Temperature")
            subtitle: `${info.temperature.toFixed(1)} °C`
        }
    }

    SettingsFooter {
        visible: Battery.available
        text: Translation.tr("Remaining battery life is approximate and can change based on usage.")
    }
}
