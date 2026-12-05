import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets

/**
 * Leading icon of a settings row: a 40px tonal circle with a 20px glyph (M3 Expressive lists).
 * Falls back to a plain 24px icon when appearance.settingsBadges is off.
 */
Loader {
    id: root
    required property string icon
    property real iconSize: badged ? 20 : 24
    property bool badged: Config.options?.appearance?.settingsBadges ?? true
    property color containerColor: Appearance.colors.colSecondaryContainer
    property color iconColor: badged ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurfaceVariant
    Layout.alignment: Qt.AlignVCenter

    active: root.icon && root.icon.length > 0
    visible: active

    sourceComponent: Rectangle {
        implicitWidth: root.badged ? 40 : 24
        implicitHeight: root.badged ? 40 : 24
        radius: Appearance.shape.full
        color: root.badged ? root.containerColor : "transparent"

        MaterialSymbol {
            anchors.centerIn: parent
            iconSize: root.iconSize
            fill: root.badged ? 1 : 0
            color: root.iconColor
            text: root.icon
        }
    }
}
