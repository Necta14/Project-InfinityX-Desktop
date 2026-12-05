import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's FooterPreference: an info glyph and an explanatory text at the end of a page.
 */
RowLayout {
    id: root
    readonly property bool drawsOwnSegment: true
    property string text: ""
    property string icon: "info"

    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    spacing: 12

    MaterialSymbol {
        Layout.alignment: Qt.AlignTop
        text: root.icon
        iconSize: 20
        color: Appearance.colors.colOnSurfaceVariant
    }
    StyledText {
        Layout.fillWidth: true
        text: root.text
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.typescale.bodyMedium.size
        color: Appearance.colors.colOnSurfaceVariant
    }
}
