import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.widgets

/**
 * Centred page header, as Android's EntityHeader (app info) and IntroPreference:
 * a large app icon or a symbol in a tonal circle, a title and an optional description.
 */
ColumnLayout {
    id: root
    readonly property bool drawsOwnSegment: true
    property string icon: "" // Material symbol, drawn in a tonal circle
    property string appIconName: "" // or an icon theme name
    property string title: ""
    property string summary: ""
    property real iconSize: 72

    Layout.fillWidth: true
    Layout.topMargin: 4
    Layout.bottomMargin: 4
    spacing: 4

    IconImage {
        visible: root.appIconName.length > 0
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: 8
        implicitSize: root.iconSize
        source: visible ? Quickshell.iconPath(root.appIconName, "application-x-executable") : ""
    }
    Rectangle {
        visible: root.appIconName.length === 0 && root.icon.length > 0
        Layout.alignment: Qt.AlignHCenter
        Layout.bottomMargin: 8
        implicitWidth: root.iconSize
        implicitHeight: root.iconSize
        radius: Appearance.shape.full
        color: Appearance.colors.colSecondaryContainer
        MaterialSymbol {
            anchors.centerIn: parent
            text: root.icon
            iconSize: Math.round(root.iconSize * 0.5)
            color: Appearance.colors.colOnSecondaryContainer
        }
    }
    StyledText {
        Layout.fillWidth: true
        visible: root.title.length > 0
        horizontalAlignment: Text.AlignHCenter
        text: root.title
        wrapMode: Text.Wrap
        font.family: Appearance.font.family.title
        font.pixelSize: Appearance.typescale.titleLarge.size
        color: Appearance.colors.colOnSurface
    }
    StyledText {
        Layout.fillWidth: true
        visible: root.summary.length > 0
        horizontalAlignment: Text.AlignHCenter
        text: root.summary
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.typescale.bodyMedium.size
        color: Appearance.colors.colOnSurfaceVariant
    }
}
