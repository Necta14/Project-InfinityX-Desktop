import qs.modules.common.widgets
import qs.modules.common
import QtQuick
import QtQuick.Layouts
import qs.services

/**
 * Continuous setting in the Android style: title and value on top, the slider below.
 */
ColumnLayout {
    id: root
    property string text: ""
    property string buttonIcon: ""
    property alias value: slider.value
    property alias stopIndicatorValues: slider.stopIndicatorValues
    property bool usePercentTooltip: true
    property real from: slider.from
    property real to: slider.to
    property real textWidth: 120 // Kept for compatibility
    readonly property bool isSettingsRow: true

    Layout.fillWidth: true
    spacing: 0
    opacity: enabled ? 1 : 0.4

    StyledText {
        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        Layout.topMargin: 14
        text: root.text
        font.pixelSize: Appearance.typescale.bodyLarge.size
        color: Appearance.colors.colOnSurface
        wrapMode: Text.Wrap
    }
    StyledText {
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        text: slider.tooltipContent
        font.pixelSize: Appearance.typescale.bodyMedium.size
        color: Appearance.colors.colOnSurfaceVariant
    }
    StyledSlider {
        id: slider
        Layout.fillWidth: true
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        Layout.topMargin: 4
        Layout.bottomMargin: 10
        configuration: StyledSlider.Configuration.XS
        usePercentTooltip: root.usePercentTooltip
        value: root.value
        from: root.from
        to: root.to
    }
}
