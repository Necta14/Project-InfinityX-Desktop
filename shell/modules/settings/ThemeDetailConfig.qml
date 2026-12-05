import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * One theme of the store: previews, who made it, what it changes, and the button for its
 * install state (Download, progress, Apply, Applied, Update, Delete, Restore previous look).
 * Opened with pageArgs { id, source }. Test hook: II_THEMESTORE_SCROLL=<px> scrolls once the plan is in.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal goBack()

    readonly property string themeId: pageArgs.id ?? ""
    readonly property var catalogRecord: ThemeStore.catalogTheme(themeId)
    readonly property var installedRecord: ThemeStore.installedTheme(themeId)
    readonly property var theme: catalogRecord ?? installedRecord ?? ({ id: themeId, name: themeId, previews: [], tags: [] })
    readonly property string installState: ThemeStore.stateOf(themeId)
    readonly property bool installed: installedRecord !== null || ["installed", "applied", "update"].indexOf(installState) >= 0
    readonly property var plan: ThemeStore.planFor === themeId ? ThemeStore.pendingPlan : null
    pageTitle: theme.name

    readonly property var groupInfo: ({
        wallpaper: { icon: "wallpaper", title: Translation.tr("Wallpaper") },
        colors: { icon: "palette", title: Translation.tr("Colors") },
        fonts: { icon: "match_case", title: Translation.tr("Fonts") },
        bar: { icon: "web_asset", title: Translation.tr("Status bar") },
        desktopClock: { icon: "schedule", title: Translation.tr("Desktop clock") },
        lockScreen: { icon: "lock_clock", title: Translation.tr("Lock screen") },
        quickSettings: { icon: "toggle_on", title: Translation.tr("Quick settings") },
        icons: { icon: "apps", title: Translation.tr("App icons") },
        settingsApp: { icon: "settings", title: Translation.tr("Settings app") },
        transparency: { icon: "opacity", title: Translation.tr("Transparency") },
        dock: { icon: "dock_to_bottom", title: Translation.tr("Dock") },
        windows: { icon: "select_window", title: Translation.tr("Windows") },
        appearance: { icon: "palette", title: Translation.tr("Appearance") }
    })

    function humanize(key) {
        const last = key.slice(key.lastIndexOf(".") + 1).replace(/([A-Z])/g, " $1").toLowerCase();
        return last.charAt(0).toUpperCase() + last.slice(1);
    }
    function valueText(v) {
        if (typeof v === "boolean") return v ? Translation.tr("on") : Translation.tr("off");
        if (typeof v === "string" && v.startsWith("/")) return v.slice(v.lastIndexOf("/") + 1);
        return String(v);
    }
    function schemeName(s) {
        return s === "auto" ? Translation.tr("automatic scheme") : Translation.tr("%1 scheme").arg(s.replace("scheme-", "").replace(/-/g, " "));
    }

    // What the plan changes, one entry per area: [{ icon, title, text }]
    readonly property var changes: {
        if (!plan) return [];
        const out = [];
        if (plan.wallpaper) {
            const extra = plan.settings.filter(s => s.group === "wallpaper" && s.key !== "background.animatedLayers.enable").map(s => `${humanize(s.key)}: ${valueText(s.value)}`);
            const animated = plan.settings.some(s => s.key === "background.animatedLayers.enable" && s.value === true);
            out.push(Object.assign({}, groupInfo.wallpaper, { text: [animated ? Translation.tr("Animated wallpaper") : Translation.tr("Replaces your wallpaper")].concat(extra).join(" · ") }));
        }
        const c = plan.colors;
        const colorParts = [];
        if (c.mode !== "keep") colorParts.push(c.mode === "dark" ? Translation.tr("Dark mode") : Translation.tr("Light mode"));
        if (c.scheme !== "keep") colorParts.push(schemeName(c.scheme));
        if (c.accent) colorParts.push(Translation.tr("accent %1").arg(c.accent));
        if (colorParts.length > 0) out.push(Object.assign({}, groupInfo.colors, { text: colorParts.join(" · ") }));
        const order = ["fonts", "bar", "desktopClock", "lockScreen", "quickSettings", "icons", "settingsApp", "transparency", "dock", "windows", "appearance"];
        for (const g of order) {
            const items = plan.settings.filter(s => s.group === g);
            if (items.length > 0) out.push(Object.assign({}, groupInfo[g], { text: items.map(s => `${humanize(s.key)}: ${valueText(s.value)}`).join(" · ") }));
        }
        return out;
    }

    Timer {
        running: Number(Quickshell.env("II_THEMESTORE_SCROLL") ?? 0) > 0
        interval: 2500
        onTriggered: page.contentY = Math.min(Number(Quickshell.env("II_THEMESTORE_SCROLL")), page.contentHeight - page.height)
    }

    Component.onCompleted: {
        if (ThemeStore.catalogState === "idle") ThemeStore.refresh();
        if (installed) ThemeStore.requestPlan(themeId, false);
    }
    onInstalledChanged: if (installed) ThemeStore.requestPlan(themeId, false)

    // Previews
    ColumnLayout {
        Layout.fillWidth: true
        spacing: 12
        ClippingRectangle {
            Layout.fillWidth: true
            implicitHeight: Math.min(width * 9 / 16, 300)
            radius: Appearance.shape.extraLarge
            color: Appearance.colors.colSurfaceContainerHigh
            MaterialSymbol {
                anchors.centerIn: parent
                visible: page.theme.previews.length === 0
                text: "palette"
                iconSize: 64
                color: Appearance.colors.colOnSurfaceVariant
            }
            SwipeView {
                id: previews
                anchors.fill: parent
                interactive: page.theme.previews.length > 1
                Repeater {
                    model: page.theme.previews
                    delegate: Image {
                        required property string modelData
                        asynchronous: true
                        fillMode: Image.PreserveAspectCrop
                        sourceSize: Qt.size(1280, 0)
                        source: modelData
                    }
                }
            }
        }
        Row {
            Layout.alignment: Qt.AlignHCenter
            visible: page.theme.previews.length > 1
            spacing: 6
            Repeater {
                model: page.theme.previews.length
                delegate: Rectangle {
                    required property int index
                    readonly property bool selected: index === previews.currentIndex
                    width: selected ? 8 : 6
                    height: width
                    radius: width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    color: selected ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                }
            }
        }
    }

    // Name and author
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        spacing: 4
        StyledText {
            Layout.fillWidth: true
            text: page.theme.name
            wrapMode: Text.Wrap
            font.family: Appearance.font.family.title
            font.pixelSize: Appearance.typescale.headlineMedium.size
            color: Appearance.colors.colOnSurface
        }
        StyledText {
            Layout.fillWidth: true
            text: [Translation.tr("by %1").arg(page.theme.author ?? ""), page.theme.version ? "v" + page.theme.version : "", ThemeStore.formatSize(page.theme.size)].filter(x => x.length > 0).join(" · ")
            font.pixelSize: Appearance.typescale.bodyLarge.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    // The button for the install state (the phone's InstallSection)
    ColumnLayout {
        id: actions
        Layout.fillWidth: true
        spacing: 12

        // Downloading / installing
        ColumnLayout {
            Layout.fillWidth: true
            visible: page.installState === "downloading" || page.installState === "installing"
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    text: page.installState === "installing" ? Translation.tr("Checking and installing…") : Translation.tr("Downloading…")
                    font.pixelSize: Appearance.typescale.bodyMedium.size
                    color: Appearance.colors.colOnSurface
                }
                StyledText {
                    visible: page.installState === "downloading"
                    text: `${Math.round(ThemeStore.progressOf(page.themeId) * 100)}%`
                    font.pixelSize: Appearance.typescale.labelMedium.size
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }
            StyledProgressBar {
                Layout.fillWidth: true
                wavy: true
                valueBarWidth: width
                value: page.installState === "installing" ? 1 : ThemeStore.progressOf(page.themeId)
            }
        }

        // Error
        ColumnLayout {
            Layout.fillWidth: true
            visible: page.installState === "error"
            spacing: 8
            StyledText {
                Layout.fillWidth: true
                text: Translation.tr("Error: %1").arg(ThemeStore.errorOf(page.themeId) || Translation.tr("something went wrong"))
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colError
            }
            M3Button {
                Layout.fillWidth: true
                iconName: "refresh"
                label: Translation.tr("Retry")
                onClicked: {
                    ThemeStore.setJob(page.themeId, null);
                    if (page.catalogRecord) ThemeStore.download(page.catalogRecord);
                }
            }
        }

        M3Button {
            Layout.fillWidth: true
            visible: page.installState === "notInstalled"
            enabled: page.catalogRecord !== null && ThemeStore.busyId.length === 0
            iconName: "download"
            label: Translation.tr("Download")
            onClicked: ThemeStore.download(page.catalogRecord)
        }
        M3Button {
            Layout.fillWidth: true
            visible: page.installState === "update"
            variant: "tonal"
            enabled: ThemeStore.busyId.length === 0
            iconName: "update"
            label: Translation.tr("Update to v%1").arg(page.catalogRecord?.version ?? "")
            onClicked: ThemeStore.download(page.catalogRecord)
        }
        RowLayout {
            Layout.fillWidth: true
            visible: page.installed && (page.installState === "installed" || page.installState === "update" || page.installState === "applied")
            spacing: 12
            M3Button {
                Layout.fillWidth: true
                variant: page.installState === "applied" ? "tonal" : "filled"
                enabled: page.installState !== "applied"
                iconName: page.installState === "applied" ? "check" : "palette"
                label: page.installState === "applied" ? Translation.tr("Applied") : Translation.tr("Apply")
                onClicked: ThemeStore.apply(page.themeId)
            }
            M3Button {
                Layout.fillWidth: true
                variant: "outlined"
                danger: true
                iconName: "delete"
                label: Translation.tr("Delete")
                onClicked: deleteDialog.open()
            }
        }
        M3Button {
            Layout.fillWidth: true
            visible: ThemeStore.hasSnapshot
            variant: "outlined"
            iconName: "undo"
            label: Translation.tr("Restore previous look")
            onClicked: ThemeStore.restore()
        }
        StyledText {
            Layout.fillWidth: true
            visible: ThemeStore.hasSnapshot
            text: Translation.tr("Applying a theme remembers your previous colors, wallpaper and styles so you can go back.")
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodySmall.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    StyledText {
        Layout.fillWidth: true
        Layout.leftMargin: 16
        Layout.rightMargin: 16
        visible: text.length > 0
        text: page.theme.description ?? ""
        wrapMode: Text.Wrap
        font.pixelSize: Appearance.typescale.bodyMedium.size
        color: Appearance.colors.colOnSurface
    }

    // Tags
    ColumnLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 16
        visible: page.theme.tags.length > 0
        spacing: 8
        StyledText {
            text: Translation.tr("Tags")
            font.pixelSize: Appearance.typescale.labelLarge.size
            font.weight: Font.Medium
            color: Appearance.colors.colOnSurface
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: page.theme.tags
                delegate: Rectangle {
                    required property string modelData
                    implicitWidth: tagText.implicitWidth + 24
                    implicitHeight: tagText.implicitHeight + 12
                    radius: Appearance.shape.medium
                    color: Appearance.colors.colSecondaryContainer
                    StyledText {
                        id: tagText
                        anchors.centerIn: parent
                        text: parent.modelData
                        font.pixelSize: Appearance.typescale.labelMedium.size
                        color: Appearance.colors.colOnSecondaryContainer
                    }
                }
            }
        }
    }

    ContentSection {
        title: Translation.tr("What it changes")
        visible: page.changes.length > 0 || !page.installed
        SegmentedRow {
            visible: !page.installed
            interactive: false
            icon: "info"
            title: Translation.tr("Download the theme to see exactly what it changes")
            subtitle: Translation.tr("Nothing is applied until you press Apply.")
        }
        SegmentedRow {
            visible: page.installed && ThemeStore.planError.length > 0 && page.changes.length === 0
            interactive: false
            icon: "error"
            title: Translation.tr("This theme cannot be applied")
            subtitle: ThemeStore.planError
        }
        Repeater {
            model: page.changes
            delegate: SegmentedRow {
                required property var modelData
                interactive: false
                icon: modelData.icon
                title: modelData.title
                subtitle: modelData.text
            }
        }
    }

    SettingsDialog {
        id: deleteDialog
        title: Translation.tr("Delete this theme?")
        acceptText: Translation.tr("Delete")
        onAccepted: ThemeStore.remove(page.themeId)
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            text: Translation.tr("Its files are removed from this device. Your current look stays as it is.")
            wrapMode: Text.Wrap
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
}
