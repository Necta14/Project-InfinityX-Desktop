import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's PrimarySwitchPreference: a row that opens a page when clicked, with a divider and a
 * switch at the end that turns the feature on or off without opening it (Wi-Fi, Bluetooth, Night Light).
 * The row background comes from the parent ContentSection.
 */
Item {
    id: root
    readonly property bool isSettingsRow: true
    property string icon: ""
    property string text: ""
    property string summary: ""
    property bool checked: false
    readonly property bool hovered: mouse.containsMouse
    readonly property bool down: mouse.pressed
    signal clicked()
    signal toggled(bool checked)

    Layout.fillWidth: true
    implicitHeight: Math.max(summary.length > 0 ? Appearance.sizes.settingsRowTwoLine : 64, texts.implicitHeight + 24)
    opacity: enabled ? 1 : 0.4

    MouseArea {
        id: mouse
        anchors {
            fill: parent
            rightMargin: 92
        }
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
    RowLayout {
        anchors {
            fill: parent
            leftMargin: 20
            rightMargin: 20
        }
        spacing: 16

        MaterialSymbol {
            visible: root.icon.length > 0
            text: root.icon
            iconSize: 24
            color: Appearance.colors.colOnSurfaceVariant
        }
        ColumnLayout {
            id: texts
            Layout.fillWidth: true
            spacing: 0
            StyledText {
                Layout.fillWidth: true
                text: root.text
                elide: Text.ElideRight
                font.pixelSize: Appearance.typescale.bodyLarge.size
                color: Appearance.colors.colOnSurface
            }
            StyledText {
                Layout.fillWidth: true
                visible: root.summary.length > 0
                text: root.summary
                elide: Text.ElideRight
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        Rectangle {
            implicitWidth: 1
            implicitHeight: 32
            color: Appearance.colors.colOutlineVariant
        }
        StyledSwitch {
            Layout.fillWidth: false
            showIcons: true
            checked: root.checked
            onClicked: root.toggled(!root.checked)
        }
    }
}
