import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.ii.background.widgets.clock
import qs.modules.common.functions

ContentPage {
    id: page
    forceWidth: true

    // Pages can ask the settings window to open another page (by file name)
    signal openPage(string name)
    // Animated wallpaper packs (docs/animated-wallpapers.md), handled by scripts/images/animated-wallpaper.py
    readonly property string packTool: Quickshell.shellPath("scripts/images/animated-wallpaper.py")
    readonly property string packPython: `${FileUtils.trimFileProtocol(Directories.state)}/.venv/bin/python`
    readonly property string builtInStill: Quickshell.shellPath("assets/images/default_wallpaper.png")
    readonly property string currentWallpaper: Config.options.background.wallpaperPath ?? ""
    property var installedPacks: []
    property string packStatus: "" // result of the last add / make / remove
    property bool packBusy: pickPackProc.running || installPackProc.running || pickPictureProc.running || makePackProc.running || removePackProc.running
    readonly property string newPackZip: `${FileUtils.trimFileProtocol(Directories.state)}/user/generated/wallpaper/new-animated-pack.zip`

    Process {
        id: listPacksProc
        running: true
        command: [page.packPython, page.packTool, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.installedPacks = JSON.parse(text);
                } catch (e) {
                    page.installedPacks = [];
                }
            }
        }
    }
    Process {
        id: pickPackProc
        command: ["kdialog", "--title", Translation.tr("Choose an animated wallpaper pack"), "--getopenfilename", FileUtils.trimFileProtocol(Directories.home), "*.zip|" + Translation.tr("Animated wallpaper pack (*.zip)")]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length === 0) return;
                installPackProc.command = [page.packPython, page.packTool, "install", path];
                installPackProc.running = true;
            }
        }
    }
    Process {
        id: installPackProc
        property string errorText: ""
        stdout: StdioCollector {
            id: installOut
        }
        stderr: StdioCollector {
            onStreamFinished: installPackProc.errorText = text.trim()
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                let name = "";
                try {
                    name = JSON.parse(installOut.text).name ?? "";
                } catch (e) {}
                page.packStatus = Translation.tr("Added “%1”. Click it to use it.").arg(name);
                listPacksProc.running = true;
            } else {
                page.packStatus = Translation.tr("Could not add the pack: %1").arg(installPackProc.errorText);
            }
        }
    }
    Process {
        id: pickPictureProc
        command: ["kdialog", "--title", Translation.tr("Choose a flat, layered picture"), "--getopenfilename", FileUtils.trimFileProtocol(Directories.home), "*.png *.webp *.jpg *.jpeg|" + Translation.tr("Pictures")]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (path.length === 0) return;
                const base = path.slice(path.lastIndexOf("/") + 1).replace(/\.[^.]+$/, "");
                page.packStatus = Translation.tr("Splitting the picture into layers…");
                makePackProc.command = [page.packPython, page.packTool, "make", path, "-o", page.newPackZip, "--name", base];
                makePackProc.running = true;
            }
        }
    }
    Process {
        id: makePackProc
        property string errorText: ""
        stderr: StdioCollector {
            onStreamFinished: makePackProc.errorText = text.trim()
        }
        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                installPackProc.command = [page.packPython, page.packTool, "install", page.newPackZip];
                installPackProc.running = true;
            } else {
                page.packStatus = Translation.tr("Could not make a pack from that picture: %1").arg(makePackProc.errorText);
            }
        }
    }
    Process {
        id: removePackProc
        onExited: (exitCode, exitStatus) => {
            page.packStatus = exitCode === 0 ? Translation.tr("Pack removed.") : Translation.tr("Could not remove the pack.");
            listPacksProc.running = true;
        }
    }

    // One pack in the list: thumbnail, name, author; click to use it as the wallpaper
    component PackRow: Item {
        id: packRow
        property string name: ""
        property string detail: ""
        property string still: ""
        property string preview: ""
        property bool removable: false
        property bool current: page.currentWallpaper.length > 0 && page.currentWallpaper === still
        readonly property bool hovered: packMouse.containsMouse
        readonly property bool down: packMouse.pressed
        signal removeRequested()

        Layout.fillWidth: true
        implicitHeight: 84

        MouseArea {
            id: packMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Wallpapers.apply(packRow.still)
        }
        RowLayout {
            anchors {
                fill: parent
                leftMargin: 16
                rightMargin: 12
            }
            spacing: 16
            ClippingRectangle {
                implicitWidth: 104
                implicitHeight: 58
                radius: Appearance.shape.medium
                color: Appearance.colors.colSecondaryContainer
                Image {
                    anchors.fill: parent
                    asynchronous: true
                    fillMode: Image.PreserveAspectCrop
                    sourceSize: Qt.size(208, 0)
                    source: packRow.preview.length > 0 ? `file://${packRow.preview}` : ""
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    Layout.fillWidth: true
                    text: packRow.name
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.typescale.bodyLarge.size
                    color: Appearance.colors.colOnSurface
                }
                StyledText {
                    Layout.fillWidth: true
                    visible: text.length > 0
                    text: packRow.detail
                    elide: Text.ElideRight
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }
            MaterialSymbol {
                visible: packRow.current
                text: "check_circle"
                fill: 1
                iconSize: 24
                color: Appearance.colors.colPrimary
            }
            M3IconButton {
                visible: packRow.removable && !packRow.current
                iconName: "delete"
                size: 40
                variant: "standard"
                onClicked: packRow.removeRequested()
                StyledToolTip {
                    text: Translation.tr("Remove this pack")
                }
            }
        }
    }

    ContentSection {
        icon: "animation"
        title: Translation.tr("Animated wallpaper")

        ConfigSwitch {
            buttonIcon: "animation"
            text: Translation.tr("Animate wallpaper packs")
            checked: Config.options.background.animatedLayers.enable
            onCheckedChanged: {
                Config.options.background.animatedLayers.enable = checked;
            }
            StyledToolTip {
                text: Translation.tr("A wallpaper from an animated pack moves slowly, its shapes drifting like contour lines. Any other picture stays still.")
            }
        }

        PackRow {
            name: "InfinityX Shapes"
            detail: Translation.tr("Built in")
            still: page.builtInStill
            preview: page.builtInStill
            // The shell folder can be reached through more than one path (it is usually a symlink)
            current: page.currentWallpaper.endsWith("/assets/images/default_wallpaper.png")
        }
        Repeater {
            model: page.installedPacks
            delegate: PackRow {
                required property var modelData
                name: modelData.name
                detail: modelData.author.length > 0 ? modelData.author : Translation.tr("Added by you")
                still: modelData.still
                preview: modelData.preview
                removable: true
                onRemoveRequested: {
                    removePackProc.command = [page.packPython, page.packTool, "remove", modelData.id];
                    removePackProc.running = true;
                }
            }
        }

        SegmentedRow {
            icon: "folder_zip"
            title: Translation.tr("Add a pack from a .zip file")
            subtitle: page.packStatus.length > 0 ? page.packStatus : Translation.tr("Animated wallpapers come as small packs")
            interactive: !page.packBusy
            onClicked: pickPackProc.running = true
        }
        SegmentedRow {
            icon: "auto_fix_high"
            title: Translation.tr("Make a pack from a picture")
            subtitle: Translation.tr("Works with flat pictures made of 3 to 7 solid tones")
            interactive: !page.packBusy
            onClicked: pickPictureProc.running = true
        }
        SegmentedRow {
            icon: "menu_book"
            title: Translation.tr("How packs are made")
            subtitle: Translation.tr("The pack format and how to draw one by hand")
            onClicked: Qt.openUrlExternally(`file://${Quickshell.shellPath("docs/animated-wallpapers.md")}`)
            MaterialSymbol {
                text: "open_in_new"
                iconSize: 20
                color: Appearance.colors.colOnSurfaceVariant
            }
        }

        ConfigSpinBox {
            visible: Config.options.background.animatedLayers.enable
            icon: "speed"
            text: Translation.tr("Speed (%)")
            value: Config.options.background.animatedLayers.speed
            from: 10
            to: 300
            stepSize: 10
            onValueChanged: {
                Config.options.background.animatedLayers.speed = value;
            }
        }
        ConfigSpinBox {
            visible: Config.options.background.animatedLayers.enable
            icon: "open_with"
            text: Translation.tr("Movement (%)")
            value: Config.options.background.animatedLayers.amount
            from: 20
            to: 300
            stepSize: 10
            onValueChanged: {
                Config.options.background.animatedLayers.amount = value;
            }
        }
        ConfigSpinBox {
            visible: Config.options.background.animatedLayers.enable
            icon: "movie"
            text: Translation.tr("Frames per second")
            value: Config.options.background.animatedLayers.fps
            from: 10
            to: 60
            stepSize: 5
            onValueChanged: {
                Config.options.background.animatedLayers.fps = value;
            }
        }
        ConfigSwitch {
            visible: Config.options.background.animatedLayers.enable
            buttonIcon: "battery_saver"
            text: Translation.tr("Pause on battery")
            checked: Config.options.background.animatedLayers.pauseOnBattery
            onCheckedChanged: {
                Config.options.background.animatedLayers.pauseOnBattery = checked;
            }
            StyledToolTip {
                text: Translation.tr("Keep the wallpaper still while the laptop is not plugged in")
            }
        }
    }

    ContentSection {
        icon: "sync_alt"
        title: Translation.tr("Parallax")

        ConfigSwitch {
            buttonIcon: "unfold_more_double"
            text: Translation.tr("Vertical")
            checked: Config.options.background.parallax.vertical
            onCheckedChanged: {
                Config.options.background.parallax.vertical = checked;
            }
        }

        ConfigRow {
            uniform: true
            ConfigSwitch {
                buttonIcon: "counter_1"
                text: Translation.tr("Depends on workspace")
                checked: Config.options.background.parallax.enableWorkspace
                onCheckedChanged: {
                    Config.options.background.parallax.enableWorkspace = checked;
                }
            }
            ConfigSwitch {
                buttonIcon: "side_navigation"
                text: Translation.tr("Depends on sidebars")
                checked: Config.options.background.parallax.enableSidebar
                onCheckedChanged: {
                    Config.options.background.parallax.enableSidebar = checked;
                }
            }
        }
        ConfigSpinBox {
            icon: "loupe"
            text: Translation.tr("Preferred wallpaper zoom (%)")
            value: Config.options.background.parallax.workspaceZoom * 100
            from: 10
            to: 200
            stepSize: 1
            onValueChanged: {
                Config.options.background.parallax.workspaceZoom = value / 100;
            }
        }
    }

    ContentSection {
        id: settingsClock
        icon: "clock_loader_40"
        title: Translation.tr("Widget: Clock")

        function stylePresent(styleName) {
            if (!Config.options.background.widgets.clock.showOnlyWhenLocked && Config.options.background.widgets.clock.style === styleName) {
                return true;
            }
            if (Config.options.background.widgets.clock.styleLocked === styleName) {
                return true;
            }
            return false;
        }

        // A new-style clock (LockClockStyle) on the desktop
        readonly property bool customPresent: !Config.options.background.widgets.clock.showOnlyWhenLocked && LockClockStyles.isCustom(Config.options.background.widgets.clock.style)
        readonly property bool digitalPresent: stylePresent("digital")
        readonly property bool cookiePresent: stylePresent("cookie")

        ConfigRow {
            Layout.fillWidth: true

            ConfigSwitch {
                Layout.fillWidth: false
                buttonIcon: "check"
                text: Translation.tr("Enable")
                checked: Config.options.background.widgets.clock.enable
                onCheckedChanged: {
                    Config.options.background.widgets.clock.enable = checked;
                }
            }
            Item {
                Layout.fillWidth: true
            }
            ConfigSelectionArray {
                Layout.fillWidth: false
                title: Translation.tr("Placement")
                currentValue: Config.options.background.widgets.clock.placementStrategy
                onSelected: newValue => {
                    Config.options.background.widgets.clock.placementStrategy = newValue;
                }
                options: [
                    {
                        displayName: Translation.tr("Draggable"),
                        icon: "drag_pan",
                        value: "free"
                    },
                    {
                        displayName: Translation.tr("Least busy"),
                        icon: "category",
                        value: "leastBusy"
                    },
                    {
                        displayName: Translation.tr("Most busy"),
                        icon: "shapes",
                        value: "mostBusy"
                    },
                ]
            }
        }

        ConfigSwitch {
            buttonIcon: "lock_clock"
            text: Translation.tr("Show only when locked")
            checked: Config.options.background.widgets.clock.showOnlyWhenLocked
            onCheckedChanged: {
                Config.options.background.widgets.clock.showOnlyWhenLocked = checked;
            }
        }

        // The style pickers (previews, like Android's clock style) are pages of their own
        SegmentedRow {
            visible: !Config.options.background.widgets.clock.showOnlyWhenLocked
            icon: "schedule"
            title: Translation.tr("Clock style")
            subtitle: LockClockStyles.nameOf(Config.options.background.widgets.clock.style)
            onClicked: page.openPage("DesktopClockStyleConfig")
            MaterialSymbol {
                text: "chevron_right"
                iconSize: 24
                color: Appearance.colors.colOnSurfaceVariant
            }
        }

        SegmentedRow {
            icon: "lock_clock"
            title: Translation.tr("Clock style (locked)")
            subtitle: LockClockStyles.nameOf(Config.options.background.widgets.clock.styleLocked)
            onClicked: page.openPage("LockClockStyleConfig")
            MaterialSymbol {
                text: "chevron_right"
                iconSize: 24
                color: Appearance.colors.colOnSurfaceVariant
            }
        }

        // Options of the new styles on the desktop (the lock screen's are on the Lock screen page)
        ContentSubsection {
            visible: settingsClock.customPresent
            title: Translation.tr("Clock color")
            ConfigSelectionArray {
                currentValue: Config.options.background.widgets.clock.custom.color
                onSelected: newValue => Config.options.background.widgets.clock.custom.color = newValue
                options: [
                    { displayName: Translation.tr("Primary"), icon: "palette", value: "primary" },
                    { displayName: Translation.tr("Secondary"), icon: "palette", value: "secondary" },
                    { displayName: Translation.tr("Tertiary"), icon: "palette", value: "tertiary" },
                    { displayName: Translation.tr("Neutral"), icon: "contrast", value: "neutral" }
                ]
            }
        }

        ConfigSwitch {
            visible: settingsClock.customPresent
            buttonIcon: "format_color_fill"
            text: Translation.tr("Two-tone clock (minutes in the tertiary accent)")
            checked: Config.options.background.widgets.clock.custom.twoTone
            onCheckedChanged: Config.options.background.widgets.clock.custom.twoTone = checked
        }

        ConfigSlider {
            visible: settingsClock.customPresent
            buttonIcon: "format_size"
            text: Translation.tr("Clock size")
            usePercentTooltip: false
            from: 0.5
            to: 2
            value: Config.options.background.widgets.clock.custom.size
            onValueChanged: Config.options.background.widgets.clock.custom.size = value
        }

        ContentSubsection {
            visible: settingsClock.digitalPresent
            title: Translation.tr("Digital clock settings")
            tooltip: Translation.tr("Font width and roundness settings are only available for some fonts like Google Sans Flex")

            ConfigRow {
                uniform: true
                ConfigSwitch {
                    buttonIcon: "vertical_distribute"
                    text: Translation.tr("Vertical")
                    checked: Config.options.background.widgets.clock.digital.vertical
                    onCheckedChanged: {
                        Config.options.background.widgets.clock.digital.vertical = checked;
                    }
                }
                ConfigSwitch {
                    buttonIcon: "animation"
                    text: Translation.tr("Animate time change")
                    checked: Config.options.background.widgets.clock.digital.animateChange
                    onCheckedChanged: {
                        Config.options.background.widgets.clock.digital.animateChange = checked;
                    }
                }
            }

            ConfigRow {
                uniform: true

                ConfigSwitch {
                    buttonIcon: "date_range"
                    text: Translation.tr("Show date")
                    checked: Config.options.background.widgets.clock.digital.showDate
                    onCheckedChanged: {
                        Config.options.background.widgets.clock.digital.showDate = checked;
                    }
                }
                ConfigSwitch {
                    buttonIcon: "activity_zone"
                    text: Translation.tr("Use adaptive alignment")
                    checked: Config.options.background.widgets.clock.digital.adaptiveAlignment
                    onCheckedChanged: {
                        Config.options.background.widgets.clock.digital.adaptiveAlignment = checked;
                    }
                    StyledToolTip {
                        text: Translation.tr("Aligns the date and quote to left, center or right depending on its position on the screen.")
                    }
                }
            }

            ConfigTextField {
                Layout.fillWidth: true
                placeholderText: Translation.tr("Font family")
                text: Config.options.background.widgets.clock.digital.font.family
                wrapMode: TextEdit.Wrap
                onTextChanged: {
                    Config.options.background.widgets.clock.digital.font.family = text;
                }
            }

            ConfigSlider {
                text: Translation.tr("Font weight")
                value: Config.options.background.widgets.clock.digital.font.weight
                usePercentTooltip: false
                buttonIcon: "format_bold"
                from: 1
                to: 1000
                stopIndicatorValues: [350]
                onValueChanged: {
                    Config.options.background.widgets.clock.digital.font.weight = value;
                }
            }

            ConfigSlider {
                text: Translation.tr("Font size")
                value: Config.options.background.widgets.clock.digital.font.size
                usePercentTooltip: false
                buttonIcon: "format_size"
                from: 50
                to: 700
                stopIndicatorValues: [90]
                onValueChanged: {
                    Config.options.background.widgets.clock.digital.font.size = value;
                }
            }

            ConfigSlider {
                text: Translation.tr("Font width")
                value: Config.options.background.widgets.clock.digital.font.width
                usePercentTooltip: false
                buttonIcon: "fit_width"
                from: 25
                to: 125
                stopIndicatorValues: [100]
                onValueChanged: {
                    Config.options.background.widgets.clock.digital.font.width = value;
                }
            }
            ConfigSlider {
                text: Translation.tr("Font roundness")
                value: Config.options.background.widgets.clock.digital.font.roundness
                usePercentTooltip: false
                buttonIcon: "line_curve"
                from: 0
                to: 100
                onValueChanged: {
                    Config.options.background.widgets.clock.digital.font.roundness = value;
                }
            }
        }

        ContentSubsection {
            visible: settingsClock.cookiePresent
            title: Translation.tr("Cookie clock settings")

            ConfigSwitch {
                buttonIcon: "wand_stars"
                text: Translation.tr("Auto styling with Gemini")
                checked: Config.options.background.widgets.clock.cookie.aiStyling
                onCheckedChanged: {
                    Config.options.background.widgets.clock.cookie.aiStyling = checked;
                }
                StyledToolTip {
                    text: Translation.tr("Uses Gemini to categorize the wallpaper then picks a preset based on it.\nYou'll need to set Gemini API key on the left sidebar first.\nImages are downscaled for performance, but just to be safe,\ndo not select wallpapers with sensitive information.")
                }
            }

            ConfigSwitch {
                buttonIcon: "airwave"
                text: Translation.tr("Use old sine wave cookie implementation")
                checked: Config.options.background.widgets.clock.cookie.useSineCookie
                onCheckedChanged: {
                    Config.options.background.widgets.clock.cookie.useSineCookie = checked;
                }
                StyledToolTip {
                    text: Translation.tr("Looks a bit softer and more consistent with different number of sides,\nbut has less impressive morphing")
                }
            }

            ConfigSpinBox {
                icon: "add_triangle"
                text: Translation.tr("Sides")
                value: Config.options.background.widgets.clock.cookie.sides
                from: 0
                to: 40
                stepSize: 1
                onValueChanged: {
                    Config.options.background.widgets.clock.cookie.sides = value;
                }
            }

            ConfigSwitch {
                buttonIcon: "autoplay"
                text: Translation.tr("Constantly rotate")
                checked: Config.options.background.widgets.clock.cookie.constantlyRotate
                onCheckedChanged: {
                    Config.options.background.widgets.clock.cookie.constantlyRotate = checked;
                }
                StyledToolTip {
                    text: Translation.tr("Makes the clock always rotate. This is extremely expensive\n(expect 50% usage on Intel UHD Graphics) and thus impractical.")
                }
            }

            ConfigRow {

                ConfigSwitch {
                    enabled: Config.options.background.widgets.clock.cookie.dialNumberStyle === "dots" || Config.options.background.widgets.clock.cookie.dialNumberStyle === "full"
                    buttonIcon: "brightness_7"
                    text: Translation.tr("Hour marks")
                    checked: Config.options.background.widgets.clock.cookie.hourMarks
                    onEnabledChanged: {
                        checked = Config.options.background.widgets.clock.cookie.hourMarks;
                    }
                    onCheckedChanged: {
                        Config.options.background.widgets.clock.cookie.hourMarks = checked;
                    }
                    StyledToolTip {
                        text: Translation.tr("Can only be turned on using the 'Dots' or 'Full' dial style for aesthetic reasons")
                    }
                }

                ConfigSwitch {
                    enabled: Config.options.background.widgets.clock.cookie.dialNumberStyle !== "numbers"
                    buttonIcon: "timer_10"
                    text: Translation.tr("Digits in the middle")
                    checked: Config.options.background.widgets.clock.cookie.timeIndicators
                    onEnabledChanged: {
                        checked = Config.options.background.widgets.clock.cookie.timeIndicators;
                    }
                    onCheckedChanged: {
                        Config.options.background.widgets.clock.cookie.timeIndicators = checked;
                    }
                    StyledToolTip {
                        text: Translation.tr("Can't be turned on when using 'Numbers' dial style for aesthetic reasons")
                    }
                }
            }
        }

        ContentSubsection {
            visible: settingsClock.cookiePresent
            title: Translation.tr("Dial style")
            ConfigSelectionArray {
                currentValue: Config.options.background.widgets.clock.cookie.dialNumberStyle
                onSelected: newValue => {
                    Config.options.background.widgets.clock.cookie.dialNumberStyle = newValue;
                    if (newValue !== "dots" && newValue !== "full") {
                        Config.options.background.widgets.clock.cookie.hourMarks = false;
                    }
                    if (newValue === "numbers") {
                        Config.options.background.widgets.clock.cookie.timeIndicators = false;
                    }
                }
                options: [
                    {
                        displayName: "",
                        icon: "block",
                        value: "none"
                    },
                    {
                        displayName: Translation.tr("Dots"),
                        icon: "graph_6",
                        value: "dots"
                    },
                    {
                        displayName: Translation.tr("Full"),
                        icon: "history_toggle_off",
                        value: "full"
                    },
                    {
                        displayName: Translation.tr("Numbers"),
                        icon: "counter_1",
                        value: "numbers"
                    }
                ]
            }
        }

        ContentSubsection {
            visible: settingsClock.cookiePresent
            title: Translation.tr("Hour hand")
            ConfigSelectionArray {
                currentValue: Config.options.background.widgets.clock.cookie.hourHandStyle
                onSelected: newValue => {
                    Config.options.background.widgets.clock.cookie.hourHandStyle = newValue;
                }
                options: [
                    {
                        displayName: "",
                        icon: "block",
                        value: "hide"
                    },
                    {
                        displayName: Translation.tr("Classic"),
                        icon: "radio",
                        value: "classic"
                    },
                    {
                        displayName: Translation.tr("Hollow"),
                        icon: "circle",
                        value: "hollow"
                    },
                    {
                        displayName: Translation.tr("Fill"),
                        icon: "eraser_size_5",
                        value: "fill"
                    },
                ]
            }
        }

        ContentSubsection {
            visible: settingsClock.cookiePresent
            title: Translation.tr("Minute hand")

            ConfigSelectionArray {
                currentValue: Config.options.background.widgets.clock.cookie.minuteHandStyle
                onSelected: newValue => {
                    Config.options.background.widgets.clock.cookie.minuteHandStyle = newValue;
                }
                options: [
                    {
                        displayName: "",
                        icon: "block",
                        value: "hide"
                    },
                    {
                        displayName: Translation.tr("Classic"),
                        icon: "radio",
                        value: "classic"
                    },
                    {
                        displayName: Translation.tr("Thin"),
                        icon: "line_end",
                        value: "thin"
                    },
                    {
                        displayName: Translation.tr("Medium"),
                        icon: "eraser_size_2",
                        value: "medium"
                    },
                    {
                        displayName: Translation.tr("Bold"),
                        icon: "eraser_size_4",
                        value: "bold"
                    },
                ]
            }
        }

        ContentSubsection {
            visible: settingsClock.cookiePresent
            title: Translation.tr("Second hand")

            ConfigSelectionArray {
                currentValue: Config.options.background.widgets.clock.cookie.secondHandStyle
                onSelected: newValue => {
                    Config.options.background.widgets.clock.cookie.secondHandStyle = newValue;
                }
                options: [
                    {
                        displayName: "",
                        icon: "block",
                        value: "hide"
                    },
                    {
                        displayName: Translation.tr("Classic"),
                        icon: "radio",
                        value: "classic"
                    },
                    {
                        displayName: Translation.tr("Line"),
                        icon: "line_end",
                        value: "line"
                    },
                    {
                        displayName: Translation.tr("Dot"),
                        icon: "adjust",
                        value: "dot"
                    },
                ]
            }
        }

        ContentSubsection {
            visible: settingsClock.cookiePresent
            title: Translation.tr("Date style")

            ConfigSelectionArray {
                currentValue: Config.options.background.widgets.clock.cookie.dateStyle
                onSelected: newValue => {
                    Config.options.background.widgets.clock.cookie.dateStyle = newValue;
                }
                options: [
                    {
                        displayName: "",
                        icon: "block",
                        value: "hide"
                    },
                    {
                        displayName: Translation.tr("Bubble"),
                        icon: "bubble_chart",
                        value: "bubble"
                    },
                    {
                        displayName: Translation.tr("Border"),
                        icon: "rotate_right",
                        value: "border"
                    },
                    {
                        displayName: Translation.tr("Rect"),
                        icon: "rectangle",
                        value: "rect"
                    }
                ]
            }
        }

        ContentSubsection {
            title: Translation.tr("Quote")

            ConfigSwitch {
                buttonIcon: "check"
                text: Translation.tr("Enable")
                checked: Config.options.background.widgets.clock.quote.enable
                onCheckedChanged: {
                    Config.options.background.widgets.clock.quote.enable = checked;
                }
            }
            ConfigTextField {
                Layout.fillWidth: true
                placeholderText: Translation.tr("Quote")
                text: Config.options.background.widgets.clock.quote.text
                wrapMode: TextEdit.Wrap
                onTextChanged: {
                    Config.options.background.widgets.clock.quote.text = text;
                }
            }
        }
    }

    ContentSection {
        icon: "weather_mix"
        title: Translation.tr("Widget: Weather")

        ConfigRow {
            Layout.fillWidth: true

            ConfigSwitch {
                Layout.fillWidth: false
                buttonIcon: "check"
                text: Translation.tr("Enable")
                checked: Config.options.background.widgets.weather.enable
                onCheckedChanged: {
                    Config.options.background.widgets.weather.enable = checked;
                }
            }
            Item {
                Layout.fillWidth: true
            }
            ConfigSelectionArray {
                Layout.fillWidth: false
                title: Translation.tr("Placement")
                currentValue: Config.options.background.widgets.weather.placementStrategy
                onSelected: newValue => {
                    Config.options.background.widgets.weather.placementStrategy = newValue;
                }
                options: [
                    {
                        displayName: Translation.tr("Draggable"),
                        icon: "drag_pan",
                        value: "free"
                    },
                    {
                        displayName: Translation.tr("Least busy"),
                        icon: "category",
                        value: "leastBusy"
                    },
                    {
                        displayName: Translation.tr("Most busy"),
                        icon: "shapes",
                        value: "mostBusy"
                    },
                ]
            }
        }
    }
}
