import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Connected devices: connected and saved Bluetooth devices, pairing, connection preferences
ContentPage {
    id: page
    forceWidth: true
    readonly property var adapter: NetSettings.fake ? null : Bluetooth.defaultAdapter
    // Nearby devices are only searched for after the user presses "Pair new device"
    property bool pairing: false
    property var pairTarget: null

    signal openPage(string name)
    signal openPageWith(string name, var args)

    onPairingChanged: if (adapter) adapter.discovering = pairing
    Component.onDestruction: if (adapter) adapter.discovering = false
    Component.onCompleted: if (Quickshell.env("II_NET_PAIRING") === "1") pairing = true

    function iconOf(d: var): string {
        return Icons.getBluetoothDeviceMaterialSymbol(d.icon ?? "");
    }
    function startPairing(): void {
        if (adapter && !adapter.enabled) adapter.enabled = true;
        pairing = !pairing;
    }
    function pair(d: var): void {
        pairTarget = d.pair ? (NetSettings.fake ? null : d) : null;
        d.pair();
    }
    // Pairing finished: connect right away, as phones do
    Connections {
        target: page.pairTarget
        function onPairedChanged() {
            if (page.pairTarget?.paired) page.pairTarget.connect();
        }
    }

    component DeviceRow: SegmentedRow {
        id: row
        required property var modelData
        icon: page.iconOf(modelData)
        title: modelData.name || Translation.tr("Unknown device")
        subtitle: NetSettings.btSummary(modelData)
    }

    ContentSection {
        visible: NetSettings.btEnabled && NetSettings.btConnected.length > 0
        title: Translation.tr("Connected devices")
        Repeater {
            model: NetSettings.btConnected
            delegate: DeviceRow {
                onClicked: page.openPageWith("BluetoothDeviceConfig", { address: modelData.address })
            }
        }
    }

    ContentSection {
        SegmentedRow {
            visible: !NetSettings.btAvailable
            interactive: false
            icon: "bluetooth_disabled"
            title: Translation.tr("No Bluetooth adapter found")
        }
        SegmentedRow {
            visible: NetSettings.btAvailable
            icon: "add"
            title: Translation.tr("Pair new device")
            subtitle: page.pairing ? Translation.tr("Searching for nearby devices…")
                : NetSettings.btEnabled ? Translation.tr("Put the device in pairing mode") : Translation.tr("Bluetooth will turn on to pair")
            onClicked: page.startPairing()
            StyledIndeterminateProgressBar {
                visible: page.pairing
                Layout.preferredWidth: 80
            }
        }
    }

    ContentSection {
        visible: page.pairing && NetSettings.btEnabled
        title: Translation.tr("Available devices")
        Repeater {
            model: NetSettings.btNearby
            delegate: DeviceRow {
                subtitle: modelData.pairing ? Translation.tr("Pairing…") : ""
                onClicked: page.pair(modelData)
            }
        }
        SegmentedRow {
            visible: NetSettings.btNearby.length === 0
            interactive: false
            icon: "bluetooth_searching"
            title: Translation.tr("No devices found yet")
            subtitle: Translation.tr("Make sure the device is in pairing mode")
        }
    }

    ContentSection {
        visible: NetSettings.btEnabled && NetSettings.btSaved.length > 0
        title: Translation.tr("Saved devices")
        Repeater {
            model: NetSettings.btSaved
            delegate: DeviceRow {
                onClicked: page.openPageWith("BluetoothDeviceConfig", { address: modelData.address })
            }
        }
    }

    ContentSection {
        SegmentedRow {
            icon: "devices"
            title: Translation.tr("Connection preferences")
            subtitle: NetSettings.btEnabled ? Translation.tr("Bluetooth, device name") : Translation.tr("Bluetooth is off")
            onClicked: page.openPage("ConnectionPrefsConfig")
        }
    }

    SettingsFooter {
        text: !NetSettings.btEnabled ? Translation.tr("Turn on Bluetooth to connect to other devices.")
            : Translation.tr("Nearby devices see this computer as “%1”.").arg(NetSettings.btAdapterName)
    }
}
