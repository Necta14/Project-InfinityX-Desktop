//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
//@ pragma Env QT_SCALE_FACTOR=1

// Development tool, not part of the shell: one Settings page alone in a plain window, scrolled
// after it has laid out (settings.qml applies II_SETTINGS_SCROLL too early for pages whose rows
// appear after load). Use with shot-settings.sh (SHOT_QML=settings-page-preview.qml):
//   II_PREVIEW_PAGE=<page file name without .qml>  II_PREVIEW_ARGS='<json>'  II_PREVIEW_SCROLL=<px>

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.modules.common
import qs.modules.settings

ApplicationWindow {
    visible: true
    width: 1280
    height: 720
    color: Appearance.m3colors.m3background

    Loader {
        id: loader
        anchors.fill: parent
        source: Qt.resolvedUrl(`modules/settings/${Quickshell.env("II_PREVIEW_PAGE")}.qml`)
        onLoaded: {
            try { item.pageArgs = JSON.parse(Quickshell.env("II_PREVIEW_ARGS") ?? "{}"); } catch (e) {}
            item.width = width;
            item.height = height;
        }
    }
    Timer {
        interval: 1500
        running: true
        onTriggered: loader.item.contentY = Number(Quickshell.env("II_PREVIEW_SCROLL") ?? 0)
    }
}
