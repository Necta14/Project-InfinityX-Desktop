import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's slider preference (volume, brightness): the title above, then an optional icon,
 * the slider and an optional value. The icon can be a button (mute, auto).
 * The row background comes from the parent ContentSection.
 */
Item {
    id: root
    readonly property bool isSettingsRow: true
    property string text: ""
    property string summary: ""
    property string icon: "" // Material symbol left of the slider
    property bool iconInteractive: false
    property string valueText: "" // shown right of the slider
    property real value: 0
    property real from: 0
    property real to: 1
    property real stepSize: 0
    property list<real> stopIndicatorValues: []
    readonly property alias pressed: slider.pressed
    signal moved(real value)
    signal iconClicked()

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + 28
    opacity: enabled ? 1 : 0.4

    ColumnLayout {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: 20
            rightMargin: 20
        }
        spacing: 6

        StyledText {
            Layout.fillWidth: true
            visible: root.text.length > 0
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
        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            RippleButton {
                visible: root.icon.length > 0
                enabled: root.iconInteractive
                implicitWidth: 36
                implicitHeight: 36
                buttonRadius: Appearance.shape.full
                colBackground: "transparent"
                onClicked: root.iconClicked()
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    text: root.icon
                    iconSize: 24
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }
            StyledSlider {
                id: slider
                Layout.fillWidth: true
                configuration: StyledSlider.Configuration.XS
                from: root.from
                to: root.to
                stepSize: root.stepSize
                stopIndicatorValues: root.stopIndicatorValues
                onMoved: root.moved(value)
                Binding {
                    target: slider
                    property: "value"
                    value: root.value
                    when: !slider.pressed
                }
            }
            StyledText {
                visible: root.valueText.length > 0
                Layout.minimumWidth: 44
                horizontalAlignment: Text.AlignRight
                text: root.valueText
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
    }
}
