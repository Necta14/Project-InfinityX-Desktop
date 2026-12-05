//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1
//@ pragma Env II_THEME_DRYRUN=1

// Development tool: shows the Appearance → Theme picker in a plain window, so it can be captured
// headless (layer-shell surfaces do not start in a test compositor). II_THEME_DRYRUN keeps Enter / E
// from running switchwall.sh (it would rewrite the live palette in ~/.local/state).
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.modules.common
import qs.modules.ii.themePicker

ApplicationWindow {
    visible: true
    width: 1280
    height: 720
    color: "#000000"
    onClosing: Qt.quit()

    Image {
        anchors.fill: parent
        source: Qt.resolvedUrl(Config.options.background.wallpaperPath)
        fillMode: Image.PreserveAspectCrop
    }
    ThemePickerContent {
        anchors.fill: parent
        onCloseRequested: Qt.quit()
    }
}
