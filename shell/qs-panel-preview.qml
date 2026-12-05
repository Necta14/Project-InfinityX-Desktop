//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_SCALE_FACTOR=1

// Development tool, not part of the shell: shows the right sidebar content (SidebarRightContent,
// the same component the real panel loads) in an ordinary window, so it can be screenshotted in a
// headless compositor where layer-shell is not available. See worktrees/shot-settings.sh (SHOT_QML).
// It reads the user's config but never writes it (Config.blockWrites); the options below are only
// overridden in memory, from environment variables:
//   QSP_IMAGE=<path>       picture for the panel background (turns the option on)
//   QSP_MODE=header|full   header picture or whole panel
//   QSP_DIM=<0-100>  QSP_HEADER=<px>
//   QSP_SHAPE=pill|rounded|square   QSP_COLS=<3-5>   QSP_ROWS=<n>
//   QSP_EDIT=1             open the tile editor overlay

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.ii.sidebarRight

ApplicationWindow {
    id: root
    visible: true
    width: Appearance.sizes.sidebarWidth + 20
    height: 940
    color: Appearance.m3colors.m3background

    function applyOverrides() {
        const o = Config.options.sidebar;
        const image = Quickshell.env("QSP_IMAGE") ?? "";
        if (image.length > 0) {
            o.quickPanel.background.imagePath = image;
            o.quickPanel.background.enable = true;
        }
        const mode = Quickshell.env("QSP_MODE") ?? "";
        if (mode.length > 0) o.quickPanel.background.fullPanel = mode === "full";
        const dim = Quickshell.env("QSP_DIM") ?? "";
        if (dim.length > 0) o.quickPanel.background.dim = Number(dim);
        const header = Quickshell.env("QSP_HEADER") ?? "";
        if (header.length > 0) o.quickPanel.background.headerHeight = Number(header);
        const shape = Quickshell.env("QSP_SHAPE") ?? "";
        if (shape.length > 0) o.quickToggles.android.tileShape = shape;
        const cols = Quickshell.env("QSP_COLS") ?? "";
        if (cols.length > 0) o.quickToggles.android.tileColumns = Number(cols);
        const rows = Quickshell.env("QSP_ROWS") ?? "";
        if (rows.length > 0) o.quickToggles.android.maxRowsPerPage = Number(rows);
        if ((Quickshell.env("QSP_EDIT") ?? "") === "1") content.editMode = true;
    }

    Component.onCompleted: {
        Config.blockWrites = true;
        MaterialThemeLoader.reapplyTheme();
        if (Config.ready) applyOverrides();
    }
    Connections {
        target: Config
        function onReadyChanged() {
            if (Config.ready) root.applyOverrides();
        }
    }

    SidebarRightContent {
        id: content
        x: 10
        y: 10
        width: Appearance.sizes.sidebarWidth - Appearance.sizes.hyprlandGapsOut * 2
        height: root.height - 20
    }
}
