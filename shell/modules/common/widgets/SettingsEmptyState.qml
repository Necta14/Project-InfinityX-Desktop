import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's ZeroStatePreference: what a list shows when it has nothing to show.
 */
ColumnLayout {
    id: root
    readonly property bool drawsOwnSegment: true
    property string icon: "inbox"
    property string title: ""
    property string text: ""

    Layout.fillWidth: true
    Layout.topMargin: 24
    Layout.bottomMargin: 24
    spacing: 8

    MaterialSymbol {
        Layout.alignment: Qt.AlignHCenter
        text: root.icon
        iconSize: 48
        color: Appearance.colors.colOnSurfaceVariant
    }
    StyledText {
        Layout.fillWidth: true
        visible: root.title.length > 0
        horizontalAlignment: Text.AlignHCenter
        text: root.title
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.typescale.titleMedium.size
        color: Appearance.colors.colOnSurface
    }
    StyledText {
        Layout.fillWidth: true
        visible: root.text.length > 0
        horizontalAlignment: Text.AlignHCenter
        text: root.text
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.typescale.bodyMedium.size
        color: Appearance.colors.colOnSurfaceVariant
    }
}
