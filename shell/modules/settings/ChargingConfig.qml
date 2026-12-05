import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Charging: the charge limit of laptops that expose it in sysfs (applied through pkexec after a
 * confirmation) and the battery health. What the hardware does not expose is hidden.
 */
ContentPage {
    id: page
    forceWidth: true

    BatteryInfo { id: info }

    // Values chosen with the sliders; follow the hardware until the user moves one
    property int wantedEnd: -1
    property int wantedStart: -1
    readonly property int shownEnd: wantedEnd >= 0 ? wantedEnd : info.endThreshold
    readonly property int shownStart: wantedStart >= 0 ? wantedStart : info.startThreshold
    readonly property bool dirty: info.hasLimit && (shownEnd !== info.endThreshold || (info.hasStartLimit && shownStart !== info.startThreshold))
    property string message: ""
    property bool messageIsError: false

    function applyLimit() {
        // Lowering the limit: the start threshold must go first, raising it: the end threshold first
        const end = [String(page.shownEnd), `${info.sysDir}/charge_control_end_threshold`];
        const start = info.hasStartLimit ? [String(page.shownStart), `${info.sysDir}/charge_control_start_threshold`] : [];
        const endFirst = page.shownEnd >= info.endThreshold;
        const pairs = endFirst ? [...end, ...start] : [...start, ...end];
        apply.command = ["pkexec", "sh", "-c", 'while [ "$#" -ge 2 ]; do printf %s "$1" > "$2" || exit 1; shift 2; done', "sh", ...pairs];
        apply.running = true;
    }

    Process {
        id: apply
        onExited: (code, status) => {
            page.messageIsError = code !== 0;
            page.message = code === 0 ? Translation.tr("Charge limit applied.")
                : (code === 126 || code === 127 ? Translation.tr("Nothing was changed: permission was not granted.") : Translation.tr("The battery refused this limit."));
            page.wantedEnd = -1;
            page.wantedStart = -1;
            info.refresh();
        }
    }

    SettingsEmptyState {
        visible: info.loaded && !info.hasLimit && info.healthPercent < 0
        icon: "battery_unknown"
        title: Translation.tr("Nothing to set")
        text: Translation.tr("This computer does not expose charging settings.")
    }

    SettingsBanner {
        visible: page.message.length > 0
        tone: page.messageIsError ? "error" : "primary"
        icon: page.messageIsError ? "error" : "check_circle"
        title: page.message
    }

    ContentSection {
        visible: info.hasLimit
        title: Translation.tr("Charge limit")

        SettingsSliderRow {
            text: Translation.tr("Stop charging at")
            summary: Translation.tr("Keeping the battery below 100% makes it age more slowly.")
            valueText: `${page.shownEnd}%`
            from: 20
            to: 100
            stepSize: 1
            value: page.shownEnd
            onMoved: value => {
                page.wantedEnd = Math.round(value);
                if (info.hasStartLimit && page.shownStart >= page.wantedEnd) page.wantedStart = page.wantedEnd - 1;
            }
        }
        SettingsSliderRow {
            visible: info.hasStartLimit
            text: Translation.tr("Start charging below")
            valueText: `${page.shownStart}%`
            from: 0
            to: 99
            stepSize: 1
            value: page.shownStart
            onMoved: value => page.wantedStart = Math.min(Math.round(value), page.shownEnd - 1)
        }
    }

    RowLayout {
        visible: info.hasLimit
        Layout.fillWidth: true
        Item { Layout.fillWidth: true }
        M3Button {
            variant: "tonal"
            label: Translation.tr("Apply")
            enabled: page.dirty && !apply.running
            onClicked: confirm.open()
        }
    }

    ContentSection {
        visible: info.healthPercent >= 0 || info.cycles >= 0
        title: Translation.tr("Battery health")

        SegmentedRow {
            visible: info.healthPercent >= 0
            interactive: false
            title: Translation.tr("Maximum capacity")
            subtitle: Translation.tr("%1% · %2 Wh of %3 Wh when new").arg(Math.round(info.healthPercent)).arg(info.fullWh.toFixed(1)).arg(info.designWh.toFixed(1))
        }
        SegmentedRow {
            visible: info.cycles >= 0
            interactive: false
            title: Translation.tr("Cycle count")
            subtitle: String(info.cycles)
        }
    }

    SettingsFooter {
        visible: info.hasLimit
        text: Translation.tr("The limit is stored by the battery controller. Some laptops forget it after a restart or a firmware update, and then it has to be set again. This page does not make it permanent.")
    }

    SettingsDialog {
        id: confirm
        title: Translation.tr("Change the charge limit?")
        acceptText: Translation.tr("Apply")
        onAccepted: page.applyLimit()
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: info.hasStartLimit
                ? Translation.tr("The battery will stop charging at %1% and start again below %2%. Administrator permission is needed.").arg(page.shownEnd).arg(page.shownStart)
                : Translation.tr("The battery will stop charging at %1%. Administrator permission is needed.").arg(page.shownEnd)
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
}
