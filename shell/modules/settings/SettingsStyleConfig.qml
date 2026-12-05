import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * "Settings style" of the Infinity Suite: how the Settings app itself looks. Same options as on
 * the phone (greetings, wallpaper header, icon style, corners, random colours), plus the profile
 * shown next to the search bar and a switch for the animations.
 */
ContentPage {
    id: page
    forceWidth: true

    readonly property var style: Config.options.appearance.settingsStyle
    readonly property var iconStyleNames: [
        Translation.tr("Solid bg + White icon"), Translation.tr("Gradient bg + White icon"), Translation.tr("Alpha bg + Color icon"),
        Translation.tr("Accent outline + Accent icon"), Translation.tr("Solid outline + Solid icon"), Translation.tr("Colored icon (No bg)"),
        Translation.tr("Disabled (Accent color)")
    ]
    // Sample entries: the phone's keys, so the preview shows the real colours
    readonly property var samples: [
        { key: "top_level_infinity_suite", icon: "science" },
        { key: "top_level_network", icon: "wifi" },
        { key: "top_level_connected_devices", icon: "devices_other" },
        { key: "top_level_display", icon: "brightness_medium" },
        { key: "top_level_wallpaper", icon: "palette" },
        { key: "top_level_sound", icon: "volume_up" },
        { key: "top_level_battery", icon: "battery_android_full" },
        { key: "top_level_security", icon: "fingerprint" }
    ]

    Process {
        id: pickAvatarProc
        command: ["kdialog", "--title", Translation.tr("Choose a profile picture"), "--getopenfilename", FileUtils.trimFileProtocol(Directories.home), "*.png *.webp *.jpg *.jpeg|" + Translation.tr("Pictures")]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length > 0) Config.options.appearance.settingsStyle.avatarPath = path;
            }
        }
    }

    // Live preview of the icon style
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 112
        radius: Appearance.shape.extraLarge
        color: Appearance.colors.colSettingsCard

        Flow {
            id: previewFlow
            anchors.centerIn: parent
            width: Math.min(parent.width - 32, page.samples.length * 56 - 16)
            spacing: 16
            Repeater {
                model: page.samples
                delegate: SettingsBadge {
                    required property var modelData
                    key: modelData.key
                    icon: modelData.icon
                }
            }
        }
    }

    ContentSection {
        icon: "tune"
        title: Translation.tr("General")

        ConfigSwitch {
            buttonIcon: "waving_hand"
            text: Translation.tr("Show random contextual messages")
            checked: page.style.greetings
            onCheckedChanged: Config.options.appearance.settingsStyle.greetings = checked
            StyledToolTip {
                text: Translation.tr("Display random time based greetings which make your day lively")
            }
        }
        ConfigSwitch {
            buttonIcon: "wallpaper"
            text: Translation.tr("Show animated settings header")
            checked: page.style.header
            onCheckedChanged: Config.options.appearance.settingsStyle.header = checked
            StyledToolTip {
                text: Translation.tr("Display wallpaper based header image below search bar")
            }
        }
        ConfigSwitch {
            buttonIcon: "blur_on"
            enabled: page.style.header
            text: Translation.tr("Blur the header image")
            checked: page.style.headerBlur
            onCheckedChanged: Config.options.appearance.settingsStyle.headerBlur = checked
            StyledToolTip {
                text: Translation.tr("Also toggled by a long press (or a right click) on the header")
            }
        }
        ConfigSwitch {
            buttonIcon: "animation"
            text: Translation.tr("Animations")
            checked: page.style.motion
            onCheckedChanged: Config.options.appearance.settingsStyle.motion = checked
            StyledToolTip {
                text: Translation.tr("Page transitions, the list fading in and the springy overscroll")
            }
        }
    }

    ContentSection {
        icon: "interests"
        title: Translation.tr("Icons style")

        ConfigSwitch {
            buttonIcon: "shuffle"
            text: Translation.tr("Random colors for settings icons")
            checked: page.style.iconRandomColors
            onCheckedChanged: Config.options.appearance.settingsStyle.iconRandomColors = checked
            StyledToolTip {
                text: Translation.tr("Use random colors for each setting icon")
            }
        }
        ContentSubsection {
            title: Translation.tr("Settings icons style")
            ConfigSelectionArray {
                currentValue: page.style.iconStyle
                onSelected: newValue => Config.options.appearance.settingsStyle.iconStyle = newValue
                options: page.iconStyleNames.map((name, i) => ({ displayName: name, icon: ["circle", "gradient", "opacity", "radio_button_unchecked", "trip_origin", "format_color_text", "block"][i], value: i }))
            }
        }
        ContentSubsection {
            title: Translation.tr("Settings icons corner style")
            ConfigSelectionArray {
                currentValue: page.style.iconCorner
                onSelected: newValue => Config.options.appearance.settingsStyle.iconCorner = newValue
                options: [
                    { displayName: Translation.tr("Round"), icon: "circle", value: 0 },
                    { displayName: Translation.tr("Squarish"), icon: "rounded_corner", value: 1 }
                ]
            }
        }
    }

    ContentSection {
        icon: "account_circle"
        title: Translation.tr("Profile")

        ContentSubsection {
            title: Translation.tr("Name in the greetings")
            ConfigTextField {
                Layout.fillWidth: true
                placeholderText: Translation.tr("Empty: the full name of your account")
                text: page.style.displayName
                onTextChanged: Config.options.appearance.settingsStyle.displayName = text
            }
        }
        SegmentedRow {
            icon: "add_a_photo"
            title: Translation.tr("Profile picture")
            subtitle: page.style.avatarPath.length > 0 ? page.style.avatarPath : Translation.tr("~/.face when it exists, otherwise your initial")
            onClicked: pickAvatarProc.running = true
            MaterialSymbol {
                text: "chevron_right"
                iconSize: 24
                color: Appearance.colors.colOnSurfaceVariant
            }
        }
        SegmentedRow {
            visible: page.style.avatarPath.length > 0
            icon: "restart_alt"
            title: Translation.tr("Use the default picture")
            onClicked: Config.options.appearance.settingsStyle.avatarPath = ""
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        spacing: 8
        MaterialSymbol {
            Layout.alignment: Qt.AlignTop
            text: "info"
            iconSize: 20
            color: Appearance.colors.colOnSurfaceVariant
        }
        StyledText {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnSurfaceVariant
            font.pixelSize: Appearance.typescale.bodyMedium.size
            text: Translation.tr("More ways to tune the Settings style:\n1. A long press on the wallpaper header of the home list blurs or unblurs it.\n2. The text inside the header is the name of your device.\n3. The picture next to the search bar opens this page, where you set the name used in the greetings and the picture.")
        }
    }
}
