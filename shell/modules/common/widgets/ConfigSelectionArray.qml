import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Single-choice setting in the Android style: the row shows the current value and
 * opens a dialog with the options as a radio list.
 * Inside a ContentSubsection it only shows the value (the subsection is the row and
 * opens the dialog); on its own it is a small dropdown row.
 */
Item {
    id: root
    property list<var> options: [
        {
            "displayName": "Option 1",
            "icon": "check",
            "value": 1
        },
        {
            "displayName": "Option 2",
            "icon": "close",
            "value": 2
        },
    ]
    property var currentValue: null
    property string title: "" // Dialog title; a parent ContentSubsection fills it in
    property bool embedded: false // The parent row handles clicks and padding
    readonly property bool isValueWidget: true
    readonly property bool isSettingsRow: true
    readonly property bool hovered: mouseArea.containsMouse
    readonly property bool down: mouseArea.pressed
    readonly property bool titled: !embedded && title.length > 0

    signal selected(var newValue)

    readonly property string currentName: {
        for (let i = 0; i < options.length; i++)
            if (options[i].value == currentValue) return options[i].displayName;
        return "";
    }
    function activate() {
        dialog.open();
    }

    Layout.fillWidth: true
    implicitWidth: row.implicitWidth + (embedded ? 0 : 40)
    implicitHeight: embedded ? valueText.implicitHeight : Math.max(titled ? Appearance.sizes.settingsRowTwoLine : Appearance.sizes.settingsRowMin, row.implicitHeight + 28)
    opacity: enabled ? 1 : 0.4

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: !root.embedded
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activate()
    }

    RowLayout {
        id: row
        anchors {
            left: parent.left
            right: parent.right
            verticalCenter: parent.verticalCenter
            leftMargin: root.embedded ? 0 : 20
            rightMargin: root.embedded ? 0 : 20
        }
        spacing: 8
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            StyledText { // Own title, when the widget is a row by itself
                Layout.fillWidth: true
                visible: root.titled
                text: root.title
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.typescale.bodyLarge.size
                color: Appearance.colors.colOnSurface
            }
            StyledText {
                id: valueText
                Layout.fillWidth: true
                text: root.currentName
                elide: Text.ElideRight
                font.pixelSize: (root.embedded || root.titled) ? Appearance.typescale.bodyMedium.size : Appearance.typescale.bodyLarge.size
                color: (root.embedded || root.titled) ? Appearance.colors.colOnSurfaceVariant : Appearance.colors.colOnSurface
            }
        }
        MaterialSymbol {
            visible: !root.embedded && !root.titled
            text: "unfold_more"
            iconSize: 20
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    SettingsDialog {
        id: dialog
        title: root.title
        showAccept: false

        Repeater {
            model: root.options
            delegate: RippleButton {
                id: option
                required property var modelData
                readonly property bool current: root.currentValue == modelData.value
                Layout.fillWidth: true
                implicitHeight: 56
                buttonRadius: 0
                onClicked: {
                    root.selected(modelData.value);
                    dialog.close();
                }
                contentItem: RowLayout {
                    anchors {
                        fill: parent
                        leftMargin: 24
                        rightMargin: 24
                    }
                    spacing: 16
                    MaterialSymbol {
                        text: option.current ? "radio_button_checked" : "radio_button_unchecked"
                        iconSize: 24
                        color: option.current ? Appearance.colors.colPrimary : Appearance.colors.colOnSurfaceVariant
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: option.modelData.displayName
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.typescale.bodyLarge.size
                        color: Appearance.colors.colOnSurface
                    }
                    MaterialSymbol {
                        visible: (option.modelData.icon ?? "").length > 0
                        text: option.modelData.icon ?? ""
                        iconSize: 20
                        color: Appearance.colors.colOnSurfaceVariant
                    }
                }
            }
        }
    }
}
