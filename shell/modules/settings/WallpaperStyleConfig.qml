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
 * "Wallpaper & style", the desktop adaptation of Android's picker: the Lock screen and Desktop
 * previews side by side (the selected one in full color, the other dimmed), and under them the
 * option cards of the selected side in the phone's order. Everything opens another page; nothing
 * is changed here. II_WPSTYLE_SIDE=lock opens on the lock screen (headless screenshots).
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openLabel(string name, string label)

    property string side: (Quickshell.env("II_WPSTYLE_SIDE") ?? "") === "lock" ? "lock" : "desktop"
    readonly property bool lockSide: side === "lock"
    readonly property var background: Config.options.background
    readonly property string wallpaperPath: /\.(mp4|webm|mkv|avi|mov)$/i.test(background.wallpaperPath) ? background.thumbnailPath : background.wallpaperPath
    readonly property string wallpaperName: {
        const path = background.wallpaperPath ?? "";
        return path.length > 0 ? path.slice(path.lastIndexOf("/") + 1) : Translation.tr("None");
    }
    readonly property var livePalette: [Appearance.colors.colPrimary, Appearance.colors.colPrimary, Appearance.colors.colSecondary, Appearance.colors.colTertiary]
    readonly property var lockWidgets: Config.options.lock.widgets
    readonly property int lockWidgetCount: [lockWidgets.weather, lockWidgets.battery, lockWidgets.media, lockWidgets.agenda].filter(on => on).length

    function onOff(value) {
        return value ? Translation.tr("On") : Translation.tr("Off");
    }
    function effectName(id) {
        const names = { auto: Translation.tr("Follows the weather"), rain: Translation.tr("Rain"), snow: Translation.tr("Snow"), fog: Translation.tr("Fog"), clear: Translation.tr("Clear"), storm: Translation.tr("Storm") };
        return names[id] ?? id;
    }

    // One of the two previews: a label over a card; the card of the other side is dimmed
    component PreviewSlot: ColumnLayout {
        id: slot
        required property string kind
        required property string label
        readonly property bool active: page.side === kind
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        spacing: 12

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: slot.label
            font.pixelSize: Appearance.typescale.titleSmall.size
            font.weight: slot.active ? Font.DemiBold : Font.Normal
            color: Appearance.colors.colOnSurface
            opacity: slot.active ? 1 : 0.4
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }
        }
        // Built after the first frame: the clocks are the slowest part of the page
        Loader {
            id: cardLoader
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(width * 9 / 16)
            asynchronous: true
            opacity: slot.active ? 1 : 0.4
            Behavior on opacity {
                NumberAnimation { duration: 200 }
            }
            sourceComponent: StylePreviewCard {
                kind: slot.kind
                wallpaperPath: page.wallpaperPath
                // The selected card gets the primary outline of the phone's selected preview
                Rectangle {
                    anchors.fill: parent
                    radius: Appearance.shape.large
                    color: "transparent"
                    border.width: slot.active ? 2 : 0
                    border.color: Appearance.colors.colPrimary
                }
            }
            Rectangle {
                anchors.fill: parent
                z: -1
                radius: Appearance.shape.large
                color: Appearance.colors.colSecondaryContainer
                visible: cardLoader.status !== Loader.Ready
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: page.side = slot.kind
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.topMargin: 4
        spacing: 16
        PreviewSlot {
            kind: "lock"
            label: Translation.tr("Lock screen")
        }
        PreviewSlot {
            kind: "desktop"
            label: Translation.tr("Desktop")
        }
    }

    // Desktop options
    ContentSection {
        visible: !page.lockSide

        SegmentedRow {
            icon: "wallpaper"
            title: Translation.tr("Wallpaper")
            subtitle: page.wallpaperName
            onClicked: page.openPage("WallpaperPickerConfig")
            ClippingRectangle {
                implicitWidth: 72
                implicitHeight: 44
                radius: Appearance.shape.small
                color: Appearance.colors.colSecondaryContainer
                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize.width: 640
                    source: page.wallpaperPath.length > 0 ? `file://${page.wallpaperPath}` : ""
                }
            }
        }
        SegmentedRow {
            icon: "palette"
            title: Translation.tr("Colors")
            subtitle: (Config.options.appearance.palette.accentColor ?? "").length > 0 ? Translation.tr("Basic color") : Translation.tr("From your wallpaper")
            onClicked: page.openPage("ColorsConfig")
            ColorSwatch {
                cell: 44
                enabled: false
                colors: page.livePalette
            }
        }
        SegmentedRow {
            icon: "schedule"
            title: Translation.tr("Clock")
            subtitle: LockClockStyles.nameOf(page.background.widgets.clock.style)
            onClicked: page.openPage("DesktopClockStyleConfig")
        }
        SegmentedRow {
            icon: "animation"
            title: Translation.tr("Animated wallpaper")
            subtitle: page.onOff(page.background.animatedLayers.enable)
            onClicked: page.openLabel("BackgroundConfig", "Animated wallpaper")
        }
        SegmentedRow {
            icon: "widgets"
            title: Translation.tr("Desktop widgets")
            subtitle: Translation.tr("Clock and other widgets on the wallpaper")
            onClicked: page.openPage("BackgroundConfig")
        }
    }

    // Lock screen options
    ContentSection {
        visible: page.lockSide

        SegmentedRow {
            icon: "schedule"
            title: Translation.tr("Clock")
            subtitle: LockClockStyles.nameOf(page.background.widgets.clock.styleLocked)
            onClicked: page.openPage("LockClockStyleConfig")
        }
        SegmentedRow {
            icon: "widgets"
            title: Translation.tr("Widgets")
            subtitle: page.lockWidgetCount > 0 ? Translation.tr("%1 shown under the clock").arg(page.lockWidgetCount) : Translation.tr("None")
            onClicked: page.openLabel("LockScreenConfig", "Widgets")
        }
        SegmentedRow {
            icon: "partly_cloudy_day"
            title: Translation.tr("Weather effects")
            subtitle: Config.options.lock.weatherFx.enable ? page.effectName(Config.options.lock.weatherFx.effect) : Translation.tr("Off")
            onClicked: page.openLabel("LockScreenConfig", "Weather effects")
        }
        SegmentedRow {
            icon: "layers"
            title: Translation.tr("Depth effect")
            subtitle: page.onOff(Config.options.lock.depth.enable)
            onClicked: page.openLabel("LockScreenConfig", "Depth effect")
        }
        SegmentedRow {
            icon: "lock"
            title: Translation.tr("More lock screen settings")
            subtitle: Translation.tr("Appearance, behavior and security")
            onClicked: page.openPage("LockScreenConfig")
        }
    }

    ContentSection {
        SegmentedRow {
            icon: "format_paint"
            title: Translation.tr("Themes")
            subtitle: Translation.tr("Theme store, Settings style, fonts")
            onClicked: page.openPage("ThemesConfig")
        }
        SegmentedRow {
            icon: "tune"
            title: Translation.tr("Shell quick options")
            subtitle: Translation.tr("Bar position, bar style, screen corners")
            onClicked: page.openPage("QuickConfig")
        }
    }
}
