//@ pragma UseQApplication
//@ pragma Env QS_NO_RELOAD_POPUP=1

// Development tool: the desktop clock on the wallpaper, in a plain 1280x720 window (the real
// widget lives on a layer-shell surface, which does not start in a headless test compositor).
//   II_CLOCK_STYLE   clock style to show (written to the config, so run this with XDG_CONFIG_HOME
//                    pointing at a copy of ~/.config/infinityx, never at the real one)
//   II_CLOCK_WALL   wallpaper path (written to the config copy too), e.g. a light one
//   II_CLOCK_XY      "x,y" position of the widget, free placement
//   II_CLOCK_OPT     "key=value,..." options of the custom styles (color, twoTone, size)
import QtQuick
import QtQuick.Controls
import Quickshell
import qs.modules.common
import qs.modules.ii.background.widgets.clock

ApplicationWindow {
    visible: true
    width: 1280
    height: 720
    color: "#000000"
    onClosing: Qt.quit()

    Image {
        anchors.fill: parent
        source: Config.options.background.wallpaperPath
        fillMode: Image.PreserveAspectCrop
    }
    // Created some time after the config finished loading, like the widget inside the shell's
    // Background (nothing changes the wallpaper path or `Config.ready` after that)
    property bool configSettled: false
    function applyEnv() {
        const clock = Config.options.background.widgets.clock;
        const wall = Quickshell.env("II_CLOCK_WALL") ?? "";
        if (wall.length > 0) Config.options.background.wallpaperPath = wall;
        const style = Quickshell.env("II_CLOCK_STYLE") ?? "";
        if (style.length > 0) clock.style = style;
        const xy = (Quickshell.env("II_CLOCK_XY") ?? "").split(",").map(Number);
        if (xy.length === 2 && !isNaN(xy[0])) {
            clock.placementStrategy = "free";
            clock.x = xy[0];
            clock.y = xy[1];
        }
        for (const pair of (Quickshell.env("II_CLOCK_OPT") ?? "").split(",")) {
            const [key, value] = pair.split("=");
            if (key === "color") clock.custom.color = value;
            if (key === "twoTone") clock.custom.twoTone = value === "true";
            if (key === "size") clock.custom.size = Number(value);
        }
    }
    Timer {
        interval: 2500
        running: Config.ready
        onTriggered: {
            applyEnv();
            configSettled = true;
        }
    }
    Loader {
        id: widgetLoader
        active: configSettled
        sourceComponent: ClockWidget {
        id: widget
        screenWidth: 1280
        screenHeight: 720
        scaledScreenWidth: 1280
        scaledScreenHeight: 720
        wallpaperScale: 1
        Component.onCompleted: console.log("CLOCKTEST colText", colText, "dominant", dominantColor)
        onColTextChanged: console.log("CLOCKTEST colText ->", colText, "dominant", dominantColor)
        }
    }
}
