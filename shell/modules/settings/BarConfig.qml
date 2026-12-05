import QtQuick
import QtQuick.Layouts
import qs.services
import qs.modules.common
import qs.modules.common.widgets

ContentPage {
    forceWidth: true

    ContentSection {
        icon: "notifications"
        title: Translation.tr("Notifications")
        ConfigSwitch {
            buttonIcon: "counter_2"
            text: Translation.tr("Unread indicator: show count")
            checked: Config.options.bar.indicators.notifications.showUnreadCount
            onCheckedChanged: {
                Config.options.bar.indicators.notifications.showUnreadCount = checked;
            }
        }
    }
    
    ContentSection {
        icon: "spoke"
        title: Translation.tr("Positioning")

        ConfigRow {
            ContentSubsection {
                title: Translation.tr("Bar position")
                Layout.fillWidth: true

                ConfigSelectionArray {
                    currentValue: (Config.options.bar.bottom ? 1 : 0) | (Config.options.bar.vertical ? 2 : 0)
                    onSelected: newValue => {
                        Config.options.bar.bottom = (newValue & 1) !== 0;
                        Config.options.bar.vertical = (newValue & 2) !== 0;
                    }
                    options: [
                        {
                            displayName: Translation.tr("Top"),
                            icon: "arrow_upward",
                            value: 0 // bottom: false, vertical: false
                        },
                        {
                            displayName: Translation.tr("Left"),
                            icon: "arrow_back",
                            value: 2 // bottom: false, vertical: true
                        },
                        {
                            displayName: Translation.tr("Bottom"),
                            icon: "arrow_downward",
                            value: 1 // bottom: true, vertical: false
                        },
                        {
                            displayName: Translation.tr("Right"),
                            icon: "arrow_forward",
                            value: 3 // bottom: true, vertical: true
                        }
                    ]
                }
            }
            ContentSubsection {
                title: Translation.tr("Automatically hide")
                Layout.fillWidth: false

                ConfigSelectionArray {
                    currentValue: Config.options.bar.autoHide.enable
                    onSelected: newValue => {
                        Config.options.bar.autoHide.enable = newValue; // Update local copy
                    }
                    options: [
                        {
                            displayName: Translation.tr("No"),
                            icon: "close",
                            value: false
                        },
                        {
                            displayName: Translation.tr("Yes"),
                            icon: "check",
                            value: true
                        }
                    ]
                }
            }
        }

        ConfigRow {
            
            ContentSubsection {
                title: Translation.tr("Corner style")
                Layout.fillWidth: true

                ConfigSelectionArray {
                    currentValue: Config.options.bar.cornerStyle
                    onSelected: newValue => {
                        Config.options.bar.cornerStyle = newValue; // Update local copy
                    }
                    options: [
                        {
                            displayName: Translation.tr("Hug"),
                            icon: "line_curve",
                            value: 0
                        },
                        {
                            displayName: Translation.tr("Float"),
                            icon: "page_header",
                            value: 1
                        },
                        {
                            displayName: Translation.tr("Rect"),
                            icon: "toolbar",
                            value: 2
                        }
                    ]
                }
            }

            ContentSubsection {
                title: Translation.tr("Group style")
                Layout.fillWidth: false

                ConfigSelectionArray {
                    currentValue: Config.options.bar.borderless
                    onSelected: newValue => {
                        Config.options.bar.borderless = newValue; // Update local copy
                    }
                    options: [
                        {
                            displayName: Translation.tr("Pills"),
                            icon: "location_chip",
                            value: false
                        },
                        {
                            displayName: Translation.tr("Line-separated"),
                            icon: "split_scene",
                            value: true
                        }
                    ]
                }
            }
        }
    }

    ContentSection {
        icon: "shelf_auto_hide"
        title: Translation.tr("Tray")

        ConfigSwitch {
            buttonIcon: "keep"
            text: Translation.tr('Make icons pinned by default')
            checked: Config.options.tray.invertPinnedItems
            onCheckedChanged: {
                Config.options.tray.invertPinnedItems = checked;
            }
        }
        
        ConfigSwitch {
            buttonIcon: "colors"
            text: Translation.tr('Tint icons')
            checked: Config.options.tray.monochromeIcons
            onCheckedChanged: {
                Config.options.tray.monochromeIcons = checked;
            }
        }
    }

    ContentSection {
        icon: "widgets"
        title: Translation.tr("Utility buttons")

        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "content_cut"
                text: Translation.tr("Screen snip")
                checked: Config.options.bar.utilButtons.showScreenSnip
                onCheckedChanged: {
                    Config.options.bar.utilButtons.showScreenSnip = checked;
                }
            }
            ConfigSwitch {
                buttonIcon: "colorize"
                text: Translation.tr("Color picker")
                checked: Config.options.bar.utilButtons.showColorPicker
                onCheckedChanged: {
                    Config.options.bar.utilButtons.showColorPicker = checked;
                }
            }
        }
        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "keyboard"
                text: Translation.tr("Keyboard toggle")
                checked: Config.options.bar.utilButtons.showKeyboardToggle
                onCheckedChanged: {
                    Config.options.bar.utilButtons.showKeyboardToggle = checked;
                }
            }
            ConfigSwitch {
                buttonIcon: "mic"
                text: Translation.tr("Mic toggle")
                checked: Config.options.bar.utilButtons.showMicToggle
                onCheckedChanged: {
                    Config.options.bar.utilButtons.showMicToggle = checked;
                }
            }
        }
        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "dark_mode"
                text: Translation.tr("Dark/Light toggle")
                checked: Config.options.bar.utilButtons.showDarkModeToggle
                onCheckedChanged: {
                    Config.options.bar.utilButtons.showDarkModeToggle = checked;
                }
            }
            ConfigSwitch {
                buttonIcon: "speed"
                text: Translation.tr("Performance Profile toggle")
                checked: Config.options.bar.utilButtons.showPerformanceProfileToggle
                onCheckedChanged: {
                    Config.options.bar.utilButtons.showPerformanceProfileToggle = checked;
                }
            }
        }
        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "videocam"
                text: Translation.tr("Record")
                checked: Config.options.bar.utilButtons.showScreenRecord
                onCheckedChanged: {
                    Config.options.bar.utilButtons.showScreenRecord = checked;
                }
            }
        }
    }

    ContentSection {
        icon: "cloud"
        title: Translation.tr("Weather")
        ConfigSwitch {
            buttonIcon: "check"
            text: Translation.tr("Enable")
            checked: Config.options.bar.weather.enable
            onCheckedChanged: {
                Config.options.bar.weather.enable = checked;
            }
        }
    }

    ContentSection {
        icon: "workspaces"
        title: Translation.tr("Workspaces")

        ConfigSwitch {
            buttonIcon: "counter_1"
            text: Translation.tr('Always show numbers')
            checked: Config.options.bar.workspaces.alwaysShowNumbers
            onCheckedChanged: {
                Config.options.bar.workspaces.alwaysShowNumbers = checked;
            }
        }

        ConfigSwitch {
            buttonIcon: "award_star"
            text: Translation.tr('Show app icons')
            checked: Config.options.bar.workspaces.showAppIcons
            onCheckedChanged: {
                Config.options.bar.workspaces.showAppIcons = checked;
            }
        }

        ConfigSwitch {
            buttonIcon: "colors"
            text: Translation.tr('Tint app icons')
            checked: Config.options.bar.workspaces.monochromeIcons
            onCheckedChanged: {
                Config.options.bar.workspaces.monochromeIcons = checked;
            }
        }

        ConfigSpinBox {
            icon: "view_column"
            text: Translation.tr("Workspaces shown")
            value: Config.options.bar.workspaces.shown
            from: 1
            to: 30
            stepSize: 1
            onValueChanged: {
                Config.options.bar.workspaces.shown = value;
            }
        }

        ConfigSpinBox {
            icon: "touch_long"
            text: Translation.tr("Number show delay when pressing Super (ms)")
            value: Config.options.bar.workspaces.showNumberDelay
            from: 0
            to: 1000
            stepSize: 50
            onValueChanged: {
                Config.options.bar.workspaces.showNumberDelay = value;
            }
        }

        ContentSubsection {
            title: Translation.tr("Number style")

            ConfigSelectionArray {
                currentValue: JSON.stringify(Config.options.bar.workspaces.numberMap)
                onSelected: newValue => {
                    Config.options.bar.workspaces.numberMap = JSON.parse(newValue)
                }
                options: [
                    {
                        displayName: Translation.tr("Normal"),
                        icon: "timer_10",
                        value: '[]'
                    },
                    {
                        displayName: Translation.tr("Han chars"),
                        icon: "square_dot",
                        value: '["一","二","三","四","五","六","七","八","九","十","十一","十二","十三","十四","十五","十六","十七","十八","十九","二十"]'
                    },
                    {
                        displayName: Translation.tr("Roman"),
                        icon: "account_balance",
                        value: '["I","II","III","IV","V","VI","VII","VIII","IX","X","XI","XII","XIII","XIV","XV","XVI","XVII","XVIII","XIX","XX"]'
                    }
                ]
            }
        }
    }

    ContentSection {
        icon: "tooltip"
        title: Translation.tr("Tooltips")
        ConfigSwitch {
            buttonIcon: "ads_click"
            text: Translation.tr("Click to show")
            checked: Config.options.bar.tooltips.clickToShow
            onCheckedChanged: {
                Config.options.bar.tooltips.clickToShow = checked;
            }
        }
    }

    ContentSection {
        icon: "network_check"
        title: Translation.tr("Network traffic monitor")

        ConfigSwitch {
            buttonIcon: "speed"
            text: Translation.tr("Show in the bar")
            summary: Translation.tr("Live upload and download speed")
            checked: Config.options.bar.networkTraffic.enable
            onCheckedChanged: {
                Config.options.bar.networkTraffic.enable = checked;
            }
        }

        ContentSubsection {
            enabled: Config.options.bar.networkTraffic.enable
            title: Translation.tr("Display mode")

            ConfigSelectionArray {
                currentValue: Config.options.bar.networkTraffic.mode
                onSelected: newValue => {
                    Config.options.bar.networkTraffic.mode = newValue;
                }
                options: [
                    { displayName: Translation.tr("Upload only"), icon: "arrow_upward", value: 1 },
                    { displayName: Translation.tr("Download only"), icon: "arrow_downward", value: 2 },
                    { displayName: Translation.tr("Upload and download"), icon: "swap_vert", value: 3 }
                ]
            }
        }

        ContentSubsection {
            enabled: Config.options.bar.networkTraffic.enable
            title: Translation.tr("Traffic measurement units")

            ConfigSelectionArray {
                currentValue: Config.options.bar.networkTraffic.units
                onSelected: newValue => {
                    Config.options.bar.networkTraffic.units = newValue;
                }
                options: [
                    { displayName: Translation.tr("Kilobits per second (kb/s)"), icon: "network_check", value: 0 },
                    { displayName: Translation.tr("Megabits per second (Mb/s)"), icon: "network_check", value: 1 },
                    { displayName: Translation.tr("Kilobytes per second (kB/s)"), icon: "network_check", value: 2 },
                    { displayName: Translation.tr("Megabytes per second (MB/s)"), icon: "network_check", value: 3 },
                    { displayName: Translation.tr("Automatic (kB/s or MB/s)"), icon: "auto_mode", value: 4 }
                ]
            }
        }

        ContentSubsection {
            enabled: Config.options.bar.networkTraffic.enable
            title: Translation.tr("Layout")
            tooltip: Translation.tr("Stacked puts upload and download on two lines when both are shown")

            ConfigSelectionArray {
                currentValue: Config.options.bar.networkTraffic.layout
                onSelected: newValue => {
                    Config.options.bar.networkTraffic.layout = newValue;
                }
                options: [
                    { displayName: Translation.tr("Stacked"), icon: "table_rows", value: "stacked" },
                    { displayName: Translation.tr("Single line"), icon: "view_stream", value: "single" }
                ]
            }
        }

        ConfigSwitch {
            enabled: Config.options.bar.networkTraffic.enable
            buttonIcon: "visibility_off"
            text: Translation.tr("Auto hide")
            summary: Translation.tr("Hide the traffic monitor when there is no activity")
            checked: Config.options.bar.networkTraffic.autoHide
            onCheckedChanged: {
                Config.options.bar.networkTraffic.autoHide = checked;
            }
        }

        ConfigSpinBox {
            enabled: Config.options.bar.networkTraffic.enable && Config.options.bar.networkTraffic.autoHide
            icon: "vertical_align_bottom"
            text: Translation.tr("Auto hide threshold (kB/s)")
            value: Config.options.bar.networkTraffic.autoHideThreshold
            from: 0
            to: 1000
            stepSize: 10
            onValueChanged: {
                Config.options.bar.networkTraffic.autoHideThreshold = value;
            }
        }

        ConfigSwitch {
            enabled: Config.options.bar.networkTraffic.enable
            buttonIcon: "arrow_upward"
            text: Translation.tr("Hide arrows")
            checked: Config.options.bar.networkTraffic.hideArrows
            onCheckedChanged: {
                Config.options.bar.networkTraffic.hideArrows = checked;
            }
        }

        ConfigSpinBox {
            enabled: Config.options.bar.networkTraffic.enable
            icon: "timer"
            text: Translation.tr("Refresh interval (s)")
            value: Config.options.bar.networkTraffic.refreshInterval
            from: 1
            to: 10
            stepSize: 1
            onValueChanged: {
                Config.options.bar.networkTraffic.refreshInterval = value;
            }
        }
    }

    ContentSection {
        icon: "battery_android_full"
        title: Translation.tr("Battery bar")

        ConfigSwitch {
            buttonIcon: "battery_android_full"
            text: Translation.tr("Enable")
            summary: Translation.tr("Display and customize battery bar on the edge of the bar")
            checked: Config.options.bar.batteryBar.enable
            onCheckedChanged: {
                Config.options.bar.batteryBar.enable = checked;
            }
        }

        ConfigSpinBox {
            enabled: Config.options.bar.batteryBar.enable
            icon: "line_weight"
            text: Translation.tr("Thickness (px)")
            value: Config.options.bar.batteryBar.thickness
            from: 1
            to: 4
            stepSize: 1
            onValueChanged: {
                Config.options.bar.batteryBar.thickness = value;
            }
        }

        ContentSubsection {
            enabled: Config.options.bar.batteryBar.enable
            title: Translation.tr("Alignment")

            ConfigSelectionArray {
                currentValue: Config.options.bar.batteryBar.style
                onSelected: newValue => {
                    Config.options.bar.batteryBar.style = newValue;
                }
                options: [
                    { displayName: Translation.tr("Regular"), icon: "align_horizontal_left", value: 0 },
                    { displayName: Translation.tr("Center-mirrored"), icon: "align_horizontal_center", value: 1 },
                    { displayName: Translation.tr("Reversed"), icon: "align_horizontal_right", value: 2 }
                ]
            }
        }

        ConfigSwitch {
            enabled: Config.options.bar.batteryBar.enable
            buttonIcon: "gradient"
            text: Translation.tr("Blend colors")
            summary: Translation.tr("Blend full/empty colors corresponding to battery percentage")
            checked: Config.options.bar.batteryBar.blendColors
            onCheckedChanged: {
                Config.options.bar.batteryBar.blendColors = checked;
            }
        }

        ConfigSwitch {
            enabled: Config.options.bar.batteryBar.enable && Config.options.bar.batteryBar.blendColors
            buttonIcon: "swap_horiz"
            text: Translation.tr("Reverse color direction")
            summary: Translation.tr("Blend the other way around the color wheel")
            checked: Config.options.bar.batteryBar.blendReverse
            onCheckedChanged: {
                Config.options.bar.batteryBar.blendReverse = checked;
            }
        }

        ContentSubsection {
            enabled: Config.options.bar.batteryBar.enable
            title: Translation.tr("Color")

            ConfigSelectionArray {
                currentValue: Config.options.bar.batteryBar.color
                onSelected: newValue => {
                    Config.options.bar.batteryBar.color = newValue;
                }
                options: [
                    { displayName: Translation.tr("Primary"), icon: "palette", value: "primary" },
                    { displayName: Translation.tr("Secondary"), icon: "palette", value: "secondary" },
                    { displayName: Translation.tr("Tertiary"), icon: "palette", value: "tertiary" }
                ]
            }
        }

        ContentSubsection {
            enabled: Config.options.bar.batteryBar.enable
            title: Translation.tr("Low battery color")

            ConfigSelectionArray {
                currentValue: Config.options.bar.batteryBar.lowColor
                onSelected: newValue => {
                    Config.options.bar.batteryBar.lowColor = newValue;
                }
                options: [
                    { displayName: Translation.tr("Error"), icon: "error", value: "error" },
                    { displayName: Translation.tr("Tertiary"), icon: "palette", value: "tertiary" },
                    { displayName: Translation.tr("Secondary"), icon: "palette", value: "secondary" }
                ]
            }
        }

        ConfigSwitch {
            enabled: Config.options.bar.batteryBar.enable
            buttonIcon: "bolt"
            text: Translation.tr("Charging animation")
            checked: Config.options.bar.batteryBar.animate
            onCheckedChanged: {
                Config.options.bar.batteryBar.animate = checked;
            }
        }

        ConfigSwitch {
            enabled: Config.options.bar.batteryBar.enable
            buttonIcon: "format_color_fill"
            text: Translation.tr("Custom charging color")
            checked: Config.options.bar.batteryBar.customChargingColor
            onCheckedChanged: {
                Config.options.bar.batteryBar.customChargingColor = checked;
            }
        }

        ContentSubsection {
            enabled: Config.options.bar.batteryBar.enable && Config.options.bar.batteryBar.customChargingColor
            title: Translation.tr("Charging color")

            ConfigSelectionArray {
                currentValue: Config.options.bar.batteryBar.chargingColor
                onSelected: newValue => {
                    Config.options.bar.batteryBar.chargingColor = newValue;
                }
                options: [
                    { displayName: Translation.tr("Primary"), icon: "palette", value: "primary" },
                    { displayName: Translation.tr("Secondary"), icon: "palette", value: "secondary" },
                    { displayName: Translation.tr("Tertiary"), icon: "palette", value: "tertiary" }
                ]
            }
        }
    }
}
