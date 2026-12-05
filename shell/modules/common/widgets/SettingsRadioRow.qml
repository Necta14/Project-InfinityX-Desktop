import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's SelectorWithWidgetPreference: a single-choice row with the radio button first.
 * The row background comes from the parent ContentSection.
 */
RippleButton {
    id: root
    readonly property bool isSettingsRow: true
    property string summary: ""

    Layout.fillWidth: true
    implicitHeight: Math.max(summary.length > 0 ? Appearance.sizes.settingsRowTwoLine : 64, contentItem.implicitHeight + 24)
    leftPadding: 20
    rightPadding: 20
    colBackground: "transparent"
    colBackgroundHover: "transparent"
    rippleEnabled: false

    contentItem: RowLayout {
        spacing: 16
        opacity: root.enabled ? 1 : 0.4
        MaterialSymbol {
            text: root.checked ? "radio_button_checked" : "radio_button_unchecked"
            iconSize: 24
            color: root.checked ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.text
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.typescale.bodyLarge.size
                color: Appearance.colors.colOnSurface
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.summary.length > 0
                text: root.summary
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
    }
}
