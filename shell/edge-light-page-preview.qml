//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Headless view of the Edge light settings page on its own (it has no entry in settings.qml's
// `pages` yet). Hooks: II_SETTINGS_SCROLL=<px> scrolls the page, II_EDGELIGHT_PROGRESS freezes the preview.

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.modules.common
import qs.modules.settings

ApplicationWindow {
    visible: true
    width: 1000
    height: 720
    color: Appearance.m3colors.m3background

    EdgeLightConfig {
        anchors.fill: parent
        contentY: Number(Quickshell.env("II_SETTINGS_SCROLL") || 0)
    }
}
