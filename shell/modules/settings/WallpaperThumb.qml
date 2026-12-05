import QtQuick
import Quickshell.Widgets
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * One wallpaper in a grid: the cached 256px thumbnail (made on demand through the queue, the full
 * picture is never decoded here), a rounded card, and the phone's check badge when it is the
 * current wallpaper. `path` is the picture; `previewPath` replaces the cached thumbnail
 * (animated packs bring their own preview).
 */
Item {
    id: root
    property string path: ""
    property string previewPath: "" // a ready small picture to show instead of a cached thumbnail
    property bool selected: false
    property var queue: null
    signal clicked()

    readonly property alias hovered: mouse.containsMouse

    Component.onCompleted: {
        if (previewPath.length === 0 && path.length > 0 && queue)
            queue.request(path, FileUtils.trimFileProtocol(thumbPath));
    }

    readonly property string thumbPath: {
        if (path.length === 0) return "";
        const resolved = FileUtils.trimFileProtocol(`${Qt.resolvedUrl(path)}`);
        const encoded = resolved.split("/").map(part => encodeURIComponent(part)).join("/");
        return `${Directories.genericCache}/thumbnails/large/${Qt.md5(`file://${encoded}`)}.png`;
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: 20
        color: Appearance.colors.colSecondaryContainer
        scale: mouse.pressed ? 0.97 : 1
        Behavior on scale {
            NumberAnimation { duration: 120 }
        }

        Image {
            id: image
            anchors.fill: parent
            asynchronous: true
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(256, 256)
            // A cached thumbnail is only opened once the queue has confirmed it exists (no "cannot open" noise)
            source: root.previewPath.length > 0 ? `file://${root.previewPath}` : ""
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity {
                NumberAnimation { duration: 150 }
            }
        }
        Connections {
            target: root.queue
            function onMade(thumb) {
                if (root.previewPath.length > 0 || thumb !== FileUtils.trimFileProtocol(root.thumbPath)) return;
                image.source = root.thumbPath;
            }
        }
        Rectangle {
            anchors.fill: parent
            color: Appearance.colors.colOnSurface
            opacity: mouse.pressed ? 0.12 : mouse.containsMouse ? 0.08 : 0
            Behavior on opacity {
                NumberAnimation { duration: 120 }
            }
        }
    }

    Rectangle {
        visible: root.selected
        anchors {
            right: parent.right
            bottom: parent.bottom
            margins: 8
        }
        width: 24
        height: 24
        radius: 12
        color: Appearance.colors.colPrimary
        MaterialSymbol {
            anchors.centerIn: parent
            text: "check"
            iconSize: 16
            color: Appearance.colors.colOnPrimary
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
