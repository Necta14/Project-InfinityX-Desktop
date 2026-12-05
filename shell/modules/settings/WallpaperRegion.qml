import QtQuick
import Quickshell
import Quickshell.Io
import qs.modules.common

/**
 * The wallpaper under the desktop clock, found the way the real widget finds it
 * (AbstractBackgroundWidget: scripts/images/least_busy_region.py): the dominant color of the
 * calmest region, which decides the text color, and the region's center. Lets the settings
 * previews show the clock in the color it really gets.
 */
QtObject {
    id: root

    property string wallpaperPath: ""
    property int screenWidth: 1920
    property int screenHeight: 1080
    property color dominantColor: Appearance.colors.colLayer0 // until the script answers
    property real centerX: screenWidth / 2
    property real centerY: screenHeight / 2
    property bool ready: false

    onWallpaperPathChanged: {
        proc.running = false;
        proc.running = wallpaperPath.length > 0;
    }

    property Process proc: Process {
        running: root.wallpaperPath.length > 0
        command: [Quickshell.shellPath("scripts/images/least-busy-region-venv.sh") //
            , "--screen-width", root.screenWidth //
            , "--screen-height", root.screenHeight //
            , "--width", 300 //
            , "--height", 300 //
            , "--horizontal-padding", 200 //
            , "--vertical-padding", 200 //
            , root.wallpaperPath //
        ]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.length === 0) return;
                try {
                    const parsed = JSON.parse(text);
                    root.dominantColor = parsed.dominant_color || Appearance.colors.colLayer0;
                    root.centerX = parsed.center_x;
                    root.centerY = parsed.center_y;
                    root.ready = true;
                } catch (e) {
                    root.ready = false;
                }
            }
        }
    }
}
