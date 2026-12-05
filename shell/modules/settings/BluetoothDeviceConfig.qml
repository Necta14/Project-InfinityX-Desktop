import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Device details (pageArgs.address): status, connect/forget, trust, type, address
ContentPage {
    id: page
    forceWidth: true
    readonly property var device: NetSettings.btFind(pageArgs.address ?? "")
    pageTitle: device?.name ?? ""

    signal goBack()

    SettingsHeader {
        icon: Icons.getBluetoothDeviceMaterialSymbol(page.device?.icon ?? "")
        title: page.device?.name || Translation.tr("Unknown device")
        summary: page.device ? (NetSettings.btSummary(page.device) || Translation.tr("Not saved")) : Translation.tr("Device not found")
    }

    SettingsActionButtons {
        actions: [
            page.device?.connected
                ? { icon: "link_off", label: Translation.tr("Disconnect"), run: () => page.device.disconnect() }
                : { icon: "link", label: Translation.tr("Connect"), enabled: page.device !== null, run: () => page.device.connect() },
            { icon: "delete", label: Translation.tr("Forget"), danger: true, enabled: page.device !== null, run: () => forgetDialog.open() }
        ]
    }

    ContentSection {
        visible: page.device !== null
        ConfigSwitch {
            id: trustSwitch
            text: Translation.tr("Trusted")
            onCheckedChanged: if (page.device && checked !== page.device.trusted) page.device.trusted = checked
            Binding {
                target: trustSwitch
                property: "checked"
                value: page.device?.trusted ?? false
            }
            StyledToolTip {
                text: Translation.tr("A trusted device can connect without asking")
            }
        }
        SegmentedRow {
            interactive: false
            title: Translation.tr("Device type")
            subtitle: NetSettings.btTypeLabel(page.device?.icon ?? "")
        }
        SegmentedRow {
            interactive: false
            title: Translation.tr("Bluetooth address")
            subtitle: page.device?.address ?? ""
        }
    }

    SettingsDialog {
        id: forgetDialog
        title: Translation.tr("Forget “%1”?").arg(page.device?.name ?? "")
        acceptText: Translation.tr("Forget")
        onAccepted: {
            page.device.forget();
            page.goBack();
        }
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: Translation.tr("This computer will no longer be paired with the device. You will have to pair them again to use it.")
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
}
