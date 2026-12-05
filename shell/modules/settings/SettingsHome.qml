import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

/**
 * Settings home in the Infinity X style: a greeting, the search pill with the user avatar,
 * a device banner and the categories as segmented groups with vivid badges.
 * In the two-pane layout it stays on the left and marks the open category.
 */
Item {
    id: root
    property var pages: []
    property int currentIndex: -1
    property bool showSelection: true
    property real sidePadding: 20
    signal selected(int index)
    signal searchChosen(var entry)
    signal deviceClicked()
    readonly property bool searchActive: searchBar.showingResults

    // Who and what: read once
    property string fullName: ""
    property string deviceName: ""
    Process {
        running: true
        environment: ({ "LC_ALL": "C" })
        command: ["bash", "-c", "printf 'name=%s\\n' \"$(getent passwd \"$USER\" | cut -d: -f5 | cut -d, -f1)\"; printf 'family=%s\\n' \"$(cat /sys/class/dmi/id/product_family 2>/dev/null)\"; printf 'product=%s\\n' \"$(cat /sys/class/dmi/id/product_name 2>/dev/null)\"; printf 'host=%s\\n' \"$(cat /etc/hostname 2>/dev/null || uname -n)\""]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = {};
                text.split("\n").forEach(l => {
                    const i = l.indexOf("=");
                    if (i > 0) d[l.slice(0, i)] = l.slice(i + 1).trim();
                });
                root.fullName = d.name ?? "";
                // Prefer the marketing name; some vendors only fill a model code or a placeholder
                const usable = s => s && s.length > 0 && !/^(default string|to be filled|system product name|none)/i.test(s);
                root.deviceName = usable(d.family) ? d.family : usable(d.product) ? d.product : (d.host ?? "");
            }
        }
    }

    readonly property string nameOverride: (Config.options?.appearance?.settingsStyle?.displayName ?? "").trim()
    readonly property string displayName: nameOverride.length > 0 ? nameOverride : fullName.length > 0 ? fullName : SystemInfo.username
    readonly property string avatarPath: Config.options?.appearance?.settingsStyle?.avatarPath ?? ""
    readonly property string avatarSource: `file://${avatarPath.length > 0 ? FileUtils.trimFileProtocol(avatarPath) : FileUtils.trimFileProtocol(Directories.home) + "/.face"}`
    readonly property var style: Config.options?.appearance?.settingsStyle
    readonly property bool motion: style?.motion ?? true
    readonly property bool showGreetings: style?.greetings ?? true

    // Time-based greetings of Infinity X Settings: a greeting with the user's name and a second
    // line, both picked at random from the lists of the current part of the day
    readonly property int hour: DateTime.clock.date.getHours()
    readonly property string dayPart: {
        if (hour >= 5 && hour <= 10) return "morning";
        if (hour >= 11 && hour <= 15) return "day";
        if (hour >= 16 && hour <= 17) return "afternoon";
        if (hour >= 18 && hour <= 20) return "evening";
        if (hour >= 21 || hour === 0) return "night";
        return "midnight";
    }
    readonly property var hellos: [Translation.tr("Hey"), Translation.tr("Hello"), Translation.tr("Greetings"), Translation.tr("Good day"), Translation.tr("Welcome"), Translation.tr("What's up")]
    readonly property var greetingSets: ({
        "morning": {
            hello: [Translation.tr("Good morning"), Translation.tr("Good day")],
            line: [Translation.tr("Start your day positively!"), Translation.tr("The Sun is up!"), Translation.tr("A nice morning"), Translation.tr("Another day to live!"), Translation.tr("A new day")]
        },
        "day": {
            hello: root.hellos,
            line: [Translation.tr("Try to find some easter eggs!"), Translation.tr("Be Infinite!"), Translation.tr("Have you explored the Infinity?"), Translation.tr("Enjoy your day!")]
        },
        "afternoon": {
            hello: [Translation.tr("Good afternoon")],
            line: [Translation.tr("Live your life!"), Translation.tr("Enjoy the sunset"), Translation.tr("Welcome home"), Translation.tr("Enjoy the day!"), Translation.tr("Welcome back")]
        },
        "evening": {
            hello: [Translation.tr("Good evening")],
            line: [Translation.tr("The night is coming!"), Translation.tr("Time for dinner!")]
        },
        "night": {
            hello: [Translation.tr("Good night")],
            line: [Translation.tr("Sweet dreams!"), Translation.tr("Time to sleep now!"), Translation.tr("Sleep tight!")]
        },
        "midnight": {
            hello: root.hellos,
            line: [Translation.tr("Enjoy the silence"), Translation.tr("Infinite Love!"), Translation.tr("Get some sleep"), Translation.tr("Take rest"), Translation.tr("Sleeping late?")]
        }
    })
    // One draw per start (and per part of the day), like the phone picks when Settings opens
    property real helloDraw: Math.random()
    property real lineDraw: Math.random()
    property real searchDraw: Math.random()
    onDayPartChanged: {
        helloDraw = Math.random();
        lineDraw = Math.random();
    }
    function pick(list, draw) {
        return list[Math.min(list.length - 1, Math.floor(draw * list.length))];
    }
    readonly property string greeting: showGreetings
        ? `${pick(greetingSets[dayPart].hello, helloDraw)} ${displayName},`
        : Translation.tr("Settings")
    readonly property string greetingLine: showGreetings ? pick(greetingSets[dayPart].line, lineDraw) : ""
    readonly property string searchPlaceholder: pick([
        Translation.tr("Searching for something?"), Translation.tr("Find and you shall see"), Translation.tr("Seek and you shall find"),
        Translation.tr("Search Infinite"), Translation.tr("Search settings")
    ], searchDraw)

    // Rows fade in one after another when the list first shows (500 ms each, a short step apart)
    property bool entered: !motion
    Component.onCompleted: entered = true
    readonly property int entranceStep: 45
    signal avatarClicked()

    // Home rows grouped by their `group` number, keeping the order of `pages`
    readonly property var groups: {
        const result = [];
        const byGroup = {};
        let order = 0;
        for (let i = 0; i < pages.length; i++) {
            const p = pages[i];
            if (p.suite) continue; // reached from the Infinity Suite hub
            const key = p.group ?? 0;
            if (byGroup[key] === undefined) {
                byGroup[key] = result.length;
                result.push([]);
            }
            result[byGroup[key]].push({ index: i, page: p, order: order++ });
        }
        return result;
    }

    StyledFlickable {
        id: flickable
        anchors.fill: parent
        clip: true
        springOverscroll: root.motion
        contentHeight: column.implicitHeight + 40

        ColumnLayout {
            id: column
            x: root.sidePadding
            width: flickable.width - root.sidePadding * 2
            spacing: 0

            Item { implicitHeight: 36 }

            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                text: root.greeting
                wrapMode: Text.Wrap
                lineHeight: 1.05
                font.family: Appearance.font.family.title
                font.pixelSize: 34
                font.variableAxes: ({ "wght": 700, "wdth": 100 })
                // The accent tone Infinity X uses for the greeting: light on dark, dark on light
                color: Appearance.m3colors.darkmode ? Appearance.m3colors.m3primaryFixed : Appearance.m3colors.m3onPrimaryFixedVariant
                opacity: root.entered ? 1 : 0
                Behavior on opacity {
                    NumberAnimation { duration: 500; easing.type: Easing.OutQuad }
                }
            }
            StyledText {
                Layout.fillWidth: true
                Layout.leftMargin: 8
                Layout.rightMargin: 8
                Layout.topMargin: 6
                visible: text.length > 0
                text: root.greetingLine
                wrapMode: Text.Wrap
                font.family: Appearance.font.family.title
                font.pixelSize: 22
                font.variableAxes: ({ "wght": 500, "wdth": 100 })
                color: Appearance.colors.colOnSurface
                opacity: root.entered ? 1 : 0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: root.entranceStep }
                        NumberAnimation { duration: 500; easing.type: Easing.OutQuad }
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 22
                z: 10 // the results dropdown overlaps the rows below
                spacing: 10
                opacity: root.entered ? 1 : 0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: root.entranceStep * 2 }
                        NumberAnimation { duration: 500; easing.type: Easing.OutQuad }
                    }
                }

                SettingsSearchBar {
                    id: searchBar
                    Layout.fillWidth: true
                    pages: root.pages
                    placeholder: root.searchPlaceholder
                    onResultChosen: entry => root.searchChosen(entry)
                }

                // Avatar: the chosen picture or ~/.face when it exists, otherwise the initial
                Rectangle {
                    id: avatar
                    implicitWidth: Appearance.sizes.searchBarHeight
                    implicitHeight: Appearance.sizes.searchBarHeight
                    radius: Appearance.shape.full
                    color: Appearance.colors.colPrimary
                    scale: avatarMouse.pressed ? 0.92 : 1
                    Behavior on scale {
                        animation: Appearance.animation.clickBounce.numberAnimation.createObject(this)
                    }

                    StyledText {
                        anchors.centerIn: parent
                        visible: avatarImage.status !== Image.Ready
                        text: root.displayName.length > 0 ? root.displayName[0].toUpperCase() : "?"
                        font.pixelSize: Appearance.typescale.headlineSmall.size
                        color: Appearance.m3colors.m3onPrimary
                    }
                    ClippingRectangle {
                        anchors.fill: parent
                        radius: Appearance.shape.full
                        color: "transparent"
                        visible: avatarImage.status === Image.Ready
                        Image {
                            id: avatarImage
                            anchors.fill: parent
                            asynchronous: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(112, 112)
                            source: root.avatarSource
                        }
                    }
                    MouseArea {
                        id: avatarMouse
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.avatarClicked()
                    }
                }
            }

            // Device banner: the wallpaper in a rounded card, with the device name.
            // A long press blurs or unblurs the wallpaper, as on the phone.
            Rectangle {
                id: banner
                Layout.fillWidth: true
                Layout.topMargin: 8 + 6
                visible: root.style?.header ?? true
                implicitHeight: 80
                radius: Appearance.shape.extraLarge
                color: Appearance.colors.colOnSurface // shows as the 3 px outline
                scale: bannerMouse.pressed ? 0.985 : 1
                Behavior on scale {
                    animation: Appearance.animation.clickBounce.numberAnimation.createObject(this)
                }
                opacity: root.entered ? 1 : 0
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: root.entranceStep * 3 }
                        NumberAnimation { duration: 500; easing.type: Easing.OutQuad }
                    }
                }

                ClippingRectangle {
                    anchors {
                        fill: parent
                        margins: 3
                    }
                    radius: banner.radius - 3
                    color: Appearance.colors.colSecondaryContainer

                    Image {
                        id: bannerImage
                        anchors.fill: parent
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(900, 0)
                        source: (Config.options.background.wallpaperPath ?? "").length > 0 ? `file://${FileUtils.trimFileProtocol(Config.options.background.wallpaperPath)}` : ""
                        layer.enabled: banner.blurAmount > 0
                        layer.effect: MultiEffect {
                            blurEnabled: true
                            blurMax: 64
                            blur: banner.blurAmount
                            autoPaddingEnabled: false
                        }
                    }
                    Rectangle { // keeps the name readable on bright wallpapers
                        anchors.fill: parent
                        color: ColorUtils.transparentize("#000000", bannerMouse.containsMouse ? 0.9 : 0.8)
                        Behavior on color {
                            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                        }
                    }
                    StyledText {
                        anchors.centerIn: parent
                        width: parent.width - 48
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: root.deviceName
                        font.family: Appearance.font.family.title
                        font.pixelSize: 24
                        font.variableAxes: ({ "wght": 620, "wdth": 100 })
                        color: "#FFFFFF"
                    }
                }
                property real blurAmount: (root.style?.headerBlur ?? false) ? 1 : 0
                Behavior on blurAmount {
                    NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
                }
                MouseArea {
                    id: bannerMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    pressAndHoldInterval: 500
                    property bool held: false
                    onPressed: held = false
                    onPressAndHold: {
                        held = true;
                        Config.options.appearance.settingsStyle.headerBlur = !Config.options.appearance.settingsStyle.headerBlur;
                    }
                    onClicked: mouse => {
                        if (held) return;
                        if (mouse.button === Qt.RightButton) Config.options.appearance.settingsStyle.headerBlur = !Config.options.appearance.settingsStyle.headerBlur;
                        else root.deviceClicked();
                    }
                }
            }

            // Categories: 2 px between the rows of a group, 16 px between groups
            Repeater {
                model: root.groups
                delegate: ColumnLayout {
                    id: group
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Layout.topMargin: 16
                    spacing: 2

                    Repeater {
                        model: group.modelData
                        delegate: Item {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property var page: modelData.page
                            readonly property bool first: index === 0
                            readonly property bool last: index === group.modelData.length - 1
                            readonly property bool selected: root.showSelection && root.currentIndex === modelData.index
                            readonly property real outerRadius: Appearance.shape.extraLarge
                            readonly property real innerRadius: 4
                            readonly property real pressedRadius: Appearance.shape.extraLargeIncreased

                            Layout.fillWidth: true
                            implicitHeight: Math.max(72, rowLayout.implicitHeight + 32)
                            opacity: root.entered ? 1 : 0
                            Behavior on opacity {
                                SequentialAnimation {
                                    PauseAnimation { duration: root.entranceStep * (4 + row.modelData.order) }
                                    NumberAnimation { duration: 500; easing.type: Easing.OutQuad }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                topLeftRadius: rowMouse.pressed ? row.pressedRadius : row.first ? row.outerRadius : row.innerRadius
                                topRightRadius: topLeftRadius
                                bottomLeftRadius: rowMouse.pressed ? row.pressedRadius : row.last ? row.outerRadius : row.innerRadius
                                bottomRightRadius: bottomLeftRadius
                                color: row.selected ? (rowMouse.containsMouse ? Appearance.colors.colSecondaryContainerHover : Appearance.colors.colSecondaryContainer)
                                    : rowMouse.pressed ? Appearance.colors.colSettingsCardActive
                                    : rowMouse.containsMouse ? Appearance.colors.colSettingsCardHover
                                    : Appearance.colors.colSettingsCard
                                Behavior on color {
                                    animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                                }
                                Behavior on topLeftRadius {
                                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                                }
                                Behavior on bottomLeftRadius {
                                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                                }
                            }

                            MouseArea {
                                id: rowMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.selected(row.modelData.index)
                            }

                            RowLayout {
                                id: rowLayout
                                anchors {
                                    left: parent.left
                                    right: parent.right
                                    verticalCenter: parent.verticalCenter
                                    leftMargin: 16
                                    rightMargin: 16
                                }
                                spacing: 12

                                SettingsBadge {
                                    Layout.alignment: Qt.AlignVCenter
                                    // Like the phone, a list narrower than 380 px drops the icons
                                    visible: column.width >= 380 - 2 * 16
                                    key: row.page.key ?? row.page.name
                                    icon: row.page.icon
                                    iconRotation: row.page.iconRotation ?? 0
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0
                                    StyledText {
                                        Layout.fillWidth: true
                                        text: row.page.name
                                        elide: Text.ElideRight
                                        font.pixelSize: 17
                                        font.variableAxes: ({ "wght": row.selected ? 620 : 520, "wdth": 100 })
                                        color: row.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurface
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        visible: text.length > 0
                                        text: row.page.subtitle ?? ""
                                        wrapMode: Text.Wrap
                                        maximumLineCount: 4
                                        elide: Text.ElideRight
                                        font.pixelSize: Appearance.typescale.bodyMedium.size
                                        color: row.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurfaceVariant
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
