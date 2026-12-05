import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * All apps: search, a filter chip per app source present on this machine and a sort order.
 * The list shows at once from the desktop entries; sources, sizes and install dates arrive
 * from a script a moment later. Rows are created in chunks so the page stays responsive.
 */
ContentPage {
    id: page
    forceWidth: true
    pageTitle: Translation.tr("All apps")
    headerActions: [
        { icon: "sort", tooltip: Translation.tr("Sort"), run: () => sortDialog.open() }
    ]

    signal openPage(string name)
    signal openPageWith(string name, var args)

    property string source: "all"
    property string sortBy: "name" // name | size | recent
    property var inventory: ({}) // desktop id -> { s: source, p: package, z: bytes, d: epoch }
    property bool inventoryReady: false
    property var apps: []
    readonly property int entryCount: DesktopEntries.applications.values.length
    readonly property int firstChunk: 24
    property int created: firstChunk

    function snapshot() {
        apps = AppsUtil.launchableApps().map(a => ({
            id: a.id, name: a.name, icon: a.icon,
            description: a.genericName || a.comment || "", search: `${a.name} ${a.genericName} ${a.id}`.toLowerCase()
        }));
    }
    onEntryCountChanged: snapshotTimer.restart()
    Component.onCompleted: snapshot()
    Timer {
        id: snapshotTimer
        interval: 250
        onTriggered: page.snapshot()
    }
    // Source, size and date need pacman and flatpak: ask after the page is on screen
    Timer {
        interval: 1
        running: true
        onTriggered: inventoryProc.running = true
    }
    Process {
        id: inventoryProc
        command: ["python3", `${AppsUtil.scripts}/apps-inventory.py`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.inventory = JSON.parse(text).apps;
                } catch (e) {
                    page.inventory = ({});
                }
                page.inventoryReady = true;
            }
        }
    }

    readonly property var sourceOptions: {
        const present = {};
        for (const id in inventory) present[inventory[id].s] = true;
        const options = [{ label: Translation.tr("All"), value: "all" }];
        for (const s of ["pacman", "aur", "flatpak", "appimage", "android", "local"]) {
            if (present[s]) options.push({ label: AppsUtil.sourceLabel(s), value: s, icon: AppsUtil.sourceIcon(s) });
        }
        return options;
    }

    readonly property var shownApps: {
        const q = searchField.text.trim().toLowerCase();
        let list = apps.filter(a => (q.length === 0 || a.search.includes(q))
            && (source === "all" || inventory[a.id]?.s === source));
        const stat = a => inventory[a.id] ?? {};
        if (sortBy === "size") list.sort((a, b) => (stat(b).z ?? 0) - (stat(a).z ?? 0) || a.name.localeCompare(b.name));
        else if (sortBy === "recent") list.sort((a, b) => (stat(b).d ?? 0) - (stat(a).d ?? 0) || a.name.localeCompare(b.name));
        else list.sort((a, b) => a.name.localeCompare(b.name));
        return list;
    }
    readonly property var visibleApps: shownApps.slice(0, created)
    // Create the remaining rows a screenful at a time while the page is shown
    Timer {
        interval: 30
        repeat: true
        running: page.created < page.shownApps.length
        onTriggered: page.created += 24
    }

    function summaryOf(app) {
        const st = inventory[app.id];
        if (!st) return app.description;
        const parts = [AppsUtil.sourceLabel(st.s)];
        const size = AppsUtil.formatBytes(st.z);
        if (size.length > 0) parts.push(size);
        else if (app.description.length > 0) parts.push(app.description);
        return parts.join(" · ");
    }

    SettingsSearchField {
        id: searchField
        placeholder: Translation.tr("Search apps")
        onTextChanged: page.created = page.firstChunk
    }

    SettingsFilterChips {
        visible: page.sourceOptions.length > 2
        options: page.sourceOptions
        current: page.source
        onSelected: value => {
            page.source = value;
            page.created = page.firstChunk;
        }
    }

    ContentSection {
        title: {
            const sortName = { name: Translation.tr("Sort by name"), size: Translation.tr("Sort by size"), recent: Translation.tr("Recently installed") }[page.sortBy];
            return `${Translation.tr("%1 apps").arg(page.shownApps.length)} · ${sortName}`;
        }
        visible: page.shownApps.length > 0

        ColumnLayout {
            readonly property bool drawsOwnSegment: true
            Layout.fillWidth: true
            spacing: 2
            Repeater {
                model: ScriptModel {
                    values: page.visibleApps
                    objectProp: "id"
                }
                delegate: SegmentedRow {
                    required property var modelData
                    required property int index
                    autoSegment: false
                    segmentFirst: index === 0
                    segmentLast: index === page.shownApps.length - 1
                    appIconName: modelData.icon
                    title: modelData.name
                    subtitle: page.summaryOf(modelData)
                    onClicked: page.openPageWith("AppInfoConfig", { id: modelData.id })
                }
            }
        }
    }

    SettingsEmptyState {
        visible: page.shownApps.length === 0
        icon: "search_off"
        title: Translation.tr("No apps")
        text: searchField.text.length > 0 ? Translation.tr("Nothing matches your search.") : ""
    }

    SettingsDialog {
        id: sortDialog
        title: Translation.tr("Sort")
        showAccept: false
        Repeater {
            model: [
                { label: Translation.tr("Sort by name"), value: "name" },
                { label: Translation.tr("Sort by size"), value: "size" },
                { label: Translation.tr("Recently installed"), value: "recent" }
            ]
            delegate: SettingsRadioRow {
                required property var modelData
                text: modelData.label
                checked: page.sortBy === modelData.value
                onClicked: {
                    page.sortBy = modelData.value;
                    page.created = page.firstChunk;
                    sortDialog.close();
                }
            }
        }
    }
}
