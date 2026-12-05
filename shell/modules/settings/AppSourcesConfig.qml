import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Where apps come from: pacman repositories, the AUR helper, Flatpak remotes, AppImages and Waydroid.
 * Read-only; "Software updates" opens the updates page.
 */
ContentPage {
    id: page
    forceWidth: true
    pageTitle: Translation.tr("App sources")

    signal openPage(string name)

    property var data: null // output of apps-sources.py

    Timer {
        interval: 1
        running: true
        onTriggered: proc.running = true
    }
    Process {
        id: proc
        command: ["python3", `${AppsUtil.scripts}/apps-sources.py`]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.data = JSON.parse(text);
                } catch (e) {
                    page.data = ({});
                }
            }
        }
    }

    MaterialLoadingIndicator {
        visible: page.data === null
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 24
    }

    ContentSection {
        title: Translation.tr("System packages")
        visible: (page.data?.repos ?? []).length > 0

        Repeater {
            model: page.data?.repos ?? []
            delegate: SegmentedRow {
                required property var modelData
                interactive: false
                title: modelData.name
                subtitle: Translation.tr("%1 installed packages").arg(modelData.installed)
            }
        }
        SegmentedRow {
            visible: (page.data?.helper ?? "").length > 0
            interactive: false
            title: Translation.tr("AUR")
            subtitle: Translation.tr("%1 packages built with %2").arg(page.data?.foreign ?? 0).arg(page.data?.helper ?? "")
        }
    }

    ContentSection {
        title: Translation.tr("Flatpak")
        visible: (page.data?.flatpakRemotes ?? []).length > 0

        Repeater {
            model: page.data?.flatpakRemotes ?? []
            delegate: SegmentedRow {
                required property var modelData
                interactive: false
                title: modelData.name
                subtitle: `${modelData.scope === "user" ? Translation.tr("User") : Translation.tr("System")} · ${Translation.tr("%1 apps").arg(modelData.apps)}`
            }
        }
    }

    ContentSection {
        title: Translation.tr("AppImage")
        visible: (page.data?.appimages ?? []).length > 0

        Repeater {
            model: page.data?.appimages ?? []
            delegate: SegmentedRow {
                required property var modelData
                interactive: false
                title: modelData.name
                subtitle: modelData.folder
            }
        }
    }

    ContentSection {
        title: Translation.tr("Android")
        visible: page.data?.android?.present ?? false

        SegmentedRow {
            interactive: false
            title: Translation.tr("Waydroid")
            subtitle: Translation.tr("%1 Android apps installed").arg(page.data?.android?.apps ?? 0)
        }
    }

    ContentSection {
        visible: page.data !== null
        SegmentedRow {
            icon: "system_update"
            title: Translation.tr("Software updates")
            subtitle: Translation.tr("Check for new versions of your apps")
            onClicked: page.openPage("UpdatesConfig")
        }
    }
}
