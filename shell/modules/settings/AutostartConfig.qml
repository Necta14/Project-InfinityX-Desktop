import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Apps that start at login: the entries of ~/.config/autostart, each with a switch (XDG Hidden=true
 * when off), a way to add an app from the installed ones and to remove an entry. Commands started
 * by the Hyprland config are listed below, read-only.
 */
ContentPage {
    id: page
    forceWidth: true
    pageTitle: Translation.tr("Autostart apps")

    property var entries: []
    property var hyprCommands: []
    property bool loaded: false
    property var pendingRemove: null

    function refresh() {
        listProc.running = true;
    }
    function run(args) {
        writeProc.command = ["python3", `${AppsUtil.scripts}/autostart.py`].concat(args);
        writeProc.running = true;
    }

    Timer {
        interval: 1
        running: true
        onTriggered: page.refresh()
    }
    Process {
        id: listProc
        command: ["python3", `${AppsUtil.scripts}/autostart.py`, "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    page.entries = data.entries;
                    page.hyprCommands = data.hypr;
                } catch (e) {
                    page.entries = [];
                }
                page.loaded = true;
            }
        }
    }
    Process {
        id: writeProc
        onExited: page.refresh()
    }

    ContentSection {
        title: Translation.tr("Start at login")

        SegmentedRow {
            visible: page.loaded && page.entries.length === 0
            interactive: false
            title: Translation.tr("No apps start at login")
        }
        Repeater {
            model: ScriptModel {
                values: page.entries
                objectProp: "file"
            }
            delegate: SegmentedRow {
                id: row
                required property var modelData
                appIconName: modelData.icon
                icon: modelData.icon.length === 0 ? "apps" : ""
                title: modelData.name
                subtitle: modelData.exec
                onClicked: {
                    page.pendingRemove = modelData;
                    removeDialog.open();
                }
                StyledSwitch {
                    checked: row.modelData.enabled
                    onClicked: page.run(["set", row.modelData.file, row.modelData.enabled ? "off" : "on"])
                }
            }
        }
        SegmentedRow {
            icon: "add"
            title: Translation.tr("Add app")
            onClicked: addDialog.open()
        }
    }

    ContentSection {
        title: Translation.tr("Started by the desktop")
        visible: page.hyprCommands.length > 0

        Repeater {
            model: page.hyprCommands
            delegate: SegmentedRow {
                required property string modelData
                interactive: false
                title: modelData.split(" ")[0].split("/").pop()
                subtitle: modelData
            }
        }
    }

    SettingsFooter {
        text: Translation.tr("Turn an app off to keep it in the list without starting it. Click an app to remove it from the list. Commands started by the desktop configuration are shown for reference and are not changed here.")
    }

    SettingsDialog {
        id: removeDialog
        title: Translation.tr("Remove %1?").arg(page.pendingRemove?.name ?? "")
        acceptText: Translation.tr("Remove")
        onAccepted: page.run(["remove", page.pendingRemove.file])
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            color: Appearance.colors.colOnSurfaceVariant
            font.pixelSize: Appearance.typescale.bodyMedium.size
            text: Translation.tr("It will no longer start at login. The app itself stays installed.")
        }
    }

    SettingsDialog {
        id: addDialog
        title: Translation.tr("Add app")
        showAccept: false
        ListView {
            // Delegates are made lazily, and only while the dialog is open
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 360)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: addDialog.opened ? AppsUtil.launchableApps()
                .filter(a => !page.entries.some(e => e.id === a.id))
                .sort((a, b) => a.name.localeCompare(b.name)) : []
            delegate: RippleButton {
                required property var modelData
                width: ListView.view.width
                implicitHeight: 56
                leftPadding: 24
                rightPadding: 24
                colBackground: "transparent"
                onClicked: {
                    page.run(["add", modelData.id]);
                    addDialog.close();
                }
                contentItem: RowLayout {
                    spacing: 16
                    IconImage {
                        implicitSize: 32
                        source: Quickshell.iconPath(modelData.icon, "application-x-executable")
                    }
                    StyledText {
                        Layout.fillWidth: true
                        text: modelData.name
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.typescale.bodyLarge.size
                        color: Appearance.colors.colOnSurface
                    }
                }
            }
        }
    }
}
