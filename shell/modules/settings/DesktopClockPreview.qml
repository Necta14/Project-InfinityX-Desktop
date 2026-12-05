import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock

/**
 * Live, scaled preview of the desktop: the wallpaper with the clock where the widget sits (the
 * configured spot when it is draggable, the calmest region otherwise), in the text color the
 * wallpaper gives it. Laid out on a virtual 1920x1080 screen and scaled down, so sizes match
 * the real desktop. The clock is the same ClockFace the widget draws.
 */
Item {
    id: root
    readonly property bool drawsOwnSegment: true
    Layout.fillWidth: true
    implicitHeight: Math.round(width * 9 / 16)

    property string styleId: Config.options.background.widgets.clock.style
    property WallpaperRegion region: WallpaperRegion {
        wallpaperPath: root.wallpaperPath
    }

    readonly property real virtualWidth: 1920
    readonly property real virtualHeight: 1080
    readonly property real previewScale: width / virtualWidth

    readonly property bool wallpaperIsVideo: /\.(mp4|webm|mkv|avi|mov)$/i.test(Config.options.background.wallpaperPath)
    readonly property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
    readonly property color colText: ColorUtils.readableOn(Appearance.colors.colPrimary, region.dominantColor)
    readonly property var clockConfig: Config.options.background.widgets.clock

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: Appearance.shape.extraLarge
        color: Appearance.m3colors.m3background
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: frame.width
                height: frame.height
                radius: frame.radius
            }
        }

        Item {
            id: screen
            width: root.virtualWidth
            height: root.virtualHeight
            scale: root.previewScale
            transformOrigin: Item.TopLeft

            Image {
                anchors.fill: parent
                source: root.wallpaperPath
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: 1920
            }

            ClockFace {
                id: face
                readonly property bool free: root.clockConfig.placementStrategy === "free"
                x: Math.max(0, Math.min(screen.width - width, free ? root.clockConfig.x : root.region.centerX - width / 2))
                y: Math.max(0, Math.min(screen.height - height, free ? root.clockConfig.y : root.region.centerY - height / 2))
                styleId: root.styleId
                colText: root.colText
                backdrop: root.region.dominantColor
                screenHeight: root.virtualHeight
            }
        }

        // Badge: what the preview shows
        Rectangle {
            anchors {
                top: parent.top
                right: parent.right
                margins: 12
            }
            radius: Appearance.shape.full
            color: ColorUtils.transparentize(Appearance.m3colors.m3surfaceContainerHighest, 0.15)
            implicitWidth: badgeText.implicitWidth + 20
            implicitHeight: badgeText.implicitHeight + 8
            StyledText {
                id: badgeText
                anchors.centerIn: parent
                font.pixelSize: Appearance.typescale.labelMedium.size
                color: Appearance.colors.colOnSurface
                text: Translation.tr("Desktop preview")
            }
        }
    }
}
