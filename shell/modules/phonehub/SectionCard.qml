import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Rounded group with an expressive title, like Android 16 settings sections
ColumnLayout {
    id: root
    property string title
    property string actionText: ""
    signal actionClicked
    default property alias content: body.data

    Layout.fillWidth: true
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 6
        visible: root.title !== ""
        StyledText {
            Layout.fillWidth: true
            text: root.title
            color: Appearance.colors.colPrimary
            font.pixelSize: Appearance.typescale.titleMedium.size
            font.weight: Appearance.typescale.titleMedium.weight
        }
        M3Button {
            visible: root.actionText !== ""
            variant: "text"
            size: 32
            label: root.actionText
            onClicked: root.actionClicked()
        }
    }
    ColumnLayout {
        id: body
        Layout.fillWidth: true
        spacing: 2
    }
}
