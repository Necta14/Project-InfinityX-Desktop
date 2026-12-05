import QtQuick
import Quickshell.Io
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * "QS Panel" of the Infinity Suite: the sidebars and the quick settings panel
 * (tiles, header image, layout).
 */
ContentPage {
    forceWidth: true

    ContentSection {
        icon: "side_navigation"
        title: Translation.tr("Sidebars")

        ConfigSwitch {
            buttonIcon: "memory"
            text: Translation.tr('Keep right sidebar loaded')
            checked: Config.options.sidebar.keepRightSidebarLoaded
            onCheckedChanged: {
                Config.options.sidebar.keepRightSidebarLoaded = checked;
            }
            StyledToolTip {
                text: Translation.tr("When enabled keeps the content of the right sidebar loaded to reduce the delay when opening,\nat the cost of around 15MB of consistent RAM usage. Delay significance depends on your system's performance.\nUsing a custom kernel like linux-cachyos might help")
            }
        }

        ConfigSwitch {
            buttonIcon: "translate"
            text: Translation.tr('Enable translator')
            checked: Config.options.sidebar.translator.enable
            onCheckedChanged: {
                Config.options.sidebar.translator.enable = checked;
            }
        }

        ConfigSwitch {
            buttonIcon: "data_usage"
            text: Translation.tr("Show Claude usage limits")
            checked: Config.options.sidebar.claudeUsage.enable
            onCheckedChanged: {
                Config.options.sidebar.claudeUsage.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("Adds a Limit usages tab to the right sidebar. While on, it reads the Claude Code sign-in token from ~/.claude/.credentials.json once a minute and sends it only to api.anthropic.com to ask for your plan limits. The token is never stored or shown. Off by default.")
            }
        }

        ContentSubsection {
            title: Translation.tr("Quick toggles")
            
            ConfigSelectionArray {
                Layout.fillWidth: false
                currentValue: Config.options.sidebar.quickToggles.style
                onSelected: newValue => {
                    Config.options.sidebar.quickToggles.style = newValue;
                }
                options: [
                    {
                        displayName: Translation.tr("Classic"),
                        icon: "password_2",
                        value: "classic"
                    },
                    {
                        displayName: Translation.tr("Android"),
                        icon: "action_key",
                        value: "android"
                    }
                ]
            }
        }

        ContentSubsection {
            title: Translation.tr("Sliders")

            ConfigSwitch {
                buttonIcon: "check"
                text: Translation.tr("Enable")
                checked: Config.options.sidebar.quickSliders.enable
                onCheckedChanged: {
                    Config.options.sidebar.quickSliders.enable = checked;
                }
            }
            
            ConfigSwitch {
                buttonIcon: "brightness_6"
                text: Translation.tr("Brightness")
                enabled: Config.options.sidebar.quickSliders.enable
                checked: Config.options.sidebar.quickSliders.showBrightness
                onCheckedChanged: {
                    Config.options.sidebar.quickSliders.showBrightness = checked;
                }
            }

            ConfigSwitch {
                buttonIcon: "volume_up"
                text: Translation.tr("Volume")
                enabled: Config.options.sidebar.quickSliders.enable
                checked: Config.options.sidebar.quickSliders.showVolume
                onCheckedChanged: {
                    Config.options.sidebar.quickSliders.showVolume = checked;
                }
            }

            ConfigSwitch {
                buttonIcon: "mic"
                text: Translation.tr("Microphone")
                enabled: Config.options.sidebar.quickSliders.enable
                checked: Config.options.sidebar.quickSliders.showMic
                onCheckedChanged: {
                    Config.options.sidebar.quickSliders.showMic = checked;
                }
            }
        }

        ContentSubsection {
            title: Translation.tr("Corner open")
            tooltip: Translation.tr("Allows you to open sidebars by clicking or hovering screen corners regardless of bar position")
            ConfigRow {
                uniform: true
                ConfigSwitch {
                    buttonIcon: "check"
                    text: Translation.tr("Enable")
                    checked: Config.options.sidebar.cornerOpen.enable
                    onCheckedChanged: {
                        Config.options.sidebar.cornerOpen.enable = checked;
                    }
                }
            }
            ConfigSwitch {
                buttonIcon: "highlight_mouse_cursor"
                text: Translation.tr("Hover to trigger")
                checked: Config.options.sidebar.cornerOpen.clickless
                onCheckedChanged: {
                    Config.options.sidebar.cornerOpen.clickless = checked;
                }

                StyledToolTip {
                    text: Translation.tr("When this is off you'll have to click")
                }
            }
            Row {
                ConfigSwitch {
                    enabled: !Config.options.sidebar.cornerOpen.clickless
                    text: Translation.tr("Force hover open at absolute corner")
                    checked: Config.options.sidebar.cornerOpen.clicklessCornerEnd
                    onCheckedChanged: {
                        Config.options.sidebar.cornerOpen.clicklessCornerEnd = checked;
                    }

                    StyledToolTip {
                        text: Translation.tr("When the previous option is off and this is on,\nyou can still hover the corner's end to open sidebar,\nand the remaining area can be used for volume/brightness scroll")
                    }
                }
                ConfigSpinBox {
                    icon: "arrow_cool_down"
                    text: Translation.tr("with vertical offset")
                    value: Config.options.sidebar.cornerOpen.clicklessCornerVerticalOffset
                    from: 0
                    to: 20
                    stepSize: 1
                    onValueChanged: {
                        Config.options.sidebar.cornerOpen.clicklessCornerVerticalOffset = value;
                    }
                    MouseArea {
                        id: mouseArea
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                        StyledToolTip {
                            extraVisibleCondition: mouseArea.containsMouse
                            text: Translation.tr("Why this is cool:\nFor non-0 values, it won't trigger when you reach the\nscreen corner along the horizontal edge, but it will when\nyou do along the vertical edge")
                        }
                    }
                }
            }
            
            ConfigRow {
                uniform: true
                ConfigSwitch {
                    buttonIcon: "vertical_align_bottom"
                    text: Translation.tr("Place at bottom")
                    checked: Config.options.sidebar.cornerOpen.bottom
                    onCheckedChanged: {
                        Config.options.sidebar.cornerOpen.bottom = checked;
                    }

                    StyledToolTip {
                        text: Translation.tr("Place the corners to trigger at the bottom")
                    }
                }
                ConfigSwitch {
                    buttonIcon: "unfold_more_double"
                    text: Translation.tr("Value scroll")
                    checked: Config.options.sidebar.cornerOpen.valueScroll
                    onCheckedChanged: {
                        Config.options.sidebar.cornerOpen.valueScroll = checked;
                    }

                    StyledToolTip {
                        text: Translation.tr("Brightness and volume")
                    }
                }
            }
            ConfigSwitch {
                buttonIcon: "visibility"
                text: Translation.tr("Visualize region")
                checked: Config.options.sidebar.cornerOpen.visualize
                onCheckedChanged: {
                    Config.options.sidebar.cornerOpen.visualize = checked;
                }
            }
            ConfigRow {
                ConfigSpinBox {
                    icon: "arrow_range"
                    text: Translation.tr("Region width")
                    value: Config.options.sidebar.cornerOpen.cornerRegionWidth
                    from: 1
                    to: 300
                    stepSize: 1
                    onValueChanged: {
                        Config.options.sidebar.cornerOpen.cornerRegionWidth = value;
                    }
                }
                ConfigSpinBox {
                    icon: "height"
                    text: Translation.tr("Region height")
                    value: Config.options.sidebar.cornerOpen.cornerRegionHeight
                    from: 1
                    to: 300
                    stepSize: 1
                    onValueChanged: {
                        Config.options.sidebar.cornerOpen.cornerRegionHeight = value;
                    }
                }
            }
        }
    }

    ContentSection {
        id: quickPanelSection
        icon: "tune"
        title: Translation.tr("Quick settings panel")

        readonly property var background: Config.options.sidebar.quickPanel.background
        readonly property var android: Config.options.sidebar.quickToggles.android
        readonly property bool androidStyle: Config.options.sidebar.quickToggles.style === "android"

        ConfigSwitch {
            buttonIcon: "wallpaper"
            text: Translation.tr("Header image")
            checked: quickPanelSection.background.enable
            onCheckedChanged: {
                Config.options.sidebar.quickPanel.background.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("Show a picture behind the clock and date at the top of the Quick Settings panel")
            }
        }

        ConfigTextField {
            enabled: quickPanelSection.background.enable
            placeholderText: Translation.tr("Image file")
            text: quickPanelSection.background.imagePath
            onTextChanged: {
                Config.options.sidebar.quickPanel.background.imagePath = text.trim();
            }
        }

        SegmentedRow {
            icon: "image"
            title: Translation.tr("Use current wallpaper")
            subtitle: Translation.tr("Take the picture from your desktop wallpaper")
            onClicked: {
                const bg = Config.options.background;
                const wallpaper = bg.wallpaperPath ?? "";
                const isVideo = /\.(mp4|webm|mkv|avi|mov)$/i.test(wallpaper);
                const path = (isVideo ? bg.thumbnailPath : wallpaper) ?? "";
                Config.options.sidebar.quickPanel.background.imagePath = path.replace(/^file:\/\//, "");
                Config.options.sidebar.quickPanel.background.enable = path.length > 0;
            }
        }

        ContentSubsection {
            enabled: quickPanelSection.background.enable
            title: Translation.tr("Image covers")

            ConfigSelectionArray {
                currentValue: quickPanelSection.background.fullPanel ? "panel" : "header"
                onSelected: newValue => {
                    Config.options.sidebar.quickPanel.background.fullPanel = newValue === "panel";
                }
                options: [
                    {
                        displayName: Translation.tr("Header only"),
                        icon: "web_asset",
                        value: "header"
                    },
                    {
                        displayName: Translation.tr("Whole panel"),
                        icon: "crop_portrait",
                        value: "panel"
                    }
                ]
            }
        }

        ConfigSpinBox {
            enabled: quickPanelSection.background.enable && !quickPanelSection.background.fullPanel
            icon: "height"
            text: Translation.tr("Header height (px)")
            value: quickPanelSection.background.headerHeight
            from: 100
            to: 400
            stepSize: 10
            onValueChanged: {
                Config.options.sidebar.quickPanel.background.headerHeight = value;
            }
        }

        ConfigSpinBox {
            enabled: quickPanelSection.background.enable
            icon: "brightness_6"
            text: Translation.tr("Image darkening (%)")
            value: quickPanelSection.background.dim
            from: 0
            to: 90
            stepSize: 5
            onValueChanged: {
                Config.options.sidebar.quickPanel.background.dim = value;
            }
        }

        ContentSubsection {
            enabled: quickPanelSection.androidStyle
            title: Translation.tr("Tile shape")

            ConfigSelectionArray {
                currentValue: quickPanelSection.android.tileShape
                onSelected: newValue => {
                    Config.options.sidebar.quickToggles.android.tileShape = newValue;
                }
                options: [
                    {
                        displayName: Translation.tr("Pill"),
                        icon: "pill",
                        value: "pill"
                    },
                    {
                        displayName: Translation.tr("Rounded rectangle"),
                        icon: "rounded_corner",
                        value: "rounded"
                    },
                    {
                        displayName: Translation.tr("Rounded square"),
                        icon: "square",
                        value: "square"
                    }
                ]
            }
        }

        ConfigSpinBox {
            enabled: quickPanelSection.androidStyle
            icon: "splitscreen_left"
            text: Translation.tr("Columns")
            value: quickPanelSection.android.tileColumns
            from: 3
            to: 5
            stepSize: 1
            onValueChanged: {
                Config.options.sidebar.quickToggles.android.tileColumns = value;
            }
        }

        ConfigSpinBox {
            enabled: quickPanelSection.androidStyle
            icon: "splitscreen_top"
            text: Translation.tr("Rows per page")
            value: quickPanelSection.android.maxRowsPerPage
            from: 1
            to: 6
            stepSize: 1
            onValueChanged: {
                Config.options.sidebar.quickToggles.android.maxRowsPerPage = value;
            }
        }
    }
}
