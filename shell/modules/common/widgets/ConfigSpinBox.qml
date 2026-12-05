import qs.services
import qs.modules.common.widgets
import qs.modules.common
import QtQuick
import QtQuick.Layouts

/**
 * Whole-number setting in the Android style (slider preference): title, the value
 * (editable), then a slider between a minus and a plus button.
 */
ColumnLayout {
    id: root
    property string text: ""
    property string icon
    property int value: 0
    property int stepSize: 1
    property int from: 0
    property int to: 100
    readonly property bool isSettingsRow: true

    function setValue(v) {
        const clamped = Math.max(root.from, Math.min(root.to, Math.round(v)));
        if (clamped !== root.value) root.value = clamped;
    }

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
    RowLayout {
        Layout.leftMargin: 20
        Layout.rightMargin: 20
        spacing: 4
        StyledText {
            text: Translation.tr("Value:")
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
        StyledTextInput {
            id: valueInput
            Layout.preferredWidth: Math.max(28, contentWidth + 8)
            text: root.value
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
            validator: IntValidator { bottom: Math.min(root.from, 0); top: root.to }
            selectByMouse: true
            onEditingFinished: {
                root.setValue(Number(text));
                text = Qt.binding(() => root.value);
                focus = false;
            }
        }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 10
        Layout.rightMargin: 10
        Layout.bottomMargin: 8
        spacing: 6
        M3IconButton {
            iconName: "remove"
            size: 40
            variant: "standard"
            enabled: root.value > root.from
            onClicked: root.setValue(root.value - root.stepSize)
        }
        StyledSlider {
            id: slider
            Layout.fillWidth: true
            configuration: StyledSlider.Configuration.XS
            usePercentTooltip: false
            stopIndicatorValues: []
            from: root.from
            to: root.to
            stepSize: root.stepSize
            onMoved: root.setValue(value)
            Binding {
                target: slider
                property: "value"
                value: root.value
                when: !slider.pressed
                restoreMode: Binding.RestoreNone
            }
        }
        M3IconButton {
            iconName: "add"
            size: 40
            variant: "standard"
            enabled: root.value < root.to
            onClicked: root.setValue(root.value + root.stepSize)
        }
    }
}
