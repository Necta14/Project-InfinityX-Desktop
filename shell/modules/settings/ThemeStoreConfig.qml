import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Theme store (adapted from the phone's AxThemeStore): approved community themes from the
 * GitHub catalog, themes installed from it, and themes added from a .zip file. A theme is a
 * pack that changes the look of the shell (docs/theme-packs.md).
 * Test hooks: II_THEMESTORE_VIEW=community|installed|local (the "See all" grid),
 * II_THEMESTORE_SEARCH=<text>, II_THEMESTORE_SCROLL=<px> (scrolls once the catalog is in); the others are listed in services/ThemeStore.qml.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openPageWith(string name, var args)
    signal goBack()

    property string view: Quickshell.env("II_THEMESTORE_VIEW") ?? "" // "", community, installed, local
    readonly property string query: search.text.trim().toLowerCase()
    readonly property bool loading: ThemeStore.catalogState === "loading" && ThemeStore.catalog.length === 0
    readonly property var community: ThemeStore.catalog
    readonly property var viewThemes: view === "community" ? community : view === "installed" ? ThemeStore.storeInstalled : ThemeStore.localInstalled
    readonly property var viewTitle: ({ community: Translation.tr("Community"), installed: Translation.tr("Installed"), local: Translation.tr("On this device") })

    headerActions: [
        { icon: "upload_file", tooltip: Translation.tr("Import a theme pack"), run: () => ThemeStore.pickAndImport() },
        { icon: "refresh", tooltip: Translation.tr("Refresh"), run: () => ThemeStore.refresh() }
    ]

    // Search covers the catalog and what is on the device, each theme once
    readonly property var searchResults: {
        if (query.length === 0) return [];
        const seen = {};
        const all = [];
        for (const t of [...ThemeStore.catalog, ...ThemeStore.installed]) {
            if (seen[t.id]) continue;
            seen[t.id] = true;
            if (`${t.name} ${t.author} ${t.description} ${t.tags.join(" ")}`.toLowerCase().includes(query)) all.push(t);
        }
        return all;
    }

    function openTheme(theme) {
        page.openPageWith("ThemeDetailConfig", { id: theme.id, source: theme.source });
    }

    Component.onCompleted: {
        search.text = Quickshell.env("II_THEMESTORE_SEARCH") ?? "";
        ThemeStore.refresh();
    }

    Timer {
        running: Number(Quickshell.env("II_THEMESTORE_SCROLL") ?? 0) > 0
        interval: 2500
        onTriggered: page.contentY = Math.min(Number(Quickshell.env("II_THEMESTORE_SCROLL")), page.contentHeight - page.height)
    }

    SettingsSearchField {
        id: search
        placeholder: Translation.tr("Search themes")
    }

    SettingsBanner {
        visible: ThemeStore.importStatus.length > 0
        icon: "info"
        text: ThemeStore.importStatus
        tone: "primary"
        primaryLabel: Translation.tr("Dismiss")
        onPrimaryClicked: ThemeStore.importStatus = ""
    }

    // Search results replace the store
    ColumnLayout {
        Layout.fillWidth: true
        visible: page.query.length > 0
        spacing: 4
        Repeater {
            model: page.searchResults
            delegate: ThemeListItem {
                required property var modelData
                Layout.fillWidth: true
                theme: modelData
                onClicked: page.openTheme(modelData)
            }
        }
        SettingsEmptyState {
            visible: page.searchResults.length === 0
            icon: "search_off"
            title: Translation.tr("No results found")
            text: Translation.tr("Try another word, or an author's name.")
        }
    }

    // "See all": one list as a grid
    ColumnLayout {
        Layout.fillWidth: true
        visible: page.query.length === 0 && page.view.length > 0
        spacing: 16
        ContentSection {
            SegmentedRow {
                icon: "arrow_back"
                title: page.viewTitle[page.view] ?? ""
                subtitle: Translation.tr("Back to the store")
                onClicked: page.view = ""
            }
        }
        ThemeGrid {
            themes: page.viewThemes
            onThemeClicked: theme => page.openTheme(theme)
        }
    }

    // The store itself
    ColumnLayout {
        Layout.fillWidth: true
        visible: page.query.length === 0 && page.view.length === 0
        spacing: 28

        SettingsBanner {
            visible: ThemeStore.catalogState === "offline"
            icon: "cloud_off"
            title: Translation.tr("You're offline")
            text: ThemeStore.catalogUpdated.length > 0
                ? Translation.tr("Showing the last saved list (updated %1). Refresh to try again.").arg(ThemeStore.catalogUpdated)
                : Translation.tr("Showing the last saved list. Refresh to try again.")
            tone: "tertiary"
            primaryLabel: Translation.tr("Refresh")
            onPrimaryClicked: ThemeStore.refresh()
        }

        // Loading
        ColumnLayout {
            Layout.fillWidth: true
            visible: page.loading
            spacing: 16
            MaterialLoadingIndicator {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 32
                loading: page.loading
            }
            StyledText {
                Layout.fillWidth: true
                Layout.bottomMargin: 32
                horizontalAlignment: Text.AlignHCenter
                text: Translation.tr("Loading themes…")
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colOnSurfaceVariant
            }
        }

        // Nothing to show
        ColumnLayout {
            Layout.fillWidth: true
            visible: ThemeStore.catalogState === "error"
            spacing: 8
            SettingsEmptyState {
                icon: "error_outline"
                title: Translation.tr("Failed to load themes")
                text: ThemeStore.catalogError.length > 0 ? ThemeStore.catalogError : Translation.tr("Check your connection and try again.")
            }
            M3Button {
                Layout.alignment: Qt.AlignHCenter
                iconName: "refresh"
                label: Translation.tr("Retry")
                onClicked: ThemeStore.refresh()
            }
        }
        SettingsEmptyState {
            visible: ThemeStore.catalogState === "ready" && ThemeStore.catalog.length === 0
            icon: "inbox"
            title: Translation.tr("No themes available")
            text: Translation.tr("Check back later for new themes")
        }

        ThemeFeatured {
            themes: page.community.slice(0, 6)
            onThemeClicked: theme => page.openTheme(theme)
        }
        ThemeRail {
            visible: page.community.length > 0
            title: Translation.tr("Community")
            themes: page.community
            onThemeClicked: theme => page.openTheme(theme)
            onSeeAll: page.view = "community"
        }
        ThemeRail {
            visible: ThemeStore.storeInstalled.length > 0
            title: Translation.tr("Installed")
            themes: ThemeStore.storeInstalled
            onThemeClicked: theme => page.openTheme(theme)
            onSeeAll: page.view = "installed"
        }
        ThemeRail {
            visible: ThemeStore.localInstalled.length > 0
            title: Translation.tr("On this device")
            themes: ThemeStore.localInstalled
            onThemeClicked: theme => page.openTheme(theme)
            onSeeAll: page.view = "local"
        }

        ContentSection {
            title: Translation.tr("Your themes")
            SegmentedRow {
                icon: "upload_file"
                title: Translation.tr("Import a theme pack")
                subtitle: ThemeStore.importBusy ? ThemeStore.importStatus : Translation.tr("Add a .zip theme from a file")
                onClicked: ThemeStore.pickAndImport()
            }
            SegmentedRow {
                icon: "ios_share"
                title: Translation.tr("Export current look")
                subtitle: Translation.tr("Save your colors, wallpaper and styles as a shareable .zip")
                onClicked: exportDialog.open()
            }
        }
    }

    SettingsDialog {
        id: exportDialog
        title: Translation.tr("Export current look")
        acceptText: Translation.tr("Save…")
        onAccepted: {
            if (exportName.text.trim().length === 0) return;
            ThemeStore.pickExportPath(exportName.text.trim(), exportAuthor.text.trim() || "Anonymous");
        }
        MaterialTextField {
            id: exportName
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 12
            placeholderText: Translation.tr("Theme name")
        }
        MaterialTextField {
            id: exportAuthor
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 12
            placeholderText: Translation.tr("Author")
        }
    }
}
