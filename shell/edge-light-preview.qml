//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic

// Headless preview of the edge light effect in a 16:9 rectangle (run with shot-settings.sh,
// SHOT_QML=edge-light-preview.qml). Env hooks:
//   II_EDGELIGHT_PROGRESS=0..1   freeze the effect at that progress (unset: it plays in a loop)
//   II_EDGELIGHT_STYLE=default|rounded   II_EDGELIGHT_EFFECT=none|breathing|wave|sparkle|chase|comet
//   II_EDGELIGHT_COLOR=accent|wallpaper|rainbow|custom   II_EDGELIGHT_STROKE=<px>

import QtQuick
import QtQuick.Controls
import QtQuick.Window
import Quickshell
import qs.modules.common
import qs.modules.ii.edgeLight

ApplicationWindow {
    id: win
    visible: true
    width: 640
    height: 360
    color: Appearance.m3colors.m3background

    readonly property string progressEnv: Quickshell.env("II_EDGELIGHT_PROGRESS") ?? ""

    EdgeLightEffect {
        anchors.fill: parent
        style: Quickshell.env("II_EDGELIGHT_STYLE") || "default"
        effect: Quickshell.env("II_EDGELIGHT_EFFECT") || "none"
        colorMode: Quickshell.env("II_EDGELIGHT_COLOR") || "accent"
        customColor: "#ff4081"
        strokeWidth: Number(Quickshell.env("II_EDGELIGHT_STROKE") || 8)
        frozenProgress: win.progressEnv.length > 0 ? Number(win.progressEnv) : -1
        loop: true
        Component.onCompleted: if (!frozen) play()
    }
}
