import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.edgeLight

/**
 * Edge light: the light that runs around the screen edge when a notification arrives
 * (options as on the phone, plus what only makes sense on a desktop). The preview is a small
 * monitor with the wallpaper where the real effect loops, drawn on a virtual 960x540 screen so
 * the stroke and corner sizes are in the same proportion as on screen.
 * Test hook: II_EDGELIGHT_PROGRESS=0..1 freezes the preview at that progress (screenshots).
 */
ContentPage {
    id: page
    forceWidth: true

    readonly property var light: Config.options.edgeLight
    readonly property string progressEnv: Quickshell.env("II_EDGELIGHT_PROGRESS") ?? ""
    readonly property bool wallpaperIsVideo: /\.(mp4|webm|mkv|avi|mov)$/i.test(Config.options.background.wallpaperPath)
    readonly property string wallpaperPath: wallpaperIsVideo ? Config.options.background.thumbnailPath : Config.options.background.wallpaperPath
    readonly property bool validCustomColor: /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(light.customColor)

    // Colour of the wallpaper, only worked out while its mode is chosen
    Loader {
        id: wallpaperColorLoader
        active: page.light.colorMode === "wallpaper"
        sourceComponent: WallpaperColor {}
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: monitor.height + 40
        radius: Appearance.shape.extraLarge
        color: Appearance.colors.colSettingsCard

        // Monitor: bezel, wallpaper, effect
        Rectangle {
            id: monitor
            anchors.centerIn: parent
            width: Math.min(parent.width - 48, 440)
            height: Math.round((width - 12) * 9 / 16) + 12
            radius: 10
            color: Appearance.colors.colOnSurfaceVariant
            border.width: 0

            Item {
                id: screen
                anchors.centerIn: parent
                width: monitor.width - 12
                height: monitor.height - 12
                clip: true

                Rectangle { anchors.fill: parent; color: Appearance.m3colors.m3background }
                Image {
                    anchors.fill: parent
                    source: page.wallpaperPath
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 640
                }

                Item {
                    width: 960
                    height: 540
                    scale: screen.width / 960
                    transformOrigin: Item.TopLeft
                    EdgeLightEffect {
                        id: preview
                        anchors.fill: parent
                        style: page.light.style
                        effect: page.light.effect
                        colorMode: page.light.colorMode
                        customColor: page.validCustomColor ? page.light.customColor : "#ffffff"
                        wallpaperColor: wallpaperColorLoader.item?.color ?? Appearance.colors.colPrimary
                        strokeWidth: page.light.strokeWidth
                        cornerRadius: page.light.cornerRadius
                        pulseCount: page.light.pulseCount
                        loop: true
                        frozenProgress: page.progressEnv.length > 0 ? Number(page.progressEnv) : -1
                        Component.onCompleted: if (!frozen) play()
                    }
                }
            }
        }
    }

    ContentSection {
        icon: "light_mode"
        title: Translation.tr("Edge light")

        ConfigSwitch {
            buttonIcon: "power_settings_new"
            text: Translation.tr("Enable")
            checked: page.light.enable
            onCheckedChanged: Config.options.edgeLight.enable = checked
            StyledToolTip {
                text: Translation.tr("Run a light around the screen edge when a notification arrives")
            }
        }
    }

    ContentSection {
        icon: "tune"
        title: Translation.tr("Look")
        enabled: page.light.enable

        ConfigSpinBox {
            icon: "pulse_alert"
            text: Translation.tr("Pulse count")
            value: page.light.pulseCount
            from: 1
            to: 5
            stepSize: 1
            onValueChanged: Config.options.edgeLight.pulseCount = value
        }
        ConfigSpinBox {
            icon: "line_weight"
            text: Translation.tr("Stroke width (px)")
            value: page.light.strokeWidth
            from: 2
            to: 32
            stepSize: 2
            onValueChanged: Config.options.edgeLight.strokeWidth = value
        }
        ConfigSpinBox {
            icon: "rounded_corner"
            enabled: page.light.style === "rounded"
            text: Translation.tr("Corner radius (px)")
            value: page.light.cornerRadius
            from: 0
            to: 64
            stepSize: 2
            onValueChanged: Config.options.edgeLight.cornerRadius = value
        }
        ContentSubsection {
            title: Translation.tr("Render style")
            ConfigSelectionArray {
                currentValue: page.light.style
                onSelected: newValue => Config.options.edgeLight.style = newValue
                options: [
                    { displayName: Translation.tr("Default (left/right)"), icon: "view_sidebar", value: "default" },
                    { displayName: Translation.tr("Frame (all sides)"), icon: "crop_free", value: "rounded" }
                ]
            }
        }
        ContentSubsection {
            title: Translation.tr("Animation effect")
            ConfigSelectionArray {
                currentValue: page.light.effect
                onSelected: newValue => Config.options.edgeLight.effect = newValue
                options: [
                    { displayName: Translation.tr("Standard"), icon: "horizontal_rule", value: "none" },
                    { displayName: Translation.tr("Breathing"), icon: "air", value: "breathing" },
                    { displayName: Translation.tr("Wave"), icon: "waves", value: "wave" },
                    { displayName: Translation.tr("Sparkle"), icon: "auto_awesome", value: "sparkle" },
                    { displayName: Translation.tr("Chase"), icon: "directions_run", value: "chase" },
                    { displayName: Translation.tr("Comet"), icon: "comet", value: "comet" }
                ]
            }
        }
    }

    ContentSection {
        icon: "palette"
        title: Translation.tr("Color")
        enabled: page.light.enable

        ContentSubsection {
            title: Translation.tr("Color mode")
            ConfigSelectionArray {
                currentValue: page.light.colorMode
                onSelected: newValue => Config.options.edgeLight.colorMode = newValue
                options: [
                    { displayName: Translation.tr("Accent color (Default)"), icon: "colorize", value: "accent" },
                    { displayName: Translation.tr("Notification color"), icon: "notifications", value: "notification" },
                    { displayName: Translation.tr("Wallpaper color"), icon: "wallpaper", value: "wallpaper" },
                    { displayName: Translation.tr("Rainbow color"), icon: "looks", value: "rainbow" },
                    { displayName: Translation.tr("Custom color"), icon: "format_color_fill", value: "custom" }
                ]
            }
        }
        ContentSubsection {
            visible: page.light.colorMode === "custom"
            title: Translation.tr("Custom color")
            tooltip: page.validCustomColor ? "" : Translation.tr("Use a hex color such as #ff4081")
            ConfigTextField {
                text: page.light.customColor
                placeholderText: "#ffffff"
                onTextChanged: if (/^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(text)) Config.options.edgeLight.customColor = text
            }
        }
    }

    ContentSection {
        icon: "notifications_active"
        title: Translation.tr("When to play")
        enabled: page.light.enable

        ConfigSwitch {
            buttonIcon: "notifications_paused"
            text: Translation.tr("Stay dark in Do Not Disturb")
            checked: page.light.skipWhenSilent
            onCheckedChanged: Config.options.edgeLight.skipWhenSilent = checked
        }
        ConfigSwitch {
            buttonIcon: "lock"
            text: Translation.tr("Only while the screen is locked")
            checked: page.light.onlyWhenLocked
            onCheckedChanged: Config.options.edgeLight.onlyWhenLocked = checked
        }
        ConfigSwitch {
            buttonIcon: "fullscreen"
            text: Translation.tr("Also over fullscreen windows")
            checked: page.light.overFullscreen
            onCheckedChanged: Config.options.edgeLight.overFullscreen = checked
        }
    }
}
