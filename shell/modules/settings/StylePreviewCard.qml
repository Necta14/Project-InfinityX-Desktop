import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock

/**
 * Light preview of the lock screen or the desktop for the "Wallpaper & style" pages: the wallpaper
 * (decoded at a small size, shared through the image cache), the real clock component for that
 * side and the minimum of furniture. No blur, no video, no weather effects: the heavier
 * LockScreenPreview / DesktopClockPreview stay for the clock pages.
 * Laid out on a virtual 1920x1080 screen and scaled, so the clock has its real proportions.
 */
Item {
    id: root

    property string kind: "desktop" // "desktop" or "lock"
    property string wallpaperPath: ""
    // Style shown instead of the configured one (II_LOCKSTYLE_FORCE is honored by the lock preview only)
    property string styleOverride: ""
    property int decodeWidth: 640 // pixels the wallpaper is decoded at (a small card needs little)
    readonly property bool lock: kind === "lock"

    readonly property real virtualWidth: 1920
    readonly property real virtualHeight: 1080
    readonly property real previewScale: width / virtualWidth

    readonly property var clockConfig: Config.options.background.widgets.clock
    readonly property string clockStyle: styleOverride.length > 0 ? styleOverride : (lock ? clockConfig.styleLocked : clockConfig.style)
    readonly property bool customClock: LockClockStyles.isCustom(clockStyle)
    readonly property color colText: lock ? Appearance.m3colors.m3onSurface : ColorUtils.readableOn(Appearance.colors.colPrimary, region.dominantColor)

    implicitHeight: Math.round(width * 9 / 16)

    // Calmest region of the wallpaper: where the desktop clock sits and what text color it gets
    WallpaperRegion {
        id: region
        wallpaperPath: root.lock ? "" : root.wallpaperPath
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: Appearance.shape.large
        color: Appearance.colors.colSecondaryContainer

        Item {
            id: screen
            width: root.virtualWidth
            height: root.virtualHeight
            scale: root.previewScale
            transformOrigin: Item.TopLeft

            Image {
                anchors.fill: parent
                source: root.wallpaperPath.length > 0 ? `file://${root.wallpaperPath}` : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: root.decodeWidth
            }

            // Lock screen: a dimmed wallpaper (the real one is blurred), clock, "Locked", password pill
            Rectangle {
                anchors.fill: parent
                visible: root.lock
                color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.65)
            }
            Loader {
                active: root.lock
                anchors.fill: parent
                sourceComponent: Item {
                    Column {
                        readonly property bool atTop: (root.clockStyle === "android" || root.customClock) && (Config.options.lock.clock.position ?? "top") === "top"
                        x: (parent.width - width) / 2
                        y: atTop ? parent.height * 0.1 : (parent.height - height) / 2
                        spacing: 10
                        Loader {
                            anchors.horizontalCenter: parent.horizontalCenter
                            sourceComponent: root.customClock ? customClockComponent
                                : root.clockStyle === "android" ? androidClock
                                : root.clockStyle === "digital" ? digitalClock : cookieClock
                        }
                        Row {
                            anchors.horizontalCenter: parent.horizontalCenter
                            visible: Config.options.lock.showLockedText
                            spacing: 4
                            MaterialSymbol {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "lock"
                                iconSize: Appearance.font.pixelSize.huge
                                color: Appearance.m3colors.m3onSurface
                            }
                            StyledText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Translation.tr("Locked")
                                font.pixelSize: Appearance.font.pixelSize.large
                                color: Appearance.m3colors.m3onSurface
                            }
                        }
                    }
                    Rectangle {
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            bottom: parent.bottom
                            bottomMargin: 40
                        }
                        width: 440
                        height: 64
                        radius: height / 2
                        color: Appearance.colors.colSurfaceContainer
                    }
                }
            }
            Component { id: androidClock; AndroidClock {} }
            Component { id: digitalClock; DigitalClock { colText: Appearance.m3colors.m3onSurface } }
            Component { id: cookieClock; CookieClock {} }
            Component { id: customClockComponent; LockClockStyle { styleId: root.clockStyle } }

            // Desktop: the clock where the widget sits
            Loader {
                active: !root.lock
                anchors.fill: parent
                sourceComponent: Item {
                    ClockFace {
                        id: face
                        readonly property bool free: root.clockConfig.placementStrategy === "free"
                        x: Math.max(0, Math.min(screen.width - width, free ? root.clockConfig.x : region.centerX - width / 2))
                        y: Math.max(0, Math.min(screen.height - height, free ? root.clockConfig.y : region.centerY - height / 2))
                        styleId: root.clockStyle
                        colText: root.colText
                        backdrop: region.dominantColor
                        screenHeight: root.virtualHeight
                    }
                }
            }
        }
    }
}
