import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Android's TopIntroPreference: one paragraph under the page title saying what the page is for.
 */
StyledText {
    readonly property bool drawsOwnSegment: true
    Layout.fillWidth: true
    Layout.leftMargin: 4
    Layout.rightMargin: 4
    wrapMode: Text.Wrap
    font.pixelSize: Appearance.typescale.bodyLarge.size
    color: Appearance.colors.colOnSurfaceVariant
}
