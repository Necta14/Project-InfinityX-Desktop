import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * A row that shows a "HH:mm" time and opens a small dialog with hour and minute steppers
 * (Android's time picker preference, simplified for mouse use). The kit has no time row.
 */
SegmentedRow {
    id: root
    property string time: "00:00" // "HH:mm", 24 h
    signal picked(string time)

    subtitle: root.time
    onClicked: {
        dialog.hour = Number(root.time.split(":")[0]) || 0;
        dialog.minute = Number(root.time.split(":")[1]) || 0;
        dialog.open();
    }

    SettingsDialog {
        id: dialog
        property int hour: 0
        property int minute: 0
        title: root.title
        acceptText: Translation.tr("OK")
        onAccepted: root.picked(`${String(hour).padStart(2, "0")}:${String(minute).padStart(2, "0")}`)

        component Stepper: ColumnLayout {
            id: stepper
            property int value: 0
            property int modulo: 24
            property int step: 1
            signal changed(int value)
            spacing: 4
            M3IconButton {
                Layout.alignment: Qt.AlignHCenter
                variant: "standard"
                iconName: "keyboard_arrow_up"
                onClicked: stepper.changed((stepper.value + stepper.step) % stepper.modulo)
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                text: String(stepper.value).padStart(2, "0")
                font.pixelSize: 48
                font.family: Appearance.font.family.numbers
                color: Appearance.colors.colOnSurface
            }
            M3IconButton {
                Layout.alignment: Qt.AlignHCenter
                variant: "standard"
                iconName: "keyboard_arrow_down"
                onClicked: stepper.changed((stepper.value - stepper.step + stepper.modulo) % stepper.modulo)
            }
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.bottomMargin: 8
            spacing: 12
            Stepper {
                value: dialog.hour
                modulo: 24
                onChanged: v => dialog.hour = v
            }
            StyledText {
                text: ":"
                font.pixelSize: 48
                color: Appearance.colors.colOnSurface
            }
            Stepper {
                value: dialog.minute
                modulo: 60
                step: 5
                onChanged: v => dialog.minute = v
            }
        }
    }
}
