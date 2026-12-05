import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/** Keyboard: layouts as Hyprland reports them (read-only), the on-screen keyboard and the cheat sheet. */
ContentPage {
    id: page
    forceWidth: true

    signal openLabel(string name, string label)

    property var names: ({}) // layout code -> description, from the xkb database
    property var variants: []
    readonly property var layouts: HyprlandXkb.layoutCodes
    readonly property string currentName: HyprlandXkb.currentLayoutName

    function describe(code, index) {
        const variant = page.variants[index] ?? "";
        const base = page.names[code] ?? code.toUpperCase();
        return variant.length > 0 ? `${base} (${variant})` : base;
    }

    Component.onCompleted: {
        xkbProc.running = true;
        devProc.running = true;
    }

    // Variants are per layout, in the same order as the layout list
    Process {
        id: devProc
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kb = JSON.parse(text).keyboards.find(k => k.main === true);
                    if (kb) page.variants = kb.variant.split(",");
                } catch (e) {
                    page.variants = [];
                }
            }
        }
    }
    Process {
        id: xkbProc
        command: ["cat", "/usr/share/X11/xkb/rules/base.lst"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                let inLayouts = false;
                text.split("\n").forEach(l => {
                    if (l.startsWith("!")) {
                        inLayouts = l.trim() === "! layout";
                        return;
                    }
                    const m = inLayouts ? l.match(/^\s*(\S+)\s+(.+)$/) : null;
                    if (m) out[m[1]] = m[2];
                });
                page.names = out;
            }
        }
    }

    ContentSection {
        title: Translation.tr("Layouts")

        SegmentedRow {
            visible: page.layouts.length === 0
            interactive: false
            title: Translation.tr("Loading…")
        }
        Repeater {
            model: page.layouts
            delegate: SegmentedRow {
                id: layoutRow
                required property string modelData
                required property int index
                interactive: false
                title: page.describe(modelData, index)
                subtitle: modelData.toUpperCase()
                highlighted: page.layouts.length > 1 && (page.names[modelData] ?? "") === page.currentName.split(" (")[0]
                // Marks the layout in use
                MaterialSymbol {
                    visible: layoutRow.highlighted
                    text: "check"
                    iconSize: 24
                    color: Appearance.colors.colPrimary
                }
            }
        }
    }

    ContentSection {
        title: Translation.tr("On-screen keyboard")

        ConfigSwitch {
            buttonIcon: "keep"
            text: Translation.tr("Pin on startup")
            checked: Config.options.osk.pinnedOnStartup
            onCheckedChanged: Config.options.osk.pinnedOnStartup = checked
            StyledToolTip {
                text: Translation.tr("Keep the on-screen keyboard docked when the shell starts. Its layout follows the active Hyprland layout.")
            }
        }
    }

    ContentSection {
        title: Translation.tr("Shortcuts")

        SegmentedRow {
            icon: "keyboard"
            title: Translation.tr("Cheat sheet")
            subtitle: Translation.tr("How keys and shortcuts are drawn")
            onClicked: page.openLabel("ButtonsConfig", "Cheat sheet")
        }
    }

    SettingsFooter {
        text: Translation.tr("Keyboard layouts are set in your Hyprland configuration (input:kb_layout), so the list here is read-only.")
    }
}
