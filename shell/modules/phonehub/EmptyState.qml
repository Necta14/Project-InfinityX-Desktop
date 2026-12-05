import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// Friendly empty / info state with an expressive shape behind the icon
ColumnLayout {
    id: root
    property string icon
    property string title
    property string text
    property var shape: MaterialShape.Shape.Cookie9Sided
    default property alias actions: actionRow.data

    Layout.fillWidth: true
    Layout.topMargin: 24
    spacing: 12

    Item {
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 112
        implicitHeight: 112
        MaterialShape {
            anchors.centerIn: parent
            implicitSize: 112
            shape: root.shape
            color: Appearance.colors.colSecondaryContainer
        }
        MaterialSymbol {
            anchors.centerIn: parent
            text: root.icon
            iconSize: 44
            color: Appearance.colors.colOnSecondaryContainer
        }
    }
    StyledText {
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        text: root.title
        color: Appearance.colors.colOnSurface
        font.family: Appearance.font.family.title
        font.pixelSize: Appearance.typescale.titleLarge.size
    }
    StyledText {
        Layout.fillWidth: true
        Layout.maximumWidth: 460
        Layout.alignment: Qt.AlignHCenter
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: root.text
        color: Appearance.colors.colOnSurfaceVariant
        font.pixelSize: Appearance.typescale.bodyMedium.size
    }
    RowLayout {
        id: actionRow
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 4
        spacing: 8
    }
}
