import QtQuick
import Quickshell
import qs.modules.common

/**
 * Dominant colour of the current wallpaper (its video thumbnail for video wallpapers),
 * for the "Wallpaper color" mode. Only create it while that mode is in use.
 */
QtObject {
    id: root
    readonly property string path: {
        const p = Config.options.background.wallpaperPath;
        return /\.(mp4|webm|mkv|avi|mov)$/i.test(p) ? Config.options.background.thumbnailPath : p;
    }
    readonly property color color: quantizer.colors[0] ?? Appearance.colors.colPrimary

    property ColorQuantizer quantizer: ColorQuantizer {
        source: root.path.length > 0 ? Qt.resolvedUrl(root.path) : ""
        depth: 0
        rescaleSize: 10
    }
}
