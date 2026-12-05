import qs.modules.common
import qs.modules.common.widgets
import qs.services
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property bool borderless: Config.options.bar.borderless
    property bool showDate: Config.options.bar.verbose
    implicitWidth: rowLayout.implicitWidth
    implicitHeight: Appearance.sizes.barHeight

    // M3 Expressive status clock: heavier time in the numbers font, date as a quieter label
    RowLayout {
        id: rowLayout
        anchors.centerIn: parent
        spacing: 8

        StyledText {
            font.family: Appearance.font.family.numbers
            font.pixelSize: Appearance.typescale.titleMedium.size + 1
            font.variableAxes: ({ "wght": 650 })
            color: Appearance.colors.colOnSurface
            text: DateTime.time
        }

        Rectangle {
            visible: root.showDate
            implicitWidth: 4
            implicitHeight: 4
            radius: 2
            color: Appearance.colors.colPrimary
        }

        StyledText {
            visible: root.showDate
            font.pixelSize: Appearance.typescale.labelLarge.size
            font.weight: Font.Medium
            color: Appearance.colors.colOnSurfaceVariant
            text: DateTime.longDate
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: !Config.options.bar.tooltips.clickToShow

        ClockWidgetPopup {
            hoverTarget: mouseArea
        }
    }
}
