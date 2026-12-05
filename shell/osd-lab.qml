//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_SCALE_FACTOR=1

// OSD lab: a gallery of alternative OSD styles, played with simulated values.
// It does not replace or touch the real OSD (modules/ii/onScreenDisplay).
// Launch through scripts/osdlab/osd-demo (lists styles, plays one or all).
// Direct: OSDLAB_STYLES=island qs -p ~/.config/quickshell/infinityx/osd-lab.qml

import QtQuick
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.osdlab

ShellRoot {
    Component.onCompleted: {
        Config.blockWrites = true; // read the user's config, never write it
        MaterialThemeLoader.reapplyTheme();
    }

    OsdLab {}
}
