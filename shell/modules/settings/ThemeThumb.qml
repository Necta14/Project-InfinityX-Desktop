import QtQuick
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Preview picture of a theme (first preview), cropped to the box; a palette icon while it
 * loads or when the theme has none (the catalog may list a picture that cannot be reached).
 */
ClippingRectangle {
    id: root
    property var theme: ({})
    property real iconSize: 28

    color: Appearance.colors.colSurfaceContainerHigh

    Image {
        id: picture
        anchors.fill: parent
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(Math.max(1, root.width) * 2, Math.max(1, root.height) * 2)
        source: (root.theme.previews ?? []).length > 0 ? root.theme.previews[0] : ""
        opacity: status === Image.Ready ? 1 : 0
        Behavior on opacity {
            animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
        }
    }
    MaterialSymbol {
        anchors.centerIn: parent
        visible: picture.status !== Image.Ready
        text: picture.status === Image.Error ? "broken_image" : "palette"
        iconSize: root.iconSize
        color: Appearance.colors.colOnSurfaceVariant
    }
}
