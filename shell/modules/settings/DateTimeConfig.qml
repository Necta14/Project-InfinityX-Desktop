import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * Date & time. NTP and the time zone go through timedatectl, which asks for the password by
 * itself (polkit) when the user changes them. Nothing runs timedatectl set-* unless clicked.
 * Clock formats are the shell's own (Config.options.time).
 */
ContentPage {
    id: page
    forceWidth: true

    property bool ntp: true
    property string timeZone: ""
    property string error: ""
    property var zones: []
    readonly property bool use24h: Config.options.time.format === "hh:mm"

    function refresh() {
        showProc.running = false;
        showProc.running = true;
    }
    function setNtp(on) {
        page.error = "";
        ntpProc.command = ["timedatectl", "set-ntp", on ? "true" : "false"];
        ntpProc.running = true;
    }
    function setTimeZone(zone) {
        page.error = "";
        zoneSetProc.command = ["timedatectl", "set-timezone", zone];
        zoneSetProc.running = true;
    }
    // The lock screen of Hyprlock keeps its own time variable: keep it in step like General settings did
    function setFormat(value) {
        const conf = `${FileUtils.trimFileProtocol(Directories.config)}/hypr/hyprlock.conf`;
        if (value === "hh:mm")
            Quickshell.execDetached(["sed", "-i", "s/\\$TIME12\\b/$TIME/", conf]);
        else
            Quickshell.execDetached(["sed", "-i", "s/\\$TIME\\b/$TIME12/", conf]);
        Config.options.time.format = value;
    }

    Component.onCompleted: refresh()

    Process {
        id: showProc
        command: ["timedatectl", "show", "-p", "Timezone", "-p", "NTP", "--value"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                if (lines.length >= 2) {
                    page.timeZone = lines[0];
                    page.ntp = lines[1] === "yes";
                    ntpSwitch.checked = page.ntp;
                }
            }
        }
    }
    Process {
        id: ntpProc
        stderr: StdioCollector {
            id: ntpErr
        }
        onExited: (code) => {
            if (code !== 0) page.error = ntpErr.text.trim() || Translation.tr("Could not change automatic time");
            page.refresh();
        }
    }
    Process {
        id: zoneSetProc
        stderr: StdioCollector {
            id: zoneErr
        }
        onExited: (code) => {
            if (code !== 0) page.error = zoneErr.text.trim() || Translation.tr("Could not change the time zone");
            page.refresh();
        }
    }
    Process {
        id: zonesProc
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.zones = text.split("\n").map(z => z.trim()).filter(z => z.length > 0);
                if (zoneDialog.opened) Qt.callLater(zoneDialog.showCurrent);
            }
        }
    }

    SettingsDialog {
        id: zoneDialog
        title: Translation.tr("Time zone")
        showAccept: false
        function showCurrent() {
            zoneList.positionViewAtIndex(Math.max(0, zoneList.model.indexOf(page.timeZone)), ListView.Center);
        }
        onAboutToShow: {
            if (page.zones.length === 0) zonesProc.running = true;
            zoneSearch.text = "";
        }
        onOpened: Qt.callLater(showCurrent)

        SettingsSearchField {
            id: zoneSearch
            Layout.leftMargin: 16
            Layout.rightMargin: 16
            Layout.bottomMargin: 8
            placeholder: Translation.tr("Search time zones")
        }
        SettingsEmptyState {
            visible: page.zones.length > 0 && zoneList.count === 0
            icon: "search_off"
            title: Translation.tr("No matching time zone")
        }
        SegmentedRow {
            visible: page.zones.length === 0
            interactive: false
            title: Translation.tr("Loading…")
        }
        ListView {
            id: zoneList
            Layout.fillWidth: true
            Layout.preferredHeight: Math.min(contentHeight, 340)
            visible: count > 0
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            reuseItems: true
            model: {
                const q = zoneSearch.text.trim().toLowerCase().replace(/ /g, "_");
                return q.length === 0 ? page.zones : page.zones.filter(z => z.toLowerCase().includes(q));
            }
            delegate: SettingsRadioRow {
                required property string modelData
                width: zoneList.width
                text: modelData.replace(/_/g, " ")
                checked: modelData === page.timeZone
                onClicked: {
                    zoneDialog.close();
                    if (modelData !== page.timeZone) page.setTimeZone(modelData);
                }
            }
        }
    }

    SettingsBanner {
        visible: page.error.length > 0
        tone: "error"
        icon: "error"
        title: Translation.tr("The change was not applied")
        text: page.error
    }

    ContentSection {
        title: Translation.tr("Date & time")

        ConfigSwitch {
            id: ntpSwitch
            text: Translation.tr("Set time automatically")
            checked: true
            onCheckedChanged: if (checked !== page.ntp) page.setNtp(checked)
            StyledToolTip {
                text: Translation.tr("Keep the clock in sync with network time servers")
            }
        }
    }

    ContentSection {
        title: Translation.tr("Time zone")

        SegmentedRow {
            icon: "public"
            title: Translation.tr("Time zone")
            subtitle: page.timeZone.length > 0 ? page.timeZone.replace(/_/g, " ") : Translation.tr("Loading…")
            onClicked: zoneDialog.open()
        }
    }

    ContentSection {
        title: Translation.tr("12-hour / 24-hour format")

        ConfigSwitch {
            text: Translation.tr("Use 24-hour format")
            checked: page.use24h
            onCheckedChanged: if (checked !== page.use24h) page.setFormat(checked ? "hh:mm" : "h:mm ap")
        }
        ContentSubsection {
            visible: !page.use24h
            title: Translation.tr("Morning and evening marker")
            ConfigSelectionArray {
                currentValue: Config.options.time.format
                onSelected: newValue => page.setFormat(newValue)
                options: [
                    { displayName: Translation.tr("am/pm"), value: "h:mm ap" },
                    { displayName: Translation.tr("AM/PM"), value: "h:mm AP" }
                ]
            }
        }
    }

    ContentSection {
        title: Translation.tr("Clock")

        ConfigSwitch {
            text: Translation.tr("Second precision")
            checked: Config.options.time.secondPrecision
            onCheckedChanged: Config.options.time.secondPrecision = checked
            StyledToolTip {
                text: Translation.tr("Enable if you want clocks to show seconds accurately")
            }
        }
    }
}
