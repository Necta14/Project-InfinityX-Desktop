import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Apps, as the phone's Apps page: all apps, then the general rows (default apps, autostart,
 * sources). "Recently opened apps" is left out: the launcher does not record launches.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openPageWith(string name, var args)

    // Counting stays cheap, so it simply follows the desktop entries as they load
    readonly property int appCount: DesktopEntries.applications.values.filter(a => !a.noDisplay).length
    property int autostartCount: -1
    property string sourcesSummary: ""

    Timer {
        // Start the lookups after the first frame so the page shows at once
        interval: 1
        running: true
        onTriggered: {
            autostartProc.running = true;
            sourcesProc.running = true;
        }
    }
    Process {
        id: autostartProc
        command: ["python3", `${AppsUtil.scripts}/autostart.py`, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.autostartCount = JSON.parse(text).entries.filter(e => e.enabled).length;
                } catch (e) {
                    page.autostartCount = 0;
                }
            }
        }
    }
    Process {
        id: sourcesProc
        command: ["python3", `${AppsUtil.scripts}/apps-sources.py`, "--brief"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.sourcesSummary = JSON.parse(text).names.join(", ");
                } catch (e) {
                    page.sourcesSummary = "";
                }
            }
        }
    }

    ContentSection {
        SegmentedRow {
            icon: "apps"
            title: Translation.tr("All apps")
            subtitle: Translation.tr("%1 apps").arg(page.appCount)
            onClicked: page.openPage("AppsAllConfig")
        }
    }

    ContentSection {
        title: Translation.tr("General")

        SegmentedRow {
            icon: "check_circle"
            title: Translation.tr("Default apps")
            subtitle: Translation.tr("Browser, email, files, terminal and more")
            onClicked: page.openPage("DefaultAppsConfig")
        }
        SegmentedRow {
            icon: "play_circle"
            title: Translation.tr("Autostart apps")
            subtitle: page.autostartCount < 0 ? Translation.tr("Loading…")
                : Translation.tr("%1 apps start at login").arg(page.autostartCount)
            onClicked: page.openPage("AutostartConfig")
        }
        SegmentedRow {
            icon: "inventory_2"
            title: Translation.tr("App sources")
            subtitle: page.sourcesSummary.length > 0 ? page.sourcesSummary : Translation.tr("Loading…")
            onClicked: page.openPage("AppSourcesConfig")
        }
    }
}
