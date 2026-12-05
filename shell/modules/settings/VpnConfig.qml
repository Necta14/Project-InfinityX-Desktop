import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// VPN and WireGuard connections known to NetworkManager
ContentPage {
    id: page
    forceWidth: true
    headerActions: [
        { icon: "upload_file", tooltip: Translation.tr("Import from file"), run: () => NetSettings.pickVpnFile() }
    ]

    Component.onCompleted: Qt.callLater(() => NetSettings.refreshVpn())

    SettingsBanner {
        visible: NetSettings.vpnError.length > 0
        tone: "error"
        icon: "error"
        title: Translation.tr("VPN error")
        text: NetSettings.vpnError
        primaryLabel: Translation.tr("Dismiss")
        onPrimaryClicked: NetSettings.vpnError = ""
    }

    SettingsEmptyState {
        visible: NetSettings.vpnLoaded && NetSettings.vpns.length === 0
        icon: "vpn_key_off"
        title: Translation.tr("No VPN connections")
        text: Translation.tr("Import a WireGuard (.conf) or OpenVPN (.ovpn) file to add one.")
    }

    ContentSection {
        visible: NetSettings.vpns.length > 0
        Repeater {
            model: NetSettings.vpns
            delegate: ConfigSwitch {
                id: vpnRow
                required property var modelData
                text: modelData.name
                summary: (modelData.type === "wireguard" ? "WireGuard" : "VPN") + (modelData.active ? " · " + Translation.tr("Connected") : "")
                onCheckedChanged: if (checked !== modelData.active) NetSettings.setVpn(modelData.uuid, checked)
                Binding {
                    target: vpnRow
                    property: "checked"
                    value: vpnRow.modelData.active
                }
            }
        }
    }

    ContentSection {
        SegmentedRow {
            icon: "upload_file"
            title: Translation.tr("Import from file")
            subtitle: Translation.tr("WireGuard (.conf) or OpenVPN (.ovpn)")
            onClicked: NetSettings.pickVpnFile()
        }
    }
}
