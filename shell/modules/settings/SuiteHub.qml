import QtQuick
import QtQuick.Effects
import QtQuick.Window
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Infinity Suite: the personalization hub, as a bento grid of tiles
 * (colors, wallpaper, lock screen, bar, interface, ...). Each tile opens a settings page.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openLabel(string name, string label)

    readonly property real gap: 12
    readonly property string wallpaperSource: (Config.options.background.wallpaperPath ?? "").length > 0
        ? `file://${FileUtils.trimFileProtocol(Config.options.background.wallpaperPath)}` : ""
    readonly property color accentLight: Appearance.m3colors.m3primaryFixed
    readonly property var style: Config.options?.appearance?.settingsStyle
    readonly property bool motion: style?.motion ?? true
    readonly property bool blurred: style?.headerBlur ?? false

    // A rounded card that opens a page
    component Tile: Rectangle {
        id: tile
        property string target: ""
        property string targetLabel: "" // open the page scrolled to the row with this label
        property bool interactive: target.length > 0
        default property alias content: tileContent.data
        readonly property alias hovered: tileMouse.containsMouse
        readonly property alias pressed: tileMouse.pressed
        signal clicked()

        Layout.fillWidth: true
        radius: tileMouse.pressed ? Appearance.shape.extraLargeIncreased + 8 : Appearance.shape.extraLargeIncreased
        color: tileMouse.pressed ? Appearance.colors.colSettingsCardActive
            : (tileMouse.containsMouse && tile.interactive) ? Appearance.colors.colSettingsCardHover
            : Appearance.colors.colSettingsCard
        Behavior on color {
            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
        }
        Behavior on radius {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }

        MouseArea {
            id: tileMouse
            anchors.fill: parent
            enabled: tile.interactive
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                tile.clicked();
                if (tile.target.length === 0) return;
                if (tile.targetLabel.length > 0) page.openLabel(tile.target, tile.targetLabel);
                else page.openPage(tile.target);
            }
        }
        Item {
            id: tileContent
            anchors.fill: parent
        }
    }

    component TileLabel: StyledText {
        font.pixelSize: Appearance.typescale.titleMedium.size
        font.variableAxes: ({ "wght": 540, "wdth": 100 })
        color: Appearance.colors.colOnSurfaceVariant
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
    }

    // Small tile: outline icon over a label
    component IconTile: Tile {
        id: iconTile
        property string icon: ""
        property string label: ""
        implicitHeight: 116
        ColumnLayout {
            anchors.centerIn: parent
            width: parent.width - 16
            spacing: 10
            MaterialSymbol {
                Layout.alignment: Qt.AlignHCenter
                text: iconTile.icon
                iconSize: 30
                fill: 0
                color: Appearance.colors.colOnSurfaceVariant
            }
            TileLabel {
                Layout.fillWidth: true
                text: iconTile.label
                font.pixelSize: Appearance.typescale.labelLarge.size
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: page.gap

        // Colors + wallpaper/theme on the left, the lock screen preview on the right
        RowLayout {
            Layout.fillWidth: true
            spacing: page.gap

            ColumnLayout {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                spacing: page.gap

                Tile { // Colors
                    target: "ColorsConfig"
                    implicitHeight: 120
                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 12
                        TileLabel {
                            Layout.alignment: Qt.AlignHCenter
                            text: Translation.tr("Colors")
                        }
                        Row {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: -20
                            Repeater {
                                model: [
                                    Appearance.m3colors.m3primaryFixed,
                                    Appearance.m3colors.m3primaryFixedDim,
                                    ColorUtils.mix(Appearance.m3colors.m3primaryFixedDim, Appearance.m3colors.m3onPrimaryFixedVariant, 0.45),
                                    Appearance.m3colors.m3onPrimaryFixedVariant
                                ]
                                delegate: Rectangle {
                                    required property var modelData
                                    width: 40
                                    height: 40
                                    radius: Appearance.shape.full
                                    color: modelData
                                }
                            }
                        }
                    }
                }

                Tile { // Background picture + theme shortcuts
                    interactive: false
                    implicitHeight: 226

                    ColumnLayout {
                        anchors {
                            fill: parent
                            margins: 14
                        }
                        spacing: 10

                        ClippingRectangle {
                            id: wallpaperCard
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Appearance.shape.largeIncreased
                            color: Appearance.colors.colSecondaryContainer

                            // The wallpaper drifts slowly around under the label (one loop a minute), as on the phone
                            Image {
                                id: driftingWallpaper
                                property real phase: 0
                                readonly property real cover: Math.max(wallpaperCard.width / Math.max(1, implicitWidth), wallpaperCard.height / Math.max(1, implicitHeight))
                                readonly property real zoom: cover * (page.motion ? 1.5 : 1)
                                readonly property real maxDx: Math.max(0, (width - wallpaperCard.width) / 2)
                                readonly property real maxDy: Math.max(0, (height - wallpaperCard.height) / 2)
                                width: implicitWidth * zoom
                                height: implicitHeight * zoom
                                x: (wallpaperCard.width - width) / 2 + maxDx * Math.sin(2 * Math.PI * phase)
                                y: (wallpaperCard.height - height) / 2 + maxDy * Math.cos(2 * Math.PI * phase)
                                asynchronous: true
                                sourceSize: Qt.size(1100, 0)
                                source: page.wallpaperSource
                                NumberAnimation on phase {
                                    from: 0
                                    to: 1
                                    duration: 60000
                                    loops: Animation.Infinite
                                    // Only while it can be seen: no repaints for a hidden or unfocused window
                                    running: page.motion && page.visible && page.Window.active
                                }
                            }
                            Rectangle {
                                anchors.fill: parent
                                color: ColorUtils.transparentize("#000000", wallpaperMouse.containsMouse ? 0.92 : 0.82)
                            }
                            StyledText {
                                anchors.centerIn: parent
                                text: Translation.tr("Wallpapers")
                                font.pixelSize: Appearance.typescale.titleMedium.size
                                font.variableAxes: ({ "wght": 620, "wdth": 100 })
                                color: page.accentLight
                            }
                            MouseArea {
                                id: wallpaperMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.openPage("WallpaperPickerConfig")
                            }
                        }

                        Rectangle { // Themes; the two chips are shortcuts: dark/light and fonts
                            Layout.fillWidth: true
                            implicitHeight: 84
                            radius: Appearance.shape.largeIncreased
                            color: themesMouse.containsMouse ? ColorUtils.transparentize(Appearance.colors.colOnSurface, 0.94) : "transparent"
                            border.width: 2
                            border.color: Appearance.colors.colOutlineVariant
                            Behavior on color {
                                animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                            }
                            MouseArea {
                                id: themesMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: page.openPage("ThemesConfig")
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 4
                                TileLabel {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: Translation.tr("Themes")
                                    font.pixelSize: Appearance.typescale.labelLarge.size
                                }
                                RowLayout {
                                    Layout.alignment: Qt.AlignHCenter
                                    spacing: 10

                                    RippleButton { // Dark <-> light
                                        implicitWidth: 64
                                        implicitHeight: 44
                                        buttonRadius: Appearance.shape.large
                                        colBackground: Appearance.m3colors.m3primaryFixedDim
                                        colBackgroundHover: Appearance.m3colors.m3primaryFixedDim
                                        colRipple: Appearance.m3colors.m3primaryFixed
                                        onClicked: Quickshell.execDetached(["bash", "-c", `${Directories.wallpaperSwitchScriptPath} --mode ${Appearance.m3colors.darkmode ? "light" : "dark"} --noswitch`])
                                        contentItem: MaterialSymbol {
                                            anchors.centerIn: parent
                                            horizontalAlignment: Text.AlignHCenter
                                            text: Appearance.m3colors.darkmode ? "dark_mode" : "light_mode"
                                            iconSize: 22
                                            fill: 1
                                            color: Appearance.m3colors.m3onPrimaryFixed
                                        }
                                        StyledToolTip {
                                            text: Appearance.m3colors.darkmode ? Translation.tr("Dark theme\nClick for the light theme") : Translation.tr("Light theme\nClick for the dark theme")
                                        }
                                    }
                                    RippleButton { // Fonts
                                        implicitWidth: 64
                                        implicitHeight: 44
                                        buttonRadius: Appearance.shape.large
                                        colBackground: Appearance.m3colors.m3primaryFixed
                                        colBackgroundHover: Appearance.m3colors.m3primaryFixed
                                        colRipple: Appearance.m3colors.m3primaryFixedDim
                                        onClicked: page.openPage("FontsConfig")
                                        contentItem: StyledText {
                                            anchors.centerIn: parent
                                            horizontalAlignment: Text.AlignHCenter
                                            text: "Aa"
                                            font.pixelSize: Appearance.typescale.titleMedium.size
                                            font.variableAxes: ({ "wght": 620, "wdth": 100 })
                                            color: Appearance.m3colors.m3onPrimaryFixed
                                        }
                                        StyledToolTip {
                                            text: Translation.tr("Fonts")
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Lock screen preview
            Item {
                id: lockTile
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                Layout.fillHeight: true
                scale: lockMouse.pressed ? 0.985 : 1
                Behavior on scale {
                    animation: Appearance.animation.clickBounce.numberAnimation.createObject(this)
                }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: Appearance.shape.extraLargeIncreased
                    color: Appearance.colors.colSecondaryContainer

                    Image {
                        id: lockWallpaper
                        property real blurAmount: page.blurred ? 1 : 0
                        anchors.fill: parent
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(0, 800)
                        source: page.wallpaperSource
                        layer.enabled: blurAmount > 0
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blurMax: 64
                            blur: lockWallpaper.blurAmount
                            autoPaddingEnabled: false
                        }
                        Behavior on blurAmount {
                            NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                        }
                    }
                    Rectangle {
                        anchors.fill: parent
                        color: ColorUtils.transparentize("#000000", lockMouse.containsMouse ? 0.9 : 0.8)
                        Behavior on color {
                            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                        }
                    }
                    StyledText {
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            top: parent.top
                            topMargin: 34
                        }
                        text: Translation.tr("Lockscreen")
                        font.pixelSize: Appearance.typescale.titleMedium.size
                        font.variableAxes: ({ "wght": 620, "wdth": 100 })
                        color: page.accentLight
                    }
                    Column {
                        anchors.centerIn: parent
                        spacing: -18
                        Repeater {
                            model: [
                                Qt.formatTime(DateTime.clock.date, "hh"),
                                Qt.formatTime(DateTime.clock.date, "mm")
                            ]
                            delegate: StyledText {
                                required property string modelData
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData
                                font.family: Appearance.font.family.numbers
                                font.pixelSize: 84
                                font.variableAxes: ({ "wght": 720, "wdth": 100 })
                                color: "#FFFFFF"
                            }
                        }
                    }
                    MaterialSymbol {
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            bottom: parent.bottom
                            bottomMargin: 30
                        }
                        text: "lock"
                        iconSize: 22
                        color: "#FFFFFF"
                    }
                }
                MouseArea {
                    id: lockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    pressAndHoldInterval: 500
                    property bool held: false
                    onPressed: held = false
                    // A long press (or a right click) blurs or unblurs the wallpaper, as on the phone
                    onPressAndHold: {
                        held = true;
                        Config.options.appearance.settingsStyle.headerBlur = !page.blurred;
                    }
                    onClicked: mouse => {
                        if (held) return;
                        if (mouse.button === Qt.RightButton) Config.options.appearance.settingsStyle.headerBlur = !page.blurred;
                        else page.openPage("LockScreenConfig");
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: page.gap
            Tile {
                target: "BarConfig"
                Layout.preferredWidth: 1
                implicitHeight: 90
                TileLabel {
                    anchors.centerIn: parent
                    text: Translation.tr("Statusbar")
                }
            }
            Tile {
                target: "QsPanelConfig"
                Layout.preferredWidth: 1
                implicitHeight: 90
                TileLabel {
                    anchors.centerIn: parent
                    text: Translation.tr("QS Panel")
                }
            }
        }

        Tile { // The phone's "AOD Customizations": here the clock and widgets of the desktop
            target: "BackgroundConfig"
            targetLabel: "Widget: Clock"
            implicitHeight: 96
            TileLabel {
                anchors {
                    left: parent.left
                    right: clockPill.left
                    leftMargin: 16
                    rightMargin: 16
                    verticalCenter: parent.verticalCenter
                }
                text: Translation.tr("Desktop clock & widgets")
            }
            Rectangle {
                id: clockPill
                anchors {
                    right: parent.right
                    rightMargin: 18
                    verticalCenter: parent.verticalCenter
                }
                implicitWidth: Math.max(124, clockText.implicitWidth + 44)
                implicitHeight: 60
                radius: Appearance.shape.largeIncreased
                color: "#000000"
                StyledText {
                    id: clockText
                    anchors.centerIn: parent
                    text: DateTime.time
                    font.family: Appearance.font.family.numbers
                    font.pixelSize: 20
                    font.variableAxes: ({ "wght": 620, "wdth": 100 })
                    color: "#FFFFFF"
                }
            }
        }

        // Two rows of three small tiles, as on the phone (there: Buttons, Power menu, Notification / Navigation, Misc, Team)
        RowLayout {
            Layout.fillWidth: true
            spacing: page.gap
            IconTile {
                target: "ButtonsConfig"
                Layout.preferredWidth: 1
                icon: "keyboard"
                label: Translation.tr("Buttons")
            }
            IconTile { // the phone has "Power menu" here; the desktop's overlays and tools take its place
                target: "ToolsConfig"
                Layout.preferredWidth: 1
                icon: "handyman"
                label: Translation.tr("Tools")
            }
            IconTile {
                target: "NotificationsConfig"
                Layout.preferredWidth: 1
                icon: "notifications"
                label: Translation.tr("Notification")
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: page.gap
            IconTile {
                target: "NavigationConfig"
                Layout.preferredWidth: 1
                icon: "layers"
                label: Translation.tr("Navigation")
            }
            IconTile {
                target: "MiscConfig"
                Layout.preferredWidth: 1
                icon: "join"
                label: Translation.tr("Misc")
            }
            IconTile {
                target: "TeamInfo"
                Layout.preferredWidth: 1
                icon: "all_inclusive"
                label: Translation.tr("Team")
            }
        }
    }
}
