import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Network & internet: the phone's page (Internet, Airplane mode, Hotspot, VPN, Private DNS) plus Ethernet
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)

    // Cheap one-shot reads, started after the page is shown
    Component.onCompleted: Qt.callLater(() => {
        NetSettings.refreshDevices(null);
        NetSettings.refreshVpn();
        NetSettings.refreshHotspot();
        NetSettings.refreshDns();
    })

    readonly property string internetSummary: {
        if (NetSettings.airplane) return Translation.tr("Airplane mode is on");
        if (NetSettings.activeNetwork) return Showcase.wifi(NetSettings.activeNetwork.ssid);
        if (NetSettings.ethernet.connected) return Translation.tr("Ethernet");
        return NetSettings.wifiEnabled ? Translation.tr("Not connected") : Translation.tr("Wi-Fi is off");
    }

    ContentSection {
        SegmentedRow {
            icon: "wifi"
            title: Translation.tr("Internet")
            subtitle: page.internetSummary
            onClicked: page.openPage("WifiConfig")
        }
        ConfigSwitch {
            id: airplane
            buttonIcon: "flight"
            text: Translation.tr("Airplane mode")
            onCheckedChanged: if (checked !== NetSettings.airplane) NetSettings.setAirplane(checked)
            Binding {
                target: airplane
                property: "checked"
                value: NetSettings.airplane
            }
            StyledToolTip {
                text: Translation.tr("Turns off Wi-Fi and Bluetooth")
            }
        }
        SegmentedRow {
            icon: "wifi_tethering"
            title: Translation.tr("Hotspot")
            subtitle: NetSettings.hotspot.active ? Translation.tr("On") : Translation.tr("Off")
            onClicked: page.openPage("HotspotConfig")
        }
        SegmentedRow {
            icon: "vpn_key"
            title: Translation.tr("VPN")
            subtitle: NetSettings.activeVpn ? NetSettings.activeVpn.name : Translation.tr("None")
            onClicked: page.openPage("VpnConfig")
        }
        SegmentedRow {
            visible: NetSettings.ethernet.present === true
            interactive: false
            icon: "lan"
            title: Translation.tr("Ethernet")
            subtitle: {
                const e = NetSettings.ethernet;
                if (!e.connected) return Translation.tr("Not connected");
                return [Translation.tr("Connected"), e.speed, e.ip.split("/")[0]].filter(s => s).join(" · ");
            }
        }
        SegmentedRow {
            visible: NetSettings.dnsMode.length > 0
            interactive: false
            icon: "dns"
            title: Translation.tr("Private DNS")
            subtitle: NetSettings.dnsMode === "on" ? Translation.tr("On (DNS over TLS)")
                : NetSettings.dnsMode === "automatic" ? Translation.tr("Automatic") : Translation.tr("Off")
        }
    }
}
