import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock
import qs.modules.ii.background.widgets.weather

/**
 * Live, scaled preview of the lock screen: wallpaper (blurred or with the depth effect),
 * the real lock clock component and the bottom toolbars. Laid out on a virtual
 * 1920x1080 screen and scaled down, so sizes match the real lock screen.
 */
Item {
    id: root
    readonly property bool drawsOwnSegment: true
    Layout.fillWidth: true
    implicitHeight: Math.round(width * 9 / 16)

    readonly property real virtualWidth: 1920
    readonly property real virtualHeight: 1080
    readonly property real previewScale: width / virtualWidth

    readonly property bool wallpaperIsVideo: /\.(mp4|webm|mkv|avi|mov)$/i.test(Config.options.background.wallpaperPath)
    readonly property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
    // Style shown instead of the configured one (the clock style picker previews each style this way).
    // II_LOCKSTYLE_FORCE=<style id> forces one for headless screenshots; never written to the config.
    property string styleOverride: Quickshell.env("II_LOCKSTYLE_FORCE") ?? ""
    readonly property string clockStyle: styleOverride.length > 0 ? styleOverride : Config.options.background.widgets.clock.styleLocked
    readonly property bool customClock: LockClockStyles.isCustom(clockStyle)

    // Depth mask state (same rules as the real lock screen)
    property string markerText: ""
    readonly property string stateDir: FileUtils.trimFileProtocol(Directories.state)
    readonly property var markerLines: markerText.split("\n")
    readonly property bool maskReady: (markerLines[0] ?? "").trim() === wallpaperPath
        && ((markerLines[2] ?? "").trim() || "u2netp") === Config.options.lock.depth.model
    readonly property var coverage: (markerLines[1] ?? "").trim().split(" ").map(Number)
    readonly property real clockCoverage: ((Config.options.lock.clock.position ?? "top") === "top" ? coverage[0] : coverage[1]) || 0
    readonly property bool depthActive: Config.options.lock.depth.enable && !wallpaperIsVideo && maskReady && clockCoverage < 0.45
    readonly property bool blurred: Config.options.lock.blur.enable && !depthActive
    property int maskVersion: 0

    FileView {
        path: `${root.stateDir}/user/generated/wallpaper/depth-mask.src`
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            root.markerText = text();
            root.maskVersion++;
        }
        onLoadFailed: root.markerText = ""
    }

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

        // Virtual 1920x1080 screen
        Item {
            id: screen
            width: root.virtualWidth
            height: root.virtualHeight
            scale: root.previewScale
            transformOrigin: Item.TopLeft

            Image {
                id: wallpaper
                anchors.fill: parent
                visible: !root.blurred
                source: root.wallpaperPath
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: 1920
            }

            // Blurred style (like the real one: blur + zoom + dim)
            Item {
                anchors.fill: parent
                visible: root.blurred
                MultiEffect {
                    anchors.fill: parent
                    source: wallpaper
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: 1
                    blurMax: Math.min(64, Config.options.lock.blur.radius / 2)
                    scale: Config.options.lock.blur.extraZoom
                }
                Rectangle {
                    anchors.fill: parent
                    color: ColorUtils.transparentize(Appearance.colors.colLayer0, 0.7)
                }
            }

            // Weather effect, over the wallpaper and under the clock like on the real lock screen.
            // II_LOCKFX_FORCE=<auto|rain|snow|fog|clear|storm> shows it even when off (screenshots only)
            Loader {
                anchors.fill: parent
                readonly property string forced: Quickshell.env("II_LOCKFX_FORCE") ?? ""
                active: Config.options.lock.weatherFx.enable || forced.length > 0
                sourceComponent: WeatherEffect {
                    running: root.visible && root.width > 0
                    effect: parent.forced.length > 0 ? parent.forced : Config.options.lock.weatherFx.effect
                    intensity: Config.options.lock.weatherFx.intensity
                }
            }

            // Clock, placed like ClockWidget does on the lock screen
            Column {
                id: clockColumn
                readonly property bool atTop: (root.clockStyle === "android" || root.customClock) && (Config.options.lock.clock.position ?? "top") === "top"
                x: (screen.width - width) / 2
                y: atTop ? screen.height * 0.1 : (screen.height - height) / 2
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
                LockWidgetsRow {
                    anchors.horizontalCenter: parent.horizontalCenter
                    demo: true // Sample values where the real data is missing
                    forceList: Quickshell.env("II_LOCKWIDGETS_FORCE") ?? "" // headless screenshots only
                }
            }
            Component { id: androidClock; AndroidClock {} }
            Component { id: digitalClock; DigitalClock { colText: Appearance.m3colors.m3onSurface } }
            Component { id: cookieClock; CookieClock {} }
            Component { id: customClockComponent; LockClockStyle { styleId: root.clockStyle } }

            // Depth effect: the subject drawn above the clock
            Loader {
                anchors.fill: parent
                active: root.depthActive
                sourceComponent: Item {
                    Image {
                        id: subject
                        anchors.fill: parent
                        visible: false
                        source: root.wallpaperPath
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 1920
                        cache: false
                    }
                    Image {
                        id: mask
                        anchors.fill: parent
                        visible: false
                        source: `file://${root.stateDir}/user/generated/wallpaper/depth-mask.png?v=${root.maskVersion}`
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                    }
                    OpacityMask {
                        anchors.fill: parent
                        source: subject
                        maskSource: mask
                    }
                }
            }

            // Bottom toolbars (user, password, power)
            Row {
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    bottom: parent.bottom
                    bottomMargin: 20
                }
                spacing: 10

                Toolbar {
                    RowLayout {
                        spacing: 6
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                        MaterialSymbol {
                            text: "account_circle"
                            fill: 1
                            iconSize: Appearance.font.pixelSize.huge
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                        StyledText {
                            text: SystemInfo.username
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                    }
                }
                Toolbar {
                    Item {
                        implicitWidth: 220
                        implicitHeight: 40
                        StyledText {
                            anchors {
                                left: parent.left
                                leftMargin: 14
                                verticalCenter: parent.verticalCenter
                            }
                            text: Translation.tr("Enter password")
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                    }
                    Rectangle {
                        implicitWidth: 40
                        implicitHeight: 40
                        radius: 20
                        color: Appearance.colors.colPrimary
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "arrow_right_alt"
                            iconSize: 24
                            color: Appearance.colors.colOnPrimary
                        }
                    }
                }
                Toolbar {
                    RowLayout {
                        spacing: 10
                        Layout.leftMargin: 10
                        Layout.rightMargin: 10
                        MaterialSymbol {
                            text: "dark_mode"
                            iconSize: 22
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                        MaterialSymbol {
                            text: "power_settings_new"
                            iconSize: 22
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                    }
                }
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
                text: root.depthActive ? Translation.tr("Depth effect on")
                    : (Config.options.lock.depth.enable && !root.maskReady) ? Translation.tr("Depth: mask not ready")
                    : (Config.options.lock.depth.enable && root.maskReady) ? Translation.tr("Depth paused (subject covers the clock)")
                    : root.blurred ? Translation.tr("Blurred wallpaper") : Translation.tr("Live preview")
            }
        }
    }
}
