import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * The phone's wallpaper preview, adapted: a large preview of the picture (`pageArgs.path`) with
 * the Desktop / Lock screen toggle showing the clock over it, an info action with the file's
 * details, and "Set wallpaper", which applies it through the shell's own switch script
 * (Wallpapers.apply, the call the wallpaper selector makes) and goes back.
 * Headless hooks (display only): II_PREVIEW_SIDE=lock opens on the lock screen, II_PREVIEW_INFO=1 opens the info.
 */
ContentPage {
    id: page
    forceWidth: true

    signal goBack()

    readonly property string path: pageArgs?.path ?? ""
    readonly property string fileName: path.slice(path.lastIndexOf("/") + 1)
    property string side: (Quickshell.env("II_PREVIEW_SIDE") ?? "") === "lock" ? "lock" : "desktop"
    property bool infoOpen: (Quickshell.env("II_PREVIEW_INFO") ?? "") === "1"
    property string sizeText: ""
    property string resolutionText: ""
    property string formatText: ""

    function formatBytes(bytes) {
        if (bytes >= 1048576) return `${(bytes / 1048576).toFixed(1)} MB`;
        if (bytes >= 1024) return `${Math.round(bytes / 1024)} KB`;
        return `${bytes} B`;
    }

    // File details, asked for after the page is on screen
    Timer {
        running: page.path.length > 0
        interval: 50
        onTriggered: infoProc.running = true
    }
    Process {
        id: infoProc
        command: ["bash", "-c", 'stat -c %s "$1"; identify -format "%w x %h %m\\n" "$1[0]" 2>/dev/null | head -n 1', "info", page.path]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length > 0 && lines[0].length > 0) page.sizeText = page.formatBytes(Number(lines[0]));
                if (lines.length > 1) {
                    const match = lines[1].match(/^(\d+ x \d+) (\S+)/);
                    if (match) {
                        page.resolutionText = match[1].replace(" x ", " × ");
                        page.formatText = match[2];
                    }
                }
            }
        }
    }

    SettingsFilterChips {
        options: [
            { label: Translation.tr("Desktop"), value: "desktop", icon: "desktop_windows" },
            { label: Translation.tr("Lock screen"), value: "lock", icon: "lock" }
        ]
        current: page.side
        onSelected: value => page.side = value
    }

    StylePreviewCard {
        Layout.fillWidth: true
        Layout.maximumWidth: 600 // keeps the info and the button on the first screen
        Layout.alignment: Qt.AlignHCenter
        kind: page.side
        wallpaperPath: page.path
        decodeWidth: 1280
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        M3Button {
            variant: page.infoOpen ? "filled" : "tonal"
            iconName: "info"
            label: Translation.tr("Info")
            onClicked: page.infoOpen = !page.infoOpen
        }
        StyledText {
            Layout.fillWidth: true
            text: page.fileName
            elide: Text.ElideMiddle
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    ContentSection {
        visible: page.infoOpen
        SegmentedRow {
            icon: "image"
            title: Translation.tr("File name")
            subtitle: page.fileName
            interactive: false
        }
        SegmentedRow {
            icon: "aspect_ratio"
            title: Translation.tr("Resolution")
            subtitle: page.resolutionText.length > 0 ? `${page.resolutionText}  ·  ${page.formatText}` : Translation.tr("Loading…")
            interactive: false
        }
        SegmentedRow {
            icon: "database"
            title: Translation.tr("Size")
            subtitle: page.sizeText.length > 0 ? page.sizeText : Translation.tr("Loading…")
            interactive: false
        }
    }

    M3Button {
        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        size: 56
        variant: "filled"
        iconName: "check"
        label: Translation.tr("Set wallpaper")
        enabled: page.path.length > 0
        onClicked: {
            Wallpapers.apply(page.path);
            page.goBack();
        }
    }
    SettingsFooter {
        text: Translation.tr("The picture is used on the desktop and on the lock screen. The shell's colors are made from it.")
    }
}
