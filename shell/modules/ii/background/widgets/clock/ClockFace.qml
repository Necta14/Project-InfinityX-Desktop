import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * The clock itself, whichever style: cookie, digital, android or one of the LockClockStyle
 * styles. Used by the desktop widget and the lock screen (ClockWidget) and by the settings
 * preview of the desktop clock, so a style is drawn in one place only.
 * Sizes: the custom styles are designed for the lock screen (scaled with the screen height); on
 * the desktop they are drawn smaller, at a fixed size like the digital and cookie clocks
 * (`desktopScale`), and, sitting straight on the wallpaper, in colors that contrast with it.
 */
Column {
    id: root

    property string styleId: "digital"
    property bool shown: true
    property bool onLockScreen: false
    property color colText: Appearance.m3colors.m3onSurface // Text on the wallpaper (desktop)
    property color backdrop: Appearance.colors.colLayer0 // What the clock sits on (desktop)
    property real screenHeight: 1080
    property var textHorizontalAlignment: Text.AlignHCenter

    // Smaller than on the lock screen: the desktop clock shares the wallpaper with other things
    readonly property real desktopScale: 0.5
    readonly property real screenScale: Math.max(0.6, Math.min(1.3, root.screenHeight / 1080))
    readonly property bool custom: LockClockStyles.isCustom(root.styleId)

    spacing: 10

    FadeLoader {
        anchors.horizontalCenter: parent.horizontalCenter
        shown: root.styleId === "cookie" && root.shown
        fade: false
        sourceComponent: Column {
            spacing: 10
            CookieClock {
                anchors.horizontalCenter: parent.horizontalCenter
            }
            FadeLoader {
                anchors.horizontalCenter: parent.horizontalCenter
                shown: Config.options.background.widgets.clock.quote.enable && Config.options.background.widgets.clock.quote.text !== ""
                sourceComponent: CookieQuote {}
            }
        }
    }

    FadeLoader {
        anchors.horizontalCenter: parent.horizontalCenter
        shown: root.styleId === "digital" && root.shown
        fade: false
        sourceComponent: DigitalClock {
            colText: root.colText
            textHorizontalAlignment: root.textHorizontalAlignment
        }
    }

    FadeLoader {
        anchors.horizontalCenter: parent.horizontalCenter
        shown: root.styleId === "android" && root.shown
        fade: false
        sourceComponent: AndroidClock {
            textHorizontalAlignment: root.textHorizontalAlignment
            adaptive: !root.onLockScreen
            backdrop: root.backdrop
            dateColor: root.onLockScreen ? Appearance.m3colors.m3onSurface : root.colText
        }
    }

    FadeLoader {
        anchors.horizontalCenter: parent.horizontalCenter
        shown: root.custom && root.shown
        fade: false
        sourceComponent: LockClockStyle {
            styleId: root.styleId
            adaptive: !root.onLockScreen
            backdrop: root.backdrop
            plainColor: root.onLockScreen ? Appearance.m3colors.m3onSurface : root.colText
            softColor: root.onLockScreen ? Appearance.m3colors.m3onSurfaceVariant : ColorUtils.transparentize(root.colText, 0.2)
            cfg: root.onLockScreen ? Config.options.lock.clock : Config.options.background.widgets.clock.custom
            sizeFactor: root.onLockScreen ? root.screenScale : root.desktopScale
        }
    }
}
