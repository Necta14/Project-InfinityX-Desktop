import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * The phone's Colors sheet as a page: "Wallpaper colors" (the scheme types the shell can make from
 * the wallpaper) and "Basic colors" (the phone's preset seeds), the dark theme switch and the
 * shell's other colour options. Picking a swatch applies it through switchwall.sh, on click only.
 * The swatch colors come from scripts/colors/scheme-preview.py (read-only) a moment after the page shows.
 * Headless hooks (display only, nothing is applied): II_COLORS_TAB=basic|wallpaper opens a tab,
 * II_COLORS_SELECT=<scheme type | #RRGGBB> draws that swatch as selected.
 */
ContentPage {
    id: page
    forceWidth: true

    readonly property string switchScript: Directories.wallpaperSwitchScriptPath
    readonly property string previewTool: Quickshell.shellPath("scripts/colors/scheme-preview.py")
    readonly property string python: `${FileUtils.trimFileProtocol(Directories.state)}/.venv/bin/python`
    readonly property string modeKey: Appearance.m3colors.darkmode ? "dark" : "light"
    readonly property string modeFlag: Appearance.m3colors.darkmode ? "dark" : "light"
    readonly property var palette: Config.options.appearance.palette
    readonly property string accent: (palette.accentColor ?? "").replace("#", "").toUpperCase()
    readonly property string hookSelect: Quickshell.env("II_COLORS_SELECT") ?? ""
    readonly property string wallpaperPath: {
        const path = Config.options.background.wallpaperPath;
        return /\.(mp4|webm|mkv|avi|mov)$/i.test(path) ? Config.options.background.thumbnailPath : path;
    }

    property string tab: (Quickshell.env("II_COLORS_TAB") ?? "") || (accent.length > 0 ? "basic" : "wallpaper")
    property var computed: ({ auto: "", wallpaper: {}, seeds: {} })

    // The phone's scheme variants first (Soft, Neutral, Bright, Bold), then the rest the shell can make
    readonly property var variants: [
        { id: "auto", name: Translation.tr("Auto") },
        { id: "scheme-tonal-spot", name: Translation.tr("Soft") },
        { id: "scheme-neutral", name: Translation.tr("Neutral") },
        { id: "scheme-vibrant", name: Translation.tr("Bright") },
        { id: "scheme-expressive", name: Translation.tr("Bold") },
        { id: "scheme-monochrome", name: Translation.tr("Monochrome") },
        { id: "scheme-fruit-salad", name: Translation.tr("Fruit Salad") },
        { id: "scheme-rainbow", name: Translation.tr("Rainbow") },
        { id: "scheme-content", name: Translation.tr("Content") },
        { id: "scheme-fidelity", name: Translation.tr("Fidelity") }
    ]
    // The phone's 28 preset colors (ThemePicker themes stub): name, seed, scheme type
    readonly property var presets: [
        { name: Translation.tr("Classic"), hex: "1A73E8", type: "scheme-tonal-spot" },
        { name: Translation.tr("Fog"), hex: "D9E3DC", type: "scheme-tonal-spot" },
        { name: Translation.tr("Lavender"), hex: "81A0F4", type: "scheme-expressive" },
        { name: Translation.tr("Berry"), hex: "FF5661", type: "scheme-vibrant" },
        { name: Translation.tr("Porcelain"), hex: "CFC6B4", type: "scheme-neutral" },
        { name: Translation.tr("Obsidian"), hex: "404945", type: "scheme-neutral" },
        { name: Translation.tr("Moonstone"), hex: "9A9EAD", type: "scheme-neutral" },
        { name: Translation.tr("Jade"), hex: "B6CF90", type: "scheme-tonal-spot" },
        { name: Translation.tr("Iris"), hex: "BAC3FF", type: "scheme-expressive" },
        { name: Translation.tr("Lemongrass"), hex: "DDEB78", type: "scheme-expressive" },
        { name: Translation.tr("Indigo"), hex: "6F9BFF", type: "scheme-vibrant" },
        { name: Translation.tr("Peony"), hex: "FF6F7F", type: "scheme-vibrant" },
        { name: Translation.tr("Carbon"), hex: "0A8758", type: "scheme-tonal-spot" },
        { name: Translation.tr("Paper"), hex: "746BC1", type: "scheme-tonal-spot" },
        { name: Translation.tr("Sun"), hex: "A66800", type: "scheme-tonal-spot" },
        { name: Translation.tr("Monochromatic"), hex: "333333", type: "scheme-monochrome" },
        { name: Translation.tr("Red"), hex: "FFB2B5", type: "scheme-rainbow" },
        { name: Translation.tr("Orange"), hex: "FFB868", type: "scheme-rainbow" },
        { name: Translation.tr("Yellow"), hex: "E9C44A", type: "scheme-rainbow" },
        { name: Translation.tr("Green"), hex: "BAF293", type: "scheme-rainbow" },
        { name: Translation.tr("Blue"), hex: "96CBFF", type: "scheme-rainbow" },
        { name: Translation.tr("Purple"), hex: "CBBFFF", type: "scheme-rainbow" },
        { name: Translation.tr("Magenta"), hex: "F5ACFB", type: "scheme-rainbow" },
        { name: Translation.tr("Yellow and red"), hex: "FFEEB2", type: "scheme-fruit-salad" },
        { name: Translation.tr("Green and orange"), hex: "CCEE99", type: "scheme-fruit-salad" },
        { name: Translation.tr("Blue and green"), hex: "B1EBFF", type: "scheme-fruit-salad" },
        { name: Translation.tr("Light purple and blue"), hex: "EBDCFF", type: "scheme-fruit-salad" },
        { name: Translation.tr("Pink and indigo"), hex: "FFD8EB", type: "scheme-fruit-salad" }
    ]

    // Four swatch colors (TL, TR, BL, BR) from the roles of a computed scheme
    function quadrants(roles, fallback) {
        const r = roles?.[modeKey];
        if (!r) return fallback;
        return [r.primary, r.primary, r.secondary, r.tertiary];
    }
    readonly property var livePalette: [Appearance.colors.colPrimary, Appearance.colors.colPrimary, Appearance.colors.colSecondary, Appearance.colors.colTertiary]

    function variantColors(id) {
        const type = id === "auto" ? computed.auto : id;
        return quadrants(computed.wallpaper[type], livePalette);
    }
    function presetColors(preset) {
        const seed = `#${preset.hex}`;
        return quadrants(computed.seeds[`${seed}:${preset.type}`], [seed, seed, seed, seed]);
    }
    function variantSelected(id) {
        if (hookSelect.length > 0) return hookSelect === id;
        return accent.length === 0 && palette.type === id;
    }
    function presetSelected(preset) {
        if (hookSelect.length > 0) return hookSelect.replace("#", "").toUpperCase() === preset.hex;
        return accent === preset.hex && palette.type === preset.type;
    }
    readonly property string selectedName: {
        if (tab === "wallpaper") {
            const hit = variants.find(v => variantSelected(v.id));
            return hit ? hit.name : "";
        }
        const hit = presets.find(p => presetSelected(p));
        return hit ? hit.name : Translation.tr("None selected");
    }

    // Applying: the config first, the script a moment later so its own edit of config.json comes last
    property var pending: []
    function applyScheme(type, hex) {
        palette.type = type;
        palette.accentColor = hex.length > 0 ? `#${hex}` : "";
        pending = hex.length > 0
            ? [switchScript, "--color", hex, "--type", type, "--mode", modeFlag, "--noswitch"]
            : [switchScript, "--color", "clear", "--type", type, "--mode", modeFlag, "--noswitch"];
        applyTimer.restart();
    }
    function applyMode(dark) {
        Quickshell.execDetached([switchScript, "--mode", dark ? "dark" : "light", "--noswitch"]);
    }
    Timer {
        id: applyTimer
        interval: 250
        onTriggered: Quickshell.execDetached(page.pending)
    }

    // Swatch colors are computed after the page is on screen
    Timer {
        running: true
        interval: 50
        onTriggered: previewProc.running = true
    }
    Process {
        id: previewProc
        command: {
            const args = [page.python, page.previewTool];
            if (page.wallpaperPath.length > 0) args.push("--image", page.wallpaperPath);
            page.presets.forEach(p => args.push("--seed", `#${p.hex}:${p.type}`));
            return args;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.computed = JSON.parse(text);
                } catch (e) {}
            }
        }
    }

    component SwatchCard: Rectangle {
        readonly property bool drawsOwnSegment: true
        default property alias content: inner.data
        Layout.fillWidth: true
        implicitHeight: inner.implicitHeight + 40
        radius: Appearance.shape.extraLarge
        color: Appearance.colors.colSettingsCard
        ColumnLayout {
            id: inner
            anchors {
                fill: parent
                margins: 20
            }
            spacing: 12
        }
    }

    SettingsFilterChips {
        options: [
            { label: Translation.tr("Wallpaper colors"), value: "wallpaper", icon: "wallpaper" },
            { label: Translation.tr("Basic colors"), value: "basic", icon: "palette" }
        ]
        current: page.tab
        onSelected: value => page.tab = value
    }

    ContentSection {
        title: page.tab === "wallpaper" ? Translation.tr("Your wallpaper colors") : Translation.tr("Other colors")

        SwatchCard {
            Flow {
                Layout.fillWidth: true
                spacing: 2
                Repeater {
                    model: page.tab === "wallpaper" ? page.variants : []
                    delegate: ColumnLayout {
                        id: variantCell
                        required property var modelData
                        spacing: 3
                        ColorSwatch {
                            Layout.alignment: Qt.AlignHCenter
                            cell: 68
                            colors: page.variantColors(variantCell.modelData.id)
                            selected: page.variantSelected(variantCell.modelData.id)
                            onClicked: page.applyScheme(variantCell.modelData.id, "")
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            text: variantCell.modelData.name
                            font.pixelSize: Appearance.typescale.labelSmall.size
                            font.weight: page.variantSelected(variantCell.modelData.id) ? Font.DemiBold : Font.Normal
                            opacity: page.variantSelected(variantCell.modelData.id) ? 1 : 0.7
                            color: Appearance.colors.colOnSurface
                            Behavior on opacity {
                                NumberAnimation { duration: 200 }
                            }
                        }
                    }
                }
                Repeater {
                    model: page.tab === "basic" ? page.presets : []
                    delegate: ColorSwatch {
                        id: presetCell
                        required property var modelData
                        colors: page.presetColors(presetCell.modelData)
                        selected: page.presetSelected(presetCell.modelData)
                        onClicked: page.applyScheme(presetCell.modelData.type, presetCell.modelData.hex)
                        StyledToolTip {
                            text: presetCell.modelData.name
                        }
                    }
                }
            }
            StyledText {
                Layout.fillWidth: true
                text: page.tab === "wallpaper"
                    ? Translation.tr("Colors made from your wallpaper. Style: %1").arg(page.selectedName)
                    : Translation.tr("Color: %1").arg(page.selectedName)
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: Appearance.colors.colOnSurfaceVariant
                elide: Text.ElideRight
            }
        }
    }

    ContentSection {
        ConfigSwitch {
            id: darkSwitch
            text: Translation.tr("Dark theme")
            StyledToolTip {
                text: Translation.tr("Dark surfaces for the shell and for apps that follow its colors")
            }
            // Only a click applies it (the state follows the real theme, whoever changes it)
            Connections {
                target: darkSwitch
                function onClicked() {
                    page.applyMode(!Appearance.m3colors.darkmode);
                }
            }
            Binding {
                target: darkSwitch
                property: "checked"
                value: Appearance.m3colors.darkmode
            }
        }
    }

    ContentSection {
        title: Translation.tr("Options")

        ConfigSwitch {
            text: Translation.tr("Transparency")
            checked: Config.options.appearance.transparency.enable
            onCheckedChanged: Config.options.appearance.transparency.enable = checked
            StyledToolTip {
                text: Translation.tr("See-through panels and windows of the shell")
            }
        }
        ConfigSwitch {
            text: Translation.tr("Color the shell and apps")
            checked: Config.options.appearance.wallpaperTheming.enableAppsAndShell
            onCheckedChanged: Config.options.appearance.wallpaperTheming.enableAppsAndShell = checked
            StyledToolTip {
                text: Translation.tr("Use the chosen colors in the shell and in GTK apps")
            }
        }
        ConfigSwitch {
            text: Translation.tr("Color Qt apps")
            checked: Config.options.appearance.wallpaperTheming.enableQtApps
            onCheckedChanged: Config.options.appearance.wallpaperTheming.enableQtApps = checked
            StyledToolTip {
                text: Translation.tr("Also color KDE and Qt apps")
            }
        }
        ConfigSwitch {
            text: Translation.tr("Color the terminal")
            checked: Config.options.appearance.wallpaperTheming.enableTerminal
            onCheckedChanged: Config.options.appearance.wallpaperTheming.enableTerminal = checked
            StyledToolTip {
                text: Translation.tr("Terminal colors follow the chosen colors")
            }
        }
    }
}
