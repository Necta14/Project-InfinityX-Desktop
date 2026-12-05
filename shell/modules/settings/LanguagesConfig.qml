import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/** Languages: the shell's interface language, and the system locale (read-only, from localectl). */
ContentPage {
    id: page
    forceWidth: true

    property var locale: ({})

    function languageName(code) {
        const name = Qt.locale(code).nativeLanguageName;
        const label = name.length > 0 ? name.charAt(0).toUpperCase() + name.slice(1) : code;
        return `${label} (${code})`;
    }
    // Locale variables that localectl lists apart from LANG are overrides of single formats
    function localeValue(key) {
        return page.locale[key] ?? page.locale.LANG ?? "";
    }

    Component.onCompleted: localeProc.running = true

    Process {
        id: localeProc
        environment: ({ "LC_ALL": "C" })
        command: ["localectl", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                const m = text.match(/System Locale:([\s\S]*?)(?:\n\s*VC Keymap:|$)/);
                if (m) {
                    m[1].split("\n").forEach(l => {
                        const kv = l.trim().match(/^(\w+)=(.*)$/);
                        if (kv) out[kv[1]] = kv[2];
                    });
                }
                page.locale = out;
            }
        }
    }

    SettingsTopIntro {
        text: Translation.tr("The language of the shell's own screens, and the language and formats your system uses.")
    }

    ContentSection {
        title: Translation.tr("Interface Language")

        ContentSubsection {
            title: Translation.tr("Shell language")
            ConfigSelectionArray {
                currentValue: Config.options.language.ui
                onSelected: newValue => Config.options.language.ui = newValue
                options: [
                    { displayName: Translation.tr("Auto (System)"), value: "auto" },
                    ...Translation.allAvailableLanguages.map(lang => ({ displayName: page.languageName(lang), value: lang }))
                ]
            }
        }
    }

    ContentSection {
        title: Translation.tr("System")

        SegmentedRow {
            interactive: false
            title: Translation.tr("System language")
            subtitle: page.locale.LANG ? page.languageName(page.locale.LANG.replace(/\..*$/, "")) : Translation.tr("Loading…")
        }
        SegmentedRow {
            interactive: false
            title: Translation.tr("Locale")
            subtitle: page.locale.LANG ?? Translation.tr("Loading…")
        }
        SegmentedRow {
            interactive: false
            title: Translation.tr("Date and time format")
            subtitle: page.localeValue("LC_TIME") || Translation.tr("Loading…")
        }
        SegmentedRow {
            interactive: false
            title: Translation.tr("Numbers and currency")
            subtitle: page.localeValue("LC_NUMERIC") || Translation.tr("Loading…")
        }
        SegmentedRow {
            interactive: false
            title: Translation.tr("Measurement system")
            subtitle: page.localeValue("LC_MEASUREMENT") || Translation.tr("Loading…")
        }
    }

    SettingsFooter {
        text: Translation.tr("The system language and formats are set in /etc/locale.conf (localectl set-locale, which needs administrator rights). The shell language above only changes the shell's own screens.")
    }
}
