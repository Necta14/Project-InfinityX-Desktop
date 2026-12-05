import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Connection preferences: Bluetooth on/off and name, Phone Hub, Printing
ContentPage {
    id: page
    forceWidth: true
    readonly property var adapter: NetSettings.fake ? null : Bluetooth.defaultAdapter
    readonly property string hubScript: Quickshell.shellPath("scripts/phonehub/toggle.sh")
    property bool hasHub: false
    property bool hasPrinting: false

    // Which optional tools exist, checked once
    Process {
        running: true
        command: ["sh", "-c", `[ -f '${Quickshell.shellPath("phonehub.qml")}' ] && echo hub; command -v kcmshell6 >/dev/null && echo print`]
        stdout: StdioCollector {
            onStreamFinished: {
                page.hasHub = text.includes("hub");
                page.hasPrinting = text.includes("print");
            }
        }
    }

    ContentSection {
        ConfigSwitch {
            id: btSwitch
            visible: NetSettings.btAvailable
            buttonIcon: "bluetooth"
            text: Translation.tr("Bluetooth")
            onCheckedChanged: if (page.adapter && checked !== page.adapter.enabled) page.adapter.enabled = checked
            Binding {
                target: btSwitch
                property: "checked"
                value: NetSettings.btEnabled
            }
            StyledToolTip {
                text: NetSettings.btEnabled ? Translation.tr("On") : Translation.tr("Off")
            }
        }
        SegmentedRow {
            visible: !NetSettings.btAvailable
            interactive: false
            icon: "bluetooth_disabled"
            title: Translation.tr("No Bluetooth adapter found")
        }
        ContentSubsection {
            visible: NetSettings.btAvailable
            title: Translation.tr("Device name")
            ConfigTextField {
                placeholderText: Translation.tr("Name shown to other devices")
                text: NetSettings.btAdapterName
                onTextChanged: if (text.length > 0 && text !== NetSettings.btAdapterName) NetSettings.setBtAlias(text)
            }
        }
        SegmentedRow {
            visible: page.hasHub
            icon: "smartphone"
            title: Translation.tr("Phone Hub")
            subtitle: Translation.tr("Notifications, apps and files of your phone")
            onClicked: Quickshell.execDetached(["bash", page.hubScript, "open"])
        }
        SegmentedRow {
            visible: page.hasPrinting
            icon: "print"
            title: Translation.tr("Printing")
            subtitle: Translation.tr("Printers and print queues")
            onClicked: Quickshell.execDetached(["kcmshell6", "kcm_printer_manager"])
        }
    }
}
