import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock

ContentPage {
    id: page
    forceWidth: true

    // Pages can ask the settings window to open another page (by file name)
    signal openPage(string name)
    readonly property string clockStyleId: Config.options.background.widgets.clock.styleLocked
    readonly property bool accentClock: clockStyleId === "android" || LockClockStyles.isCustom(clockStyleId)

    ContentSection {
        title: Translation.tr("Preview")
        LockScreenPreview {}
    }

    ContentSection {
        title: Translation.tr("Clock")

        SegmentedRow {
            icon: "schedule"
            title: Translation.tr("Clock style")
            subtitle: LockClockStyles.nameOf(page.clockStyleId)
            onClicked: page.openPage("LockClockStyleConfig")
            MaterialSymbol {
                text: "chevron_right"
                iconSize: 24
                color: Appearance.colors.colOnSurfaceVariant
            }
        }

        // Android clock options
        ContentSubsection {
            visible: Config.options.background.widgets.clock.styleLocked === "android"
            title: Translation.tr("Android clock: layout")
            ConfigSelectionArray {
                currentValue: Config.options.lock.clock.layout
                onSelected: newValue => Config.options.lock.clock.layout = newValue
                options: [
                    { displayName: Translation.tr("Stacked"), icon: "view_agenda", value: "stacked" },
                    { displayName: Translation.tr("Inline"), icon: "view_column", value: "inline" }
                ]
            }
        }

        ContentSubsection {
            visible: page.accentClock
            title: Translation.tr("Clock position")
            ConfigSelectionArray {
                currentValue: Config.options.lock.clock.position
                onSelected: newValue => Config.options.lock.clock.position = newValue
                options: [
                    { displayName: Translation.tr("Top"), icon: "vertical_align_top", value: "top" },
                    { displayName: Translation.tr("Center"), icon: "vertical_align_center", value: "center" }
                ]
            }
        }

        ContentSubsection {
            visible: page.accentClock
            title: Translation.tr("Clock color")
            ConfigSelectionArray {
                currentValue: Config.options.lock.clock.color
                onSelected: newValue => Config.options.lock.clock.color = newValue
                options: [
                    { displayName: Translation.tr("Primary"), icon: "palette", value: "primary" },
                    { displayName: Translation.tr("Secondary"), icon: "palette", value: "secondary" },
                    { displayName: Translation.tr("Tertiary"), icon: "palette", value: "tertiary" },
                    { displayName: Translation.tr("Neutral"), icon: "contrast", value: "neutral" }
                ]
            }
        }

        ConfigSwitch {
            visible: page.accentClock
            buttonIcon: "format_color_fill"
            text: Translation.tr("Two-tone clock (minutes in the tertiary accent)")
            checked: Config.options.lock.clock.twoTone
            onCheckedChanged: Config.options.lock.clock.twoTone = checked
        }

        ConfigSwitch {
            visible: Config.options.background.widgets.clock.styleLocked === "android"
            buttonIcon: "calendar_today"
            text: Translation.tr("Show date above the clock")
            checked: Config.options.lock.clock.showDate
            onCheckedChanged: Config.options.lock.clock.showDate = checked
        }

        ConfigSlider {
            visible: page.accentClock
            buttonIcon: "format_size"
            text: Translation.tr("Clock size")
            usePercentTooltip: false
            from: 0.5
            to: 2
            value: Config.options.lock.clock.size
            onValueChanged: Config.options.lock.clock.size = value
        }

        ConfigSlider {
            visible: Config.options.background.widgets.clock.styleLocked === "android"
            buttonIcon: "format_bold"
            text: Translation.tr("Clock weight")
            usePercentTooltip: false
            from: 300
            to: 900
            value: Config.options.lock.clock.weight
            onValueChanged: Config.options.lock.clock.weight = Math.round(value)
        }

    }

    ContentSection {
        title: Translation.tr("Widgets")

        ConfigSwitch {
            buttonIcon: "partly_cloudy_day"
            text: Translation.tr("Weather")
            checked: Config.options.lock.widgets.weather
            onCheckedChanged: Config.options.lock.widgets.weather = checked
            StyledToolTip {
                text: Translation.tr("Weather icon and temperature under the clock")
            }
        }
        ConfigSwitch {
            buttonIcon: "battery_android_full"
            text: Translation.tr("Battery")
            checked: Config.options.lock.widgets.battery
            onCheckedChanged: Config.options.lock.widgets.battery = checked
            StyledToolTip {
                text: Translation.tr("Battery level under the clock (laptops only)")
            }
        }
        ConfigSwitch {
            buttonIcon: "music_note"
            text: Translation.tr("Now playing")
            checked: Config.options.lock.widgets.media
            onCheckedChanged: Config.options.lock.widgets.media = checked
            StyledToolTip {
                text: Translation.tr("Title and artist of the active media player, when there is one")
            }
        }
        ConfigSwitch {
            buttonIcon: "event"
            text: Translation.tr("Next task or date")
            checked: Config.options.lock.widgets.agenda
            onCheckedChanged: Config.options.lock.widgets.agenda = checked
            StyledToolTip {
                text: Translation.tr("The first open task of your to-do list, or the long date when there is none")
            }
        }
    }

    ContentSection {
        title: Translation.tr("Weather effects")

        ConfigSwitch {
            buttonIcon: "thunderstorm"
            text: Translation.tr("Weather effects over the wallpaper")
            checked: Config.options.lock.weatherFx.enable
            onCheckedChanged: Config.options.lock.weatherFx.enable = checked
            StyledToolTip {
                text: Translation.tr("A light animated layer (rain, snow, fog, clear sky glow, storm) behind the clock.\nIt follows the current weather and pauses on a low battery.")
            }
        }

        ContentSubsection {
            visible: Config.options.lock.weatherFx.enable
            title: Translation.tr("Effect")
            ConfigSelectionArray {
                currentValue: Config.options.lock.weatherFx.effect
                onSelected: newValue => Config.options.lock.weatherFx.effect = newValue
                options: [
                    { displayName: Translation.tr("Automatic (follow the weather)"), icon: "auto_awesome", value: "auto" },
                    { displayName: Translation.tr("Rain"), icon: "rainy", value: "rain" },
                    { displayName: Translation.tr("Snow"), icon: "weather_snowy", value: "snow" },
                    { displayName: Translation.tr("Fog and clouds"), icon: "foggy", value: "fog" },
                    { displayName: Translation.tr("Clear sky"), icon: "wb_sunny", value: "clear" },
                    { displayName: Translation.tr("Storm"), icon: "thunderstorm", value: "storm" }
                ]
            }
        }

        ConfigSlider {
            visible: Config.options.lock.weatherFx.enable
            buttonIcon: "tune"
            text: Translation.tr("Intensity")
            from: 0
            to: 1
            value: Config.options.lock.weatherFx.intensity
            onValueChanged: Config.options.lock.weatherFx.intensity = Math.round(value * 100) / 100
        }
    }

    ContentSection {
        title: Translation.tr("Depth effect")

        ConfigSwitch {
            buttonIcon: "layers"
            text: Translation.tr("Depth effect (subject in front of the clock)")
            checked: Config.options.lock.depth.enable
            onCheckedChanged: Config.options.lock.depth.enable = checked
            StyledToolTip {
                text: Translation.tr("Like iOS 26: the wallpaper's subject is cut out and drawn over the clock.\nThe mask is generated automatically with rembg (in the shell's Python environment) when the wallpaper changes.\nLock screen blur is turned off while this is active.")
            }
        }

        ContentSubsection {
            visible: Config.options.lock.depth.enable
            title: Translation.tr("Depth mask model")

            // Status of the mask generated by the shell for the current wallpaper
            FileView {
                id: depthMarker
                property string content: ""
                path: `${FileUtils.trimFileProtocol(Directories.state)}/user/generated/wallpaper/depth-mask.src`
                watchChanges: true
                onFileChanged: reload()
                onLoaded: content = text()
                onLoadFailed: content = ""
            }
            StyledText {
                Layout.fillWidth: true
                Layout.bottomMargin: 4
                wrapMode: Text.Wrap
                color: Appearance.colors.colOnSurfaceVariant
                font.pixelSize: Appearance.typescale.bodySmall.size
                text: {
                    const lines = depthMarker.content.split("\n");
                    const wallpaper = Config.options.background.wallpaperPath;
                    if ((lines[0] ?? "").trim() !== wallpaper || ((lines[2] ?? "").trim() || "u2netp") !== Config.options.lock.depth.model)
                        return Translation.tr("Mask: not generated yet for this wallpaper (needs rembg in the shell's Python environment)");
                    const cov = (lines[1] ?? "").trim().split(" ").map(Number);
                    const c = ((Config.options.lock.clock.position ?? "top") === "top" ? cov[0] : cov[1]) || 0;
                    if (c >= 0.45)
                        return Translation.tr("Paused for this wallpaper: the subject would hide %1% of the clock. Try a photo with the subject lower or to the side, or change the clock position.").arg(Math.round(c * 100));
                    return Translation.tr("Active: the subject covers %1% of the clock area").arg(Math.round(c * 100));
                }
            }

            ConfigSelectionArray {
                currentValue: Config.options.lock.depth.model
                onSelected: newValue => Config.options.lock.depth.model = newValue
                options: [
                    { displayName: Translation.tr("Fast (u2netp, 5 MB)"), icon: "bolt", value: "u2netp" },
                    { displayName: Translation.tr("Accurate (ISNet, ~170 MB download)"), icon: "high_quality", value: "isnet-general-use" }
                ]
            }
        }

    }

    ContentSection {
        title: Translation.tr("Appearance")

        ContentSubsection {
            title: Translation.tr("Style: general")

            ConfigSwitch {
                buttonIcon: "center_focus_weak"
                text: Translation.tr('Center clock')
                checked: Config.options.lock.centerClock
                onCheckedChanged: {
                    Config.options.lock.centerClock = checked;
                }
            }

            ConfigSwitch {
                buttonIcon: "info"
                text: Translation.tr('Show "Locked" text')
                checked: Config.options.lock.showLockedText
                onCheckedChanged: {
                    Config.options.lock.showLockedText = checked;
                }
            }

            ConfigSwitch {
                buttonIcon: "shapes"
                text: Translation.tr('Use varying shapes for password characters')
                checked: Config.options.lock.materialShapeChars
                onCheckedChanged: {
                    Config.options.lock.materialShapeChars = checked;
                }
            }
        }
        ContentSubsection {
            title: Translation.tr("Style: Blurred")

            ConfigSwitch {
                buttonIcon: "blur_on"
                text: Translation.tr('Enable blur')
                checked: Config.options.lock.blur.enable
                onCheckedChanged: {
                    Config.options.lock.blur.enable = checked;
                }
            }

            ConfigSpinBox {
                icon: "loupe"
                text: Translation.tr("Extra wallpaper zoom (%)")
                value: Config.options.lock.blur.extraZoom * 100
                from: 1
                to: 150
                stepSize: 2
                onValueChanged: {
                    Config.options.lock.blur.extraZoom = value / 100;
                }
            }
        }
    }

    ContentSection {
        title: Translation.tr("Behavior and security")

        ConfigSwitch {
            buttonIcon: "water_drop"
            text: Translation.tr('Use Hyprlock (instead of Quickshell)')
            checked: Config.options.lock.useHyprlock
            onCheckedChanged: {
                Config.options.lock.useHyprlock = checked;
            }
            StyledToolTip {
                text: Translation.tr("If you want to somehow use fingerprint unlock...")
            }
        }

        ConfigSwitch {
            buttonIcon: "account_circle"
            text: Translation.tr('Launch on startup')
            checked: Config.options.lock.launchOnStartup
            onCheckedChanged: {
                Config.options.lock.launchOnStartup = checked;
            }
        }

        ContentSubsection {
            title: Translation.tr("Security")

            ConfigSwitch {
                buttonIcon: "settings_power"
                text: Translation.tr('Require password to power off/restart')
                checked: Config.options.lock.security.requirePasswordToPower
                onCheckedChanged: {
                    Config.options.lock.security.requirePasswordToPower = checked;
                }
                StyledToolTip {
                    text: Translation.tr("Remember that on most devices one can always hold the power button to force shutdown\nThis only makes it a tiny bit harder for accidents to happen")
                }
            }

            ConfigSwitch {
                buttonIcon: "key_vertical"
                text: Translation.tr('Also unlock keyring')
                checked: Config.options.lock.security.unlockKeyring
                onCheckedChanged: {
                    Config.options.lock.security.unlockKeyring = checked;
                }
                StyledToolTip {
                    text: Translation.tr("This is usually safe and needed for your browser and AI sidebar anyway\nMostly useful for those who use lock on startup instead of a display manager that does it (GDM, SDDM, etc.)")
                }
            }
        }

    }
}
