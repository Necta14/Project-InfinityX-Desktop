//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

// Adjust this to make the app smaller or larger
//@ pragma Env QT_SCALE_FACTOR=1

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions as CF
import qs.modules.settings

/**
 * Settings in the Infinity X style.
 * Wide window: the home list (greeting, search, categories) on the left, the open page on the right.
 * Narrow window: one pane at a time, like on the phone, with a back button.
 * Personalization pages (`suite: true`) are reached from the Infinity Suite hub.
 */
ApplicationWindow {
    id: root
    property string firstRunFilePath: CF.FileUtils.trimFileProtocol(`${Directories.state}/user/first_run.txt`)
    property string firstRunFileContent: "This file is just here to confirm you've been greeted :>"
    property bool showNextTime: false

    // `group` clusters rows on the home list; `key` is the phone's preference key and picks the badge colour.
    // The order of this array is the page index used by
    // modules/settings/searchIndex.json: re-run scripts/settings/gen-search-index.py after changing it.
    property var pages: [
        { group: 0, name: Translation.tr("Infinity Suite"), subtitle: Translation.tr("Personalize your desktop further"), icon: "science", key: "top_level_infinity_suite", component: "modules/settings/SuiteHub.qml" },
        { group: 1, name: Translation.tr("Network & internet"), subtitle: Translation.tr("Wi-Fi, VPN, hotspot"), icon: "wifi", key: "top_level_network", component: "modules/settings/NetworkConfig.qml" },
        { group: 1, name: Translation.tr("Connected devices"), subtitle: Translation.tr("Bluetooth, pairing"), icon: "devices_other", key: "top_level_connected_devices", component: "modules/settings/BluetoothConfig.qml" },
        { group: 2, name: Translation.tr("Display"), subtitle: Translation.tr("Brightness, Night Light, monitors"), icon: "brightness_medium", key: "top_level_display", component: "modules/settings/DisplayConfig.qml" },
        { group: 2, name: Translation.tr("Wallpaper & style"), subtitle: Translation.tr("Colors, wallpaper, clock"), icon: "palette", key: "top_level_wallpaper", component: "modules/settings/WallpaperStyleConfig.qml" },
        { group: 2, name: Translation.tr("Apps"), subtitle: Translation.tr("Recent apps, default apps"), icon: "apps", key: "top_level_apps", component: "modules/settings/AppsConfig.qml" },
        { group: 2, name: Translation.tr("Notifications"), subtitle: Translation.tr("Pop-ups, Do Not Disturb"), icon: "notifications", key: "top_level_notifications", component: "modules/settings/NotificationsConfig.qml" },
        { group: 2, name: Translation.tr("Sound"), subtitle: Translation.tr("Volume, output, input"), icon: "volume_up", key: "top_level_sound", component: "modules/settings/SoundConfig.qml" },
        { group: 3, name: Translation.tr("Battery"), subtitle: root.batterySubtitle, icon: "battery_android_full", key: "top_level_battery", component: "modules/settings/PowerConfig.qml" },
        { group: 3, name: Translation.tr("Storage"), subtitle: Translation.tr("Disks, free up space"), icon: "storage", key: "top_level_storage", component: "modules/settings/StorageConfig.qml" },
        { group: 4, name: Translation.tr("Security & privacy"), subtitle: Translation.tr("Fingerprint, screen lock"), icon: "security", key: "top_level_security", component: "modules/settings/SecurityConfig.qml" },
        { group: 5, name: Translation.tr("System"), subtitle: Translation.tr("Languages, time, updates"), icon: "info", key: "top_level_system", component: "modules/settings/SystemConfig.qml" },
        { group: 5, name: Translation.tr("About"), title: "Project InfinityX", subtitle: home.deviceName.length > 0 ? home.deviceName : Translation.tr("This device"), icon: "computer", key: "top_level_about_device", component: "modules/settings/About.qml" },

        // Not on the home list (`suite: true`). `parent` is the page "back" returns to when the page
        // was opened directly (search, start page); without it, the Infinity Suite hub.
        { suite: true, name: Translation.tr("Bar"), icon: "toast", iconRotation: 180, component: "modules/settings/BarConfig.qml" },
        { suite: true, name: Translation.tr("Background"), icon: "texture", component: "modules/settings/BackgroundConfig.qml" },
        { suite: true, name: Translation.tr("Lock screen"), icon: "lock", component: "modules/settings/LockScreenConfig.qml" },
        { suite: true, name: Translation.tr("Interface"), icon: "bottom_app_bar", component: "modules/settings/InterfaceConfig.qml" },
        { suite: true, name: Translation.tr("General"), icon: "browse", component: "modules/settings/GeneralConfig.qml" },
        { suite: true, name: Translation.tr("Services"), icon: "settings", component: "modules/settings/ServicesConfig.qml" },
        { suite: true, name: Translation.tr("Advanced"), icon: "construction", component: "modules/settings/AdvancedConfig.qml" },
        { suite: true, parent: "LockScreenConfig", name: Translation.tr("Lock screen clock style"), icon: "schedule", component: "modules/settings/LockClockStyleConfig.qml" },
        { suite: true, parent: "BackgroundConfig", name: Translation.tr("Desktop clock style"), icon: "schedule", component: "modules/settings/DesktopClockStyleConfig.qml" },
        { suite: true, name: Translation.tr("Themes"), icon: "format_paint", component: "modules/settings/ThemesConfig.qml" },
        { suite: true, parent: "ThemesConfig", name: Translation.tr("Settings style"), icon: "settings", component: "modules/settings/SettingsStyleConfig.qml" },
        { suite: true, name: Translation.tr("Miscellaneous"), icon: "join", component: "modules/settings/MiscConfig.qml" },
        { suite: true, name: Translation.tr("About Team"), icon: "all_inclusive", component: "modules/settings/TeamInfo.qml" },
        { suite: true, parent: "ThemesConfig", name: Translation.tr("Theme store"), icon: "storefront", component: "modules/settings/ThemeStoreConfig.qml" },
        { suite: true, parent: "ThemeStoreConfig", name: Translation.tr("Theme"), icon: "storefront", component: "modules/settings/ThemeDetailConfig.qml" },
        { suite: true, name: Translation.tr("Edge light"), icon: "border_outer", component: "modules/settings/EdgeLightConfig.qml" },
        { suite: true, name: Translation.tr("QS Panel"), icon: "dock_to_bottom", component: "modules/settings/QsPanelConfig.qml" },
        { suite: true, name: Translation.tr("Buttons"), icon: "keyboard", component: "modules/settings/ButtonsConfig.qml" },
        { suite: true, name: Translation.tr("Navigation"), icon: "layers", component: "modules/settings/NavigationConfig.qml" },
        { suite: true, name: Translation.tr("Overlays and tools"), icon: "handyman", component: "modules/settings/ToolsConfig.qml" },
        { suite: true, parent: "ThemesConfig", name: Translation.tr("Font style"), icon: "match_case", component: "modules/settings/FontsConfig.qml" },
        // Network & internet
        { suite: true, parent: "NetworkConfig", name: Translation.tr("Internet"), icon: "wifi", component: "modules/settings/WifiConfig.qml" },
        { suite: true, parent: "WifiConfig", name: Translation.tr("Network details"), icon: "wifi", component: "modules/settings/WifiDetailsConfig.qml" },
        { suite: true, parent: "NetworkConfig", name: Translation.tr("VPN"), icon: "vpn_key", component: "modules/settings/VpnConfig.qml" },
        { suite: true, parent: "NetworkConfig", name: Translation.tr("Hotspot"), icon: "wifi_tethering", component: "modules/settings/HotspotConfig.qml" },
        // Connected devices
        { suite: true, parent: "BluetoothConfig", name: Translation.tr("Device details"), icon: "bluetooth", component: "modules/settings/BluetoothDeviceConfig.qml" },
        { suite: true, parent: "BluetoothConfig", name: Translation.tr("Connection preferences"), icon: "settings_ethernet", component: "modules/settings/ConnectionPrefsConfig.qml" },
        // Display
        { suite: true, parent: "DisplayConfig", name: Translation.tr("Night Light"), icon: "nightlight", component: "modules/settings/NightLightConfig.qml" },
        { suite: true, parent: "DisplayConfig", name: Translation.tr("Dark theme"), icon: "dark_mode", component: "modules/settings/DarkThemeConfig.qml" },
        { suite: true, parent: "DisplayConfig", name: Translation.tr("Monitor"), icon: "monitor", component: "modules/settings/MonitorConfig.qml" },
        // Wallpaper & style
        { suite: true, parent: "WallpaperStyleConfig", name: Translation.tr("Wallpapers"), icon: "wallpaper", component: "modules/settings/WallpaperPickerConfig.qml" },
        { suite: true, parent: "WallpaperPickerConfig", name: Translation.tr("Preview"), icon: "wallpaper", component: "modules/settings/WallpaperPreviewConfig.qml" },
        { suite: true, parent: "WallpaperStyleConfig", name: Translation.tr("Colors"), icon: "palette", component: "modules/settings/ColorsConfig.qml" },
        { suite: true, parent: "WallpaperStyleConfig", name: Translation.tr("Shell quick options"), icon: "tune", component: "modules/settings/QuickConfig.qml" },
        // Apps
        { suite: true, parent: "AppsConfig", name: Translation.tr("All apps"), icon: "apps", component: "modules/settings/AppsAllConfig.qml" },
        { suite: true, parent: "AppsAllConfig", name: Translation.tr("App info"), icon: "info", component: "modules/settings/AppInfoConfig.qml" },
        { suite: true, parent: "AppsConfig", name: Translation.tr("Default apps"), icon: "apps", component: "modules/settings/DefaultAppsConfig.qml" },
        { suite: true, parent: "AppsConfig", name: Translation.tr("Autostart"), icon: "rocket_launch", component: "modules/settings/AutostartConfig.qml" },
        { suite: true, parent: "AppsConfig", name: Translation.tr("App sources"), icon: "inventory_2", component: "modules/settings/AppSourcesConfig.qml" },
        // Battery, storage
        { suite: true, parent: "PowerConfig", name: Translation.tr("Battery Saver"), icon: "energy_savings_leaf", component: "modules/settings/BatterySaverConfig.qml" },
        { suite: true, parent: "PowerConfig", name: Translation.tr("Charging"), icon: "battery_charging_full", component: "modules/settings/ChargingConfig.qml" },
        { suite: true, parent: "StorageConfig", name: Translation.tr("Storage category"), icon: "storage", component: "modules/settings/StorageCategoryConfig.qml" },
        // Security, system
        { suite: true, parent: "SecurityConfig", name: Translation.tr("Fingerprint"), icon: "fingerprint", component: "modules/settings/FingerprintConfig.qml" },
        { suite: true, parent: "SystemConfig", name: Translation.tr("Software updates"), icon: "system_update", component: "modules/settings/UpdatesConfig.qml" },
        { suite: true, parent: "SystemConfig", name: Translation.tr("Date & time"), icon: "schedule", component: "modules/settings/DateTimeConfig.qml" },
        { suite: true, parent: "SystemConfig", name: Translation.tr("Languages"), icon: "language", component: "modules/settings/LanguagesConfig.qml" },
        { suite: true, parent: "SystemConfig", name: Translation.tr("Keyboard"), icon: "keyboard", component: "modules/settings/KeyboardConfig.qml" },
        { suite: true, parent: "SystemConfig", name: Translation.tr("Reset options"), icon: "restart_alt", component: "modules/settings/ResetConfig.qml" },
        // Not linked from anywhere: the living style guide of the settings UI kit (II_SETTINGS_PAGE=KitGallery)
        { suite: true, name: "UI kit", icon: "widgets", component: "modules/settings/KitGallery.qml" }
    ]
    readonly property int hubIndex: 0
    readonly property string batterySubtitle: {
        if (!Battery.available) return Translation.tr("Power mode, sleep");
        const percent = `${Math.round(Battery.percentage * 100)} %`;
        if (Battery.isCharging) return Translation.tr("%1 - Charging").arg(percent);
        if (Battery.isPluggedIn) return Translation.tr("%1 - Plugged in").arg(percent);
        return percent;
    }

    function pageIndexOf(componentName) {
        return pages.findIndex(p => p.component.endsWith(`/${componentName}.qml`));
    }

    // Optional start page: II_SETTINGS_PAGE=<page file name without .qml>, e.g. UpdatesConfig
    readonly property int startPage: {
        const wanted = Quickshell.env("II_SETTINGS_PAGE") ?? "";
        return wanted.length > 0 ? root.pageIndexOf(wanted) : -1;
    }
    property int currentPage: startPage >= 0 ? startPage : hubIndex
    // II_SETTINGS_ARGS='<json>': arguments of the start page (headless screenshots of sub-pages)
    readonly property var startArgs: {
        try {
            return JSON.parse(Quickshell.env("II_SETTINGS_ARGS") ?? "null");
        } catch (e) {
            return null;
        }
    }

    // Layout: two panes when there is room, otherwise the home list or one page
    // II_SETTINGS_LAYOUT=narrow forces the one-pane layout (used by headless screenshots)
    readonly property bool twoPane: width >= 900 && Quickshell.env("II_SETTINGS_LAYOUT") !== "narrow"
    property bool homeOnTop: startPage < 0 // narrow layout only
    readonly property bool dialogOpen: (root.Overlay.overlay?.visibleChildren.length ?? 0) > 0
    readonly property bool canGoBack: !twoPane || (pages[currentPage]?.suite ?? false) || backStack.length > 0

    // Where "back" returns to: pages opened from another page are stacked, as on the phone.
    // Each entry: { page, args, scroll } - the page index, what it was opened with, how far it was scrolled
    property var backStack: []
    property var currentArgs: startArgs // what the current page was opened with (see `pageArgs` in ContentPage)
    property real pendingScroll: -1 // scroll position to restore when the page that comes back has loaded
    function sameTarget(index, args) {
        return index === root.currentPage && JSON.stringify(args ?? null) === JSON.stringify(root.currentArgs ?? null);
    }
    function stackEntry() {
        return { page: root.currentPage, args: root.currentArgs, scroll: pageStack.currentItem?.contentY ?? 0 };
    }
    // A category picked from the home list (or reached through search): starts a new path
    function openPage(index, args) {
        if (index < 0 || index >= pages.length) return;
        const fromHome = !root.twoPane && root.homeOnTop;
        if (root.sameTarget(index, args) && !fromHome) return;
        root.backStack = [];
        root.startTransition(index, fromHome ? "out" : "", undefined, args);
    }
    function openPageByName(componentName, args) {
        root.openPage(root.pageIndexOf(componentName), args);
    }
    // A page opened from the page that is showing: goes deeper
    function openFromPage(index, args) {
        if (index < 0 || index >= pages.length || root.sameTarget(index, args)) return;
        root.backStack = root.backStack.concat([root.stackEntry()]);
        root.startTransition(index, "", 1, args);
    }
    function goBack() {
        if (root.backStack.length > 0) {
            const previous = root.backStack[root.backStack.length - 1];
            root.backStack = root.backStack.slice(0, -1);
            root.pendingScroll = previous.scroll ?? -1;
            root.startTransition(previous.page, "", -1, previous.args);
            return;
        }
        const parentPage = pages[currentPage]?.parent;
        if (parentPage) root.startTransition(root.pageIndexOf(parentPage), "", -1);
        else if (pages[currentPage]?.suite) root.startTransition(root.hubIndex, "", -1);
        else if (!twoPane && !homeOnTop) root.startTransition(root.currentPage, "in", -1, root.currentArgs);
    }
    // The home category a page belongs to (follows `parent`; pages of the Infinity Suite belong to its hub)
    function rootOf(index) {
        let at = index;
        for (let depth = 0; depth < 8; depth++) {
            const page = pages[at];
            if (!page) return root.hubIndex;
            if (!(page.suite ?? false)) return at;
            if (!page.parent) return root.hubIndex;
            at = root.pageIndexOf(page.parent);
        }
        return root.hubIndex;
    }
    readonly property int homeIndex: backStack.length > 0 ? rootOf(backStack[0].page) : rootOf(currentPage)

    // Page transitions, as in Android Settings (SettingsLib's shared axis): the old page slides
    // out and fades during the first 22 % of the eased progress, the new one slides in and fades
    // in over the rest. 450 ms on the "emphasized" curve, 96 px of travel.
    //   x axis: going deeper (forward) or back;   y axis: between categories of the home list
    QtObject {
        id: nav
        property real p: 1 // eased progress of the running transition
        property bool running: false
        property string axis: "x"
        property int dir: 1 // +1 forward / down the list, -1 back / up
        property string homeRole: "" // one-pane layout: "out" when the home list leaves, "in" when it returns
        property int fromPage: -1
        property var fromArgs: null
        property bool exitDone: false
        property bool pageReady: false
        readonly property real distance: axis === "x" ? 96 : 40
        readonly property real fadeThreshold: 0.22
        readonly property bool pastSwap: p >= fadeThreshold
        readonly property real outOpacity: 1 - Math.min(1, p / fadeThreshold)
        readonly property real inOpacity: Math.max(0, (p - fadeThreshold) / (1 - fadeThreshold))
        readonly property real outShift: -dir * distance * p
        readonly property real inShift: dir * distance * (1 - p)
        // The whole panes move only when the home list is one of the two surfaces
        readonly property bool panes: running && homeRole.length > 0 && !root.twoPane
    }
    // The transition runs in two parts so a click answers at once: the old page leaves right away
    // (the first 22 %), the new one comes in as soon as it has loaded (the rest, decelerating).
    // Together they follow the emphasized curve of the phone's 450 ms transition.
    NumberAnimation {
        id: navExit
        target: nav
        property: "p"
        from: 0
        to: nav.fadeThreshold
        duration: 60
        onFinished: {
            nav.exitDone = true;
            root.enterWhenReady();
        }
    }
    NumberAnimation {
        id: navEnter
        target: nav
        property: "p"
        from: nav.fadeThreshold
        to: 1
        duration: 390
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Appearance.animationCurves.emphasizedDecel
        onFinished: root.finishTransition()
    }
    readonly property bool motion: Config.options?.appearance?.settingsStyle?.motion ?? true
    // II_SETTINGS_NAV_HOLD=<0..1>: stop the transition at that progress (headless screenshots)
    readonly property real navHold: Number(Quickshell.env("II_SETTINGS_NAV_HOLD") ?? -1)
    property real navStarted: 0

    function startTransition(index, homeRole, forcedDir, args) {
        let from = root.currentPage;
        let fromArgs = root.currentArgs;
        if (nav.running) {
            const stillLoading = pageStack.incomingIndex >= 0 && !nav.pageReady;
            navExit.stop();
            navEnter.stop();
            if (stillLoading) {
                from = nav.fromPage; // the page that is still the visible one
                fromArgs = nav.fromArgs;
            } else {
                const pending = root.pendingSearchEntry; // belongs to the transition that starts now
                root.pendingSearchEntry = null;
                root.finishTransition();
                root.pendingSearchEntry = pending;
            }
        }
        root.clearHighlight();
        const sameAsShown = index === from && JSON.stringify(args ?? null) === JSON.stringify(fromArgs ?? null);
        if (sameAsShown && homeRole.length === 0) { // back to the page that never left
            pageStack.cancelIncoming();
            root.currentPage = from;
            root.currentArgs = fromArgs;
            root.finishTransition();
            return;
        }
        let axis = "x";
        let dir = forcedDir ?? 1;
        if (homeRole.length === 0 && forcedDir === undefined) {
            const fromSuite = pages[from]?.suite ?? false;
            const toSuite = pages[index]?.suite ?? false;
            if (!toSuite) {
                // Another category of the home list: follow the direction of the list
                axis = "y";
                dir = index >= (fromSuite ? root.hubIndex + 0.5 : from) ? 1 : -1;
            }
        }
        nav.axis = axis;
        nav.dir = dir;
        nav.homeRole = homeRole;
        nav.fromPage = from;
        nav.fromArgs = fromArgs;
        nav.exitDone = false;
        nav.pageReady = sameAsShown; // only the home list comes or goes
        nav.p = 0;
        nav.running = true;
        if (homeRole === "out") root.homeOnTop = false;
        else if (homeRole === "in") root.homeOnTop = true;
        root.navStarted = Date.now();
        if (!sameAsShown) {
            root.currentPage = index;
            root.currentArgs = args ?? null;
            pageStack.load(index, args);
        }
        if (!root.motion || root.navHold >= 0) {
            nav.exitDone = true;
            root.enterWhenReady();
        } else {
            navExit.restart();
        }
    }
    function pageLoaded() {
        // II_SETTINGS_NAV_LOG=1: how long the page took to load
        if (Quickshell.env("II_SETTINGS_NAV_LOG")) console.log(`[Settings] ${root.pages[root.currentPage].component} ready after ${Date.now() - root.navStarted} ms`);
        nav.pageReady = true;
        root.enterWhenReady();
    }
    function enterWhenReady() {
        if (!nav.running || !nav.exitDone || !nav.pageReady) return;
        if (root.navHold >= 0) nav.p = root.navHold;
        else if (!root.motion) root.finishTransition();
        else navEnter.restart();
    }
    // II_SETTINGS_NAV_TO=<page file name | back>: navigate shortly after start (headless screenshots)
    Timer {
        running: (Quickshell.env("II_SETTINGS_NAV_TO") ?? "").length > 0
        interval: 1500
        onTriggered: {
            const target = Quickshell.env("II_SETTINGS_NAV_TO");
            if (target === "back") root.goBack();
            else root.openFromPage(root.pageIndexOf(target));
        }
    }
    function finishTransition() {
        if (pageStack.incomingIndex >= 0) pageStack.commit();
        nav.running = false;
        nav.homeRole = "";
        nav.p = 1;
        root.revealPending();
    }

    // Search navigation: switch page, scroll to the matching row and flash it
    property var pendingSearchEntry: null
    function navigateTo(entry, fromPage) {
        root.pendingSearchEntry = entry;
        const fromHome = !root.twoPane && root.homeOnTop;
        if (root.currentPage === entry.page && !fromHome) {
            root.revealPending();
        } else if (fromPage && !fromHome) {
            root.backStack = root.backStack.concat([root.stackEntry()]);
            root.startTransition(entry.page, "", 1); // revealed when the transition ends
        } else {
            root.backStack = [];
            root.startTransition(entry.page, fromHome ? "out" : "");
        }
    }
    function navigateToLabel(componentName, label, fromPage) {
        root.navigateTo({ page: root.pageIndexOf(componentName), label: label }, fromPage);
    }
    function findItemWithLabel(item, label) {
        if (!item || item.visible === false) return null;
        if ((item.text === label || item.title === label || item.buttonText === label) && item.width > 0) return item;
        const kids = item.children ?? [];
        for (let i = 0; i < kids.length; i++) {
            const found = root.findItemWithLabel(kids[i], label);
            if (found) return found;
        }
        return null;
    }
    function revealPending() {
        const entry = root.pendingSearchEntry;
        root.pendingSearchEntry = null;
        const page = pageStack.currentItem;
        if (!entry || !page) return;
        let target = root.findItemWithLabel(page.contentItem ?? page, Translation.tr(entry.label));
        if (!target) return;
        // Prefer the whole row over a label inside it
        for (let k = 0; k < 4; k++) {
            const p = target.parent;
            if (!p || p.height > 140 || p === page.contentItem) break;
            target = p;
        }
        const posInContent = target.mapToItem(page.contentItem, 0, 0);
        page.contentY = Math.max(0, Math.min(posInContent.y - pageHeader.collapsedHeight - 16, page.contentHeight - page.height));
        highlightTimer.target = target;
        highlightTimer.restart();
    }
    Timer {
        id: highlightTimer
        property var target: null
        interval: 250 // let the scroll settle
        onTriggered: {
            if (!target) return;
            searchHighlight.target = target;
            searchHighlight.sync();
            highlightAnim.restart();
        }
    }
    function clearHighlight() {
        highlightAnim.stop();
        searchHighlight.opacity = 0;
        searchHighlight.target = null;
    }

    visible: true
    onClosing: Qt.quit()
    title: "Project InfinityX Settings"

    Component.onCompleted: {
        MaterialThemeLoader.reapplyTheme()
        Config.readWriteDelay = 0 // Settings app always only sets one var at a time so delay isn't needed
    }

    minimumWidth: 420
    minimumHeight: 500
    width: 1180
    height: 780
    color: Appearance.m3colors.m3background

    Shortcut {
        sequences: ["Esc", "Alt+Left"]
        // Not while the search results are open: there Esc clears the search...
        // ...and not while a dialog is open: there Esc closes the dialog
        enabled: root.canGoBack && !(root.homeOnTop && !root.twoPane) && !home.searchActive && !root.dialogOpen
        onActivated: root.goBack()
    }
    // Ctrl+PageUp/PageDown: previous/next category of the home list
    function stepHomePage(delta) {
        const homePages = [];
        for (let i = 0; i < pages.length; i++) if (!pages[i].suite) homePages.push(i);
        const at = Math.max(0, homePages.indexOf(root.currentPage));
        root.openPage(homePages[Math.max(0, Math.min(homePages.length - 1, at + delta))]);
    }
    Shortcut {
        sequence: "Ctrl+PgDown"
        onActivated: root.stepHomePage(1)
    }
    Shortcut {
        sequence: "Ctrl+PgUp"
        onActivated: root.stepHomePage(-1)
    }

    // Window controls, drawn over the top-right corner
    RowLayout {
        id: windowControlsRow
        z: 20
        visible: Config.options?.windows.showTitlebar
        anchors {
            top: parent.top
            right: parent.right
            topMargin: 10
            rightMargin: 12
        }
        spacing: 4

        RippleButton { // Shell config file
            id: configFileButton
            property bool justCopied: false
            buttonRadius: Appearance.rounding.full
            implicitWidth: 35
            implicitHeight: 35
            downAction: () => {
                Qt.openUrlExternally(`${Directories.config}/infinityx/config.json`);
            }
            altAction: () => {
                Quickshell.clipboardText = CF.FileUtils.trimFileProtocol(`${Directories.config}/infinityx/config.json`);
                configFileButton.justCopied = true;
                revertCopiedTimer.restart();
            }
            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: configFileButton.justCopied ? "check" : "edit"
                iconSize: 20
                color: Appearance.colors.colOnLayer0
            }
            Timer {
                id: revertCopiedTimer
                interval: 1500
                onTriggered: configFileButton.justCopied = false
            }
            StyledToolTip {
                text: configFileButton.justCopied ? Translation.tr("Path copied") : Translation.tr("Open the shell config file\nAlternatively right-click to copy path")
            }
        }

        // Priority window (floating, pinned on top) <-> normal tiled window
        RippleButton {
            id: windowModeButton
            property bool priority: false
            buttonRadius: Appearance.rounding.full
            implicitWidth: 35
            implicitHeight: 35
            toggled: priority
            colBackgroundToggled: Appearance.colors.colSecondaryContainer
            colBackgroundToggledHover: Appearance.colors.colSecondaryContainerHover
            colRippleToggled: Appearance.colors.colSecondaryContainerActive
            onClicked: windowModeProc.run(priority ? "normal" : "priority")
            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: windowModeButton.priority ? "keep" : "keep_off"
                fill: windowModeButton.priority ? 1 : 0
                iconSize: 20
                color: windowModeButton.priority ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnLayer0
            }
            StyledToolTip {
                text: windowModeButton.priority
                    ? Translation.tr("Priority window: floating, always on top, on every workspace\nClick for a normal (tiled) window")
                    : Translation.tr("Normal window\nClick to make it a priority window (floating, always on top)")
            }
            Process {
                id: windowModeProc
                function run(mode) {
                    command = ["bash", Quickshell.shellPath("scripts/settings/window-mode.sh"), mode];
                    running = true;
                }
                stdout: StdioCollector {
                    onStreamFinished: {
                        const [floating, pinned] = text.trim().split(" ");
                        windowModeButton.priority = floating === "true" && pinned === "true";
                    }
                }
            }
            // Read the initial state once the window is mapped
            Timer {
                running: root.visible
                interval: 600
                onTriggered: windowModeProc.run("query")
            }
        }

        RippleButton {
            buttonRadius: Appearance.rounding.full
            implicitWidth: 35
            implicitHeight: 35
            onClicked: root.close()
            contentItem: MaterialSymbol {
                anchors.centerIn: parent
                horizontalAlignment: Text.AlignHCenter
                text: "close"
                iconSize: 20
                color: Appearance.colors.colOnLayer0
            }
        }
    }

    // Home list: left pane, or the whole window in the narrow layout
    SettingsHome {
        id: home
        anchors {
            top: parent.top
            bottom: parent.bottom
            left: parent.left
        }
        // Two panes split 36 / 64 like the phone's large-screen layout, within sane limits
        width: root.twoPane ? Math.max(360, Math.min(520, root.width * 0.3636)) : root.width
        visible: root.twoPane || root.homeOnTop || nav.panes
        opacity: !nav.panes ? 1 : nav.homeRole === "out" ? nav.outOpacity : nav.inOpacity
        transform: Translate {
            x: !nav.panes ? 0 : nav.homeRole === "out" ? nav.outShift : nav.inShift
        }
        // In the narrow layout the list keeps a comfortable reading width
        sidePadding: root.twoPane ? 20 : Math.max(20, (width - 640) / 2)
        pages: root.pages
        currentIndex: root.homeIndex
        showSelection: root.twoPane
        onSelected: index => root.openPage(index)
        onSearchChosen: entry => root.navigateTo(entry)
        onDeviceClicked: root.openPageByName("About")
        onAvatarClicked: root.navigateToLabel("SettingsStyleConfig", "Profile picture")
    }

    Item { // Content pane
        id: contentPane
        anchors {
            top: parent.top
            bottom: parent.bottom
            right: parent.right
            left: root.twoPane ? home.right : parent.left
        }
        visible: root.twoPane || !root.homeOnTop || nav.panes
        opacity: !nav.panes ? 1 : nav.homeRole === "out" ? nav.inOpacity : nav.outOpacity
        transform: Translate {
            x: !nav.panes ? 0 : nav.homeRole === "out" ? nav.inShift : nav.outShift
        }
        clip: true

        // Where the content column sits, so the header lines up with it
        readonly property real columnWidth: Math.max(280, Math.min(800, width - 48))
        readonly property real columnX: (width - columnWidth) / 2

        // Header over the page: back button + a large title that shrinks into one row while scrolling
        Rectangle {
            id: pageHeader
            z: 2
            anchors {
                top: parent.top
                left: parent.left
                right: parent.right
            }
            readonly property real scrolled: pageStack.currentItem?.contentY ?? 0
            readonly property bool collapsed: scrolled > 28
            // The header follows the page that is visible: the old one until the swap point of a transition
            readonly property int page: pageStack.incomingIndex >= 0 && !(nav.running && nav.pastSwap) ? nav.fromPage : root.currentPage
            readonly property bool hasBack: !root.twoPane || (root.pages[page]?.suite ?? false) || root.backStack.length > 0
            readonly property bool moving: nav.running && nav.homeRole.length === 0 && nav.fromPage !== root.currentPage
            readonly property real contentOpacity: !moving ? 1 : nav.pastSwap ? nav.inOpacity : nav.outOpacity
            readonly property real contentShift: !moving ? 0 : nav.pastSwap ? nav.inShift : nav.outShift
            readonly property real backSize: 44
            readonly property real collapsedHeight: 76
            readonly property real expandedTitleY: hasBack ? 16 + backSize + 22 : 44
            readonly property real expandedHeight: expandedTitleY + 60 + 12
            readonly property string titleText: {
                // A page can name itself (an app's info page, a Wi-Fi network)
                const own = pageHeader.page === root.currentPage ? (pageStack.currentItem?.pageTitle ?? "") : "";
                if (own.length > 0) return own;
                const p = root.pages[pageHeader.page];
                return p?.title ?? p?.name ?? "";
            }

            height: collapsed ? collapsedHeight : expandedHeight
            color: Appearance.m3colors.m3background
            Behavior on height {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }

            RippleButton {
                id: backButton
                visible: pageHeader.hasBack
                opacity: pageHeader.contentOpacity
                x: contentPane.columnX
                y: 16
                implicitWidth: pageHeader.backSize
                implicitHeight: pageHeader.backSize
                buttonRadius: Appearance.rounding.full
                colBackground: Appearance.colors.colSettingsCard
                colBackgroundHover: Appearance.colors.colSettingsCardHover
                colRipple: Appearance.colors.colSettingsCardActive
                onClicked: root.goBack()
                contentItem: MaterialSymbol {
                    anchors.centerIn: parent
                    horizontalAlignment: Text.AlignHCenter
                    text: "arrow_back"
                    iconSize: 24
                    color: Appearance.colors.colOnSurface
                }
                StyledToolTip {
                    text: Translation.tr("Back")
                }
            }

            StyledText {
                id: pageTitle
                x: pageHeader.collapsed && pageHeader.hasBack ? contentPane.columnX + pageHeader.backSize + 20 : contentPane.columnX + 4
                y: pageHeader.collapsed ? 16 + (pageHeader.backSize - height) / 2 : pageHeader.expandedTitleY
                width: contentPane.columnWidth - (x - contentPane.columnX) - 8
                elide: Text.ElideRight
                text: pageHeader.titleText
                opacity: pageHeader.contentOpacity
                transform: Translate {
                    x: nav.axis === "x" ? pageHeader.contentShift : 0
                    y: nav.axis === "y" ? pageHeader.contentShift : 0
                }
                font.family: Appearance.font.family.title
                font.pixelSize: pageHeader.collapsed ? Appearance.typescale.headlineSmall.size : Appearance.typescale.displayMedium.size
                color: Appearance.colors.colOnSurface
                Behavior on font.pixelSize {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on x {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                Behavior on y {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
            }

            // Actions a page offers in its header (Android's toolbar actions):
            // `property var headerActions: [{ icon, tooltip, run: () => {} }]` on the page
            Row {
                id: headerActions
                readonly property var actions: pageStack.currentItem?.headerActions ?? []
                visible: actions.length > 0
                opacity: pageHeader.contentOpacity
                // Kept clear of the window buttons when the window is narrow
                x: Math.min(contentPane.columnX + contentPane.columnWidth, contentPane.width - (windowControlsRow.visible ? windowControlsRow.width + 24 : 0)) - width
                y: 16 + (pageHeader.backSize - height) / 2
                spacing: 4
                Repeater {
                    model: headerActions.actions
                    delegate: RippleButton {
                        id: headerAction
                        required property var modelData
                        implicitWidth: 40
                        implicitHeight: 40
                        buttonRadius: Appearance.rounding.full
                        colBackground: "transparent"
                        onClicked: modelData.run()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            horizontalAlignment: Text.AlignHCenter
                            text: headerAction.modelData.icon
                            iconSize: 24
                            color: Appearance.colors.colOnSurface
                        }
                        StyledToolTip {
                            text: headerAction.modelData.tooltip ?? ""
                        }
                    }
                }
            }
        }

        // Highlight on a row reached through search. As on the phone it flashes (five 200 ms
        // passes), stays on, then fades out in 500 ms; here it stays 5 s instead of 15.
        Rectangle {
            id: searchHighlight
            z: 1
            property Item target: null
            // Follows its row while the page scrolls
            function sync() {
                if (!target) return;
                const p = target.mapToItem(contentPane, 0, 0);
                x = p.x;
                y = p.y;
                width = target.width;
                height = target.height;
            }
            Connections {
                target: searchHighlight.target ? pageStack.currentItem : null
                function onContentYChanged() {
                    searchHighlight.sync();
                }
            }
            visible: opacity > 0
            opacity: 0
            radius: Appearance.shape.extraLarge
            color: Appearance.colors.colPrimary
            SequentialAnimation {
                id: highlightAnim
                NumberAnimation { target: searchHighlight; property: "opacity"; to: 0.3; duration: 200 }
                NumberAnimation { target: searchHighlight; property: "opacity"; to: 0.06; duration: 200 }
                NumberAnimation { target: searchHighlight; property: "opacity"; to: 0.3; duration: 200 }
                NumberAnimation { target: searchHighlight; property: "opacity"; to: 0.06; duration: 200 }
                NumberAnimation { target: searchHighlight; property: "opacity"; to: 0.22; duration: 200 }
                PauseAnimation { duration: 5000 }
                NumberAnimation { target: searchHighlight; property: "opacity"; to: 0; duration: 500 }
            }
        }

        // Two page slots: the visible page and the one coming in during a transition
        Item {
            id: pageStack
            anchors.fill: parent
            property int frontIndex: 0
            property int incomingIndex: -1
            property bool started: false // the first page loads synchronously, later ones in the background
            // The loaded page of each slot, kept as a property so bindings follow it
            // (Repeater.itemAt() is a plain call: a binding on it would not notice the page arriving)
            property var slotItems: [null, null]
            function setSlotItem(slotIndex, item) {
                const items = slotItems.slice();
                items[slotIndex] = item;
                slotItems = items;
            }
            readonly property Item currentItem: {
                const showIncoming = incomingIndex >= 0 && nav.running && nav.pastSwap;
                return slotItems[showIncoming ? incomingIndex : frontIndex] ?? null;
            }

            function load(pageIndex, args) {
                if (incomingIndex < 0) incomingIndex = 1 - frontIndex;
                const slot = slots.itemAt(incomingIndex);
                slot.source = "";
                slot.setSource(root.pages[pageIndex].component, { pageArgs: args ?? ({}) });
            }
            function cancelIncoming() {
                if (incomingIndex < 0) return;
                slots.itemAt(incomingIndex).source = "";
                incomingIndex = -1;
            }
            // The incoming page becomes the visible one; the old page is unloaded
            function commit() {
                const old = frontIndex;
                frontIndex = incomingIndex;
                incomingIndex = -1;
                slots.itemAt(old).source = "";
            }
            function slotLoaded(slotIndex) {
                const slot = slots.itemAt(slotIndex);
                pageStack.preparePage(slot.item);
                pageStack.started = true;
                if (slotIndex !== incomingIndex) return;
                if (nav.homeRole.length > 0) pageStack.commit(); // the pane itself is what moves
                root.pageLoaded();
            }
            // The page scrolls under the header, so it starts below the expanded header
            function preparePage(page) {
                if (!page) return;
                if (page.topContentPadding !== undefined)
                    page.topContentPadding = Qt.binding(() => pageHeader.expandedHeight - 20);
                // Coming back: where the page was left. II_SETTINGS_SCROLL=<px>: open scrolled (headless screenshots)
                const scroll = root.pendingScroll >= 0 ? root.pendingScroll : Number(Quickshell.env("II_SETTINGS_SCROLL") ?? 0);
                root.pendingScroll = -1;
                if (scroll > 0) {
                    scrollRestore.page = page;
                    scrollRestore.wanted = scroll;
                    scrollRestore.tries = 0;
                    scrollRestore.restart();
                }
            }

            // Pages often fill in after they load (lists read from commands): keep trying for a
            // moment until the content is tall enough to scroll to the wanted position
            Timer {
                id: scrollRestore
                property var page: null
                property real wanted: 0
                property int tries: 0
                interval: 60
                repeat: true
                onTriggered: {
                    if (!page || page !== pageStack.currentItem && tries > 3) return stop();
                    const reachable = Math.max(0, page.contentHeight - page.height);
                    page.contentY = Math.min(wanted, reachable);
                    tries++;
                    if (reachable >= wanted || tries >= 25) stop();
                }
            }

            Repeater {
                id: slots
                model: 2
                delegate: Loader {
                    id: slot
                    required property int index
                    readonly property bool isFront: pageStack.frontIndex === index
                    readonly property bool isIncoming: pageStack.incomingIndex === index
                    readonly property bool moving: nav.running && nav.homeRole.length === 0 && pageStack.incomingIndex >= 0
                    readonly property real shift: !moving ? 0 : isIncoming ? nav.inShift : isFront ? nav.outShift : 0

                    width: pageStack.width
                    height: pageStack.height
                    x: nav.axis === "x" ? shift : 0
                    y: nav.axis === "y" ? shift : 0
                    opacity: moving ? (isIncoming ? nav.inOpacity : isFront ? nav.outOpacity : 0) : (isFront ? 1 : 0)
                    visible: opacity > 0
                    enabled: isFront && !moving

                    active: Config.ready
                    asynchronous: pageStack.started
                    Component.onCompleted: {
                        if (index === 0) setSource(root.pages[root.currentPage].component, { pageArgs: root.currentArgs ?? ({}) });
                    }
                    onItemChanged: pageStack.setSlotItem(index, item)
                    onLoaded: pageStack.slotLoaded(index)
                }
            }

            // Pages can ask to open another page: `signal openPage(string name)` / `signal openLabel(string name, string label)`
            Connections {
                target: pageStack.currentItem
                ignoreUnknownSignals: true
                function onOpenPage(name) {
                    root.openFromPage(root.pageIndexOf(name));
                }
                function onOpenPageWith(name, args) {
                    root.openFromPage(root.pageIndexOf(name), args);
                }
                function onGoBack() {
                    root.goBack();
                }
                function onOpenLabel(name, label) {
                    root.navigateToLabel(name, label, true);
                }
            }
        }
    }
}
