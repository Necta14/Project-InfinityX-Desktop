pragma ComponentBehavior: Bound

// Start menu on Super: a centered M3 card with Omarchy's "Go…" structure (Apps, Learn, Appearance,
// Trigger, Setup, Install, Remove, Update, About, System). Tree in StartMenuModel.js.
// Type to search the whole tree (and apps) from the root; arrows/Enter/Esc/Left to navigate.

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import "StartMenuModel.js" as Model

Scope {
    id: root

    // Which of the commands the menu's items need are installed: checked once, items without
    // their command are hidden (see `needs` in StartMenuModel.js)
    property int toolsRevision: 0
    Process {
        running: true
        command: ["bash", "-c", 'for c in "$@"; do command -v "$c" >/dev/null 2>&1 || echo "$c"; done', "check"].concat(Model.neededCommands())
        stdout: StdioCollector {
            onStreamFinished: {
                Model.setMissing(text.split("\n").filter(c => c.length > 0));
                root.toolsRevision++;
            }
        }
    }

    function open(menuId: string): void {
        root.pendingMenu = menuId || "root";
        GlobalStates.startMenuOpen = true;
    }
    function close(): void {
        GlobalStates.startMenuOpen = false;
    }
    function toggle(): void {
        if (GlobalStates.startMenuOpen)
            close();
        else
            open("root");
    }
    property string pendingMenu: "root"

    IpcHandler {
        target: "startMenu"
        function toggle(): void { root.toggle(); }
        function open(): void { root.open("root"); }
        function openMenu(menu: string): void { root.open(menu); }
        function close(): void { root.close(); }
    }

    GlobalShortcut {
        name: "startMenuToggle"
        description: "Toggle the start menu"
        onPressed: root.toggle()
    }

    Loader {
        id: loader
        active: GlobalStates.startMenuOpen

        sourceComponent: PanelWindow {
            id: win
            readonly property HyprlandMonitor monitor: Hyprland.focusedMonitor
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? null
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell:startMenu"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            color: "transparent"
            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            // ---------------------------------------------------------------- state
            property var stack: ["root"]
            Component.onCompleted: {
                // Opened straight into a submenu (ipc openMenu): keep the real path so Back works
                const ids = [];
                let cur = root.pendingMenu;
                while (cur && cur !== "root" && Model.find(cur)) {
                    ids.unshift(cur);
                    cur = Model.parentOf(cur);
                }
                if (ids.length)
                    stack = ["root"].concat(ids);
            }
            readonly property string menuId: stack[stack.length - 1]
            property string view: "menu" // "menu" | "apps" | "keybindings"
            property string query: ""
            property int current: 0
            property bool forward: true

            readonly property int cardWidth: view === "keybindings" ? 680 : view === "apps" ? 440 : 340
            readonly property int rowHeight: 44
            readonly property int maxRows: 10

            readonly property string prompt: {
                if (view === "apps")
                    return Translation.tr("%1…").arg(Translation.tr("Apps"));
                if (view === "keybindings")
                    return Translation.tr("%1…").arg(Translation.tr("Keybindings"));
                return Translation.tr("%1…").arg(Model.title(menuId, Translation.tr));
            }

            function enter(id: string): void {
                win.forward = true;
                win.stack = win.stack.concat([id]);
                win.view = "menu";
                win.resetQuery();
            }
            function openView(v: string): void {
                win.forward = true;
                win.stack = win.stack.concat(["__" + v]);
                win.view = v;
                win.resetQuery();
            }
            function back(): void {
                if (win.stack.length <= 1) {
                    root.close();
                    return;
                }
                win.forward = false;
                win.stack = win.stack.slice(0, -1);
                win.view = win.menuId.startsWith("__") ? win.menuId.slice(2) : "menu";
                win.resetQuery();
            }
            function resetQuery(): void {
                win.query = "";
                field.text = "";
                win.current = 0;
            }

            // ---------------------------------------------------------------- rows
            function itemRow(it: var, withPath: bool): var {
                return {
                    kind: "item",
                    ref: it,
                    label: Translation.tr(it.label),
                    icon: it.icon,
                    detail: withPath ? Model.path(it.id, Translation.tr) : "",
                    submenu: Model.isMenu(it) || !!it.view,
                    disabled: !!it.soon,
                    trailing: it.soon ? Translation.tr("Coming soon") : ""
                };
            }
            function appRow(app: var): var {
                return {
                    kind: "app",
                    ref: app,
                    label: app.name,
                    appIcon: app.icon,
                    detail: app.genericName || "",
                    submenu: false,
                    disabled: false,
                    trailing: ""
                };
            }
            function allApps(): var {
                return Array.from(DesktopEntries.applications.values)
                    .filter(a => !a.noDisplay)
                    .sort((a, b) => a.name.localeCompare(b.name));
            }

            readonly property var rows: {
                root.toolsRevision; // re-evaluate when the installed-commands check answers
                const q = win.query.trim();
                if (win.view === "apps") {
                    const apps = q ? AppSearch.fuzzyQuery(q) : win.allApps();
                    return apps.map(a => win.appRow(a));
                }
                if (win.view === "keybindings") {
                    const ql = q.toLowerCase();
                    return HyprlandKeybinds.keybinds
                        .filter(b => b.has_description && !b.key.startsWith("switch:"))
                        .map(b => ({ kind: "bind", label: Model.bindText(b), detail: b.description, submenu: false, disabled: false, trailing: "" }))
                        .filter(r => !ql || r.label.toLowerCase().includes(ql) || r.detail.toLowerCase().includes(ql));
                }
                if (!q)
                    return Model.children(win.menuId).map(it => win.itemRow(it, false));
                if (win.menuId === "root") {
                    const found = Model.search(q, Translation.tr).map(it => win.itemRow(it, true));
                    const apps = AppSearch.fuzzyQuery(q).slice(0, 6).map(a => win.appRow(a));
                    return found.concat(apps);
                }
                const ql = q.toLowerCase();
                return Model.children(win.menuId)
                    .filter(it => Translation.tr(it.label).toLowerCase().includes(ql))
                    .map(it => win.itemRow(it, false));
            }
            onRowsChanged: win.current = Math.min(win.current, Math.max(0, rows.length - 1))

            function isChecked(it: var): bool {
                switch (it?.fn) {
                case "toggleBar": return GlobalStates.barOpen;
                case "toggleDock": return Config.options.dock.enable;
                case "toggleNightLight": return Hyprsunset.temperatureActive;
                case "toggleDnd": return Notifications.silent;
                default: return false;
                }
            }

            // ---------------------------------------------------------------- actions
            function activate(index: int): void {
                const row = win.rows[index];
                if (!row || row.disabled)
                    return;
                if (row.kind === "app") {
                    row.ref.execute();
                    root.close();
                    return;
                }
                if (row.kind === "bind")
                    return;
                const it = row.ref;
                if (it.view) {
                    win.openView(it.view);
                    return;
                }
                if (Model.isMenu(it)) {
                    if (win.query && win.menuId === "root") {
                        // From a search result: rebuild the path so Back walks up the real tree
                        const ids = [];
                        let cur = it.id;
                        while (cur !== "root") {
                            ids.unshift(cur);
                            cur = Model.parentOf(cur);
                        }
                        win.forward = true;
                        win.stack = ["root"].concat(ids);
                        win.view = "menu";
                        win.resetQuery();
                        return;
                    }
                    win.enter(it.id);
                    return;
                }
                if (it.fn) {
                    switch (it.fn) {
                    case "toggleBar": GlobalStates.barOpen = !GlobalStates.barOpen; break;
                    case "toggleDock": Config.options.dock.enable = !Config.options.dock.enable; break;
                    case "toggleNightLight": Hyprsunset.toggleTemperature(); break;
                    case "toggleDnd": Notifications.silent = !Notifications.silent; break;
                    case "cycleFan": Fan.cycle(); break;
                    }
                    return; // toggles keep the menu open so the check mark updates
                }
                // Launch first, close last: closing destroys this window (Loader), and with it
                // everything reachable through `win`.
                if (it.cmd)
                    Quickshell.execDetached(["bash", "-c", it.cmd]);
                else if (it.term)
                    // The prompt goes in as $1 so a translation can never break the shell quoting.
                    Quickshell.execDetached(["kitty", "--class", "infinityx-term", "bash", "-c",
                        it.term + '; echo; read -rp "$1"', "infinityx-term", Translation.tr("Done. Press Enter to close") + " "]);
                else if (it.global)
                    Quickshell.execDetached(["bash", "-c", `sleep 0.15; hyprctl dispatch 'hl.dsp.global("quickshell:${it.global}")'`]);
                else if (it.state)
                    GlobalStates[it.state] = !GlobalStates[it.state];
                root.close();
            }

            // ---------------------------------------------------------------- UI
            MouseArea { // click outside closes
                anchors.fill: parent
                onClicked: root.close()
            }

            Rectangle {
                id: card
                anchors.centerIn: parent
                width: win.cardWidth
                height: header.height + listView.height + 24
                radius: Appearance.shape.extraLarge
                color: Appearance.m3colors.m3surfaceContainer
                border.width: 1
                border.color: Appearance.colors.colOutlineVariant
                clip: true

                Behavior on width {
                    animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                }
                Behavior on height {
                    animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
                }

                // open animation
                scale: 0.94
                opacity: 0
                Component.onCompleted: { scale = 1; opacity = 1; }
                Behavior on scale {
                    animation: Appearance.animation.elementMoveEnter.numberAnimation.createObject(this)
                }
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }

                MouseArea { anchors.fill: parent } // clicks inside don't close

                // Header: back arrow + search field whose placeholder is the menu title ("Go…")
                RowLayout {
                    id: header
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                        topMargin: 14
                        leftMargin: 14
                        rightMargin: 14
                    }
                    height: 40
                    spacing: 6

                    RippleButton {
                        visible: win.stack.length > 1
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        buttonRadius: Appearance.rounding.full
                        onClicked: win.back()
                        contentItem: MaterialSymbol {
                            anchors.centerIn: parent
                            text: "arrow_back"
                            iconSize: Appearance.font.pixelSize.larger
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                    }

                    TextInput {
                        id: field
                        Layout.fillWidth: true
                        Layout.leftMargin: win.stack.length > 1 ? 0 : 6
                        focus: true
                        color: Appearance.colors.colOnSurface
                        selectionColor: Appearance.colors.colPrimary
                        font.family: Appearance.font.family.main
                        font.pixelSize: Appearance.font.pixelSize.normal
                        verticalAlignment: TextInput.AlignVCenter
                        clip: true
                        onTextChanged: {
                            win.query = text;
                            win.current = 0;
                        }

                        StyledText {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: field.text.length === 0
                            text: win.prompt
                            color: Appearance.colors.colSubtext
                            font.pixelSize: Appearance.font.pixelSize.normal
                        }

                        Keys.onPressed: event => {
                            const n = win.rows.length;
                            switch (event.key) {
                            case Qt.Key_Down:
                            case Qt.Key_Tab:
                                if (n) win.current = (win.current + 1) % n;
                                break;
                            case Qt.Key_Up:
                            case Qt.Key_Backtab:
                                if (n) win.current = (win.current - 1 + n) % n;
                                break;
                            case Qt.Key_PageDown:
                                win.current = Math.min(n - 1, win.current + win.maxRows);
                                break;
                            case Qt.Key_PageUp:
                                win.current = Math.max(0, win.current - win.maxRows);
                                break;
                            case Qt.Key_Return:
                            case Qt.Key_Enter:
                                win.activate(win.current);
                                break;
                            case Qt.Key_Right:
                                if (field.text.length > 0 && field.cursorPosition < field.text.length) {
                                    event.accepted = false;
                                    return;
                                }
                                if (win.rows[win.current]?.submenu)
                                    win.activate(win.current);
                                break;
                            case Qt.Key_Left:
                                if (field.text.length > 0) {
                                    event.accepted = false;
                                    return;
                                }
                                win.back();
                                break;
                            case Qt.Key_Backspace:
                                if (field.text.length > 0) {
                                    event.accepted = false;
                                    return;
                                }
                                win.back();
                                break;
                            case Qt.Key_Escape:
                                if (field.text.length > 0)
                                    win.resetQuery();
                                else
                                    win.back();
                                break;
                            default:
                                event.accepted = false;
                                return;
                            }
                            event.accepted = true;
                        }
                    }
                }

                ListView {
                    id: listView
                    anchors {
                        top: header.bottom
                        left: parent.left
                        right: parent.right
                        topMargin: 6
                        leftMargin: 10
                        rightMargin: 10
                    }
                    height: Math.max(win.rowHeight, Math.min(win.rows.length, win.maxRows) * win.rowHeight)
                    clip: true
                    model: win.rows
                    currentIndex: win.current
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: 0
                    keyNavigationEnabled: false

                    // slide in on every menu change
                    property real slide: 0
                    transform: Translate { x: listView.slide }
                    Connections {
                        target: win
                        function onStackChanged() {
                            listView.slide = win.forward ? 24 : -24;
                            listView.opacity = 0;
                            slideIn.restart();
                        }
                    }
                    ParallelAnimation {
                        id: slideIn
                        NumberAnimation { target: listView; property: "slide"; to: 0; duration: Appearance.animation.elementMoveFast.duration; easing.type: Easing.OutCubic }
                        NumberAnimation { target: listView; property: "opacity"; to: 1; duration: Appearance.animation.elementMoveFast.duration; easing.type: Easing.OutCubic }
                    }

                    StyledText {
                        anchors.centerIn: parent
                        visible: win.rows.length === 0
                        text: win.view === "keybindings" && HyprlandKeybinds.keybinds.length === 0
                            ? Translation.tr("Loading…") : Translation.tr("Nothing found")
                        color: Appearance.colors.colSubtext
                    }

                    delegate: Item {
                        id: rowItem
                        required property int index
                        required property var modelData
                        readonly property bool selected: index === win.current
                        readonly property bool isBind: modelData.kind === "bind"
                        width: ListView.view.width
                        height: win.rowHeight

                        Rectangle {
                            anchors.fill: parent
                            anchors.topMargin: 2
                            anchors.bottomMargin: 2
                            radius: Appearance.rounding.normal
                            color: rowItem.selected ? Appearance.colors.colSecondaryContainer : "transparent"
                            Behavior on color {
                                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: rowItem.modelData.disabled || rowItem.isBind ? Qt.ArrowCursor : Qt.PointingHandCursor
                            onEntered: win.current = rowItem.index
                            onClicked: {
                                win.current = rowItem.index;
                                win.activate(rowItem.index);
                                field.forceActiveFocus();
                            }
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 12
                            opacity: rowItem.modelData.disabled ? 0.45 : 1

                            // icon: Material symbol, or the app's own icon
                            Item {
                                visible: !rowItem.isBind
                                Layout.preferredWidth: 22
                                Layout.preferredHeight: 22
                                MaterialSymbol {
                                    anchors.centerIn: parent
                                    visible: rowItem.modelData.kind === "item"
                                    text: rowItem.modelData.icon ?? ""
                                    iconSize: 20
                                    fill: rowItem.selected ? 1 : 0
                                    color: rowItem.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurfaceVariant
                                }
                                IconImage {
                                    anchors.fill: parent
                                    visible: rowItem.modelData.kind === "app"
                                    source: visible ? Quickshell.iconPath(AppSearch.guessIcon(rowItem.modelData.appIcon), "image-missing") : ""
                                    implicitSize: 22
                                }
                            }

                            // keybindings: "SUPER + K"  → description
                            StyledText {
                                visible: rowItem.isBind
                                Layout.preferredWidth: 260
                                elide: Text.ElideRight
                                text: rowItem.modelData.label
                                font.family: Appearance.font.family.monospace
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: rowItem.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurface
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: rowItem.isBind ? "→  " + rowItem.modelData.detail : rowItem.modelData.label
                                    font.pixelSize: Appearance.font.pixelSize.normal
                                    color: rowItem.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colOnSurface
                                }
                                StyledText {
                                    visible: !rowItem.isBind && (rowItem.modelData.detail ?? "").length > 0
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: rowItem.modelData.detail ?? ""
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    color: Appearance.colors.colSubtext
                                }
                            }

                            StyledText {
                                visible: (rowItem.modelData.trailing ?? "").length > 0
                                text: rowItem.modelData.trailing ?? ""
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colSubtext
                            }
                            MaterialSymbol {
                                visible: rowItem.modelData.kind === "item" && win.isChecked(rowItem.modelData.ref)
                                text: "check"
                                iconSize: 18
                                color: Appearance.colors.colPrimary
                            }
                            MaterialSymbol {
                                visible: rowItem.modelData.submenu
                                text: "chevron_right"
                                iconSize: 20
                                color: rowItem.selected ? Appearance.colors.colOnSecondaryContainer : Appearance.colors.colSubtext
                            }
                        }
                    }
                }
            }
        }
    }
}
