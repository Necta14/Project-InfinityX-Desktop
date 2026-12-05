//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

// Development tool: shows LayeredWallpaper in a plain window, so the animated wallpaper can be
// checked without the shell (layer-shell surfaces do not start in a headless test compositor).
//   II_LAYERS_DIR   pack folder (manifest.json + level pictures)
//   II_LAYERS_TIME  start time in seconds;  II_LAYERS_FROZEN=1 keeps that frame
//   II_LAYERS_AMOUNT displacement strength
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.modules.ii.background

ApplicationWindow {
    visible: true
    width: 1280
    height: 720
    color: "#000000"
    onClosing: Qt.quit()

    LayeredWallpaper {
        anchors.fill: parent
        packDir: Quickshell.env("II_LAYERS_DIR") ?? ""
        time: Number(Quickshell.env("II_LAYERS_TIME") ?? 0)
        running: Quickshell.env("II_LAYERS_FROZEN") !== "1"
        amount: Number(Quickshell.env("II_LAYERS_AMOUNT") ?? 1)
    }
}
