import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Network details (pageArgs.ssid): status, connect/forget, signal, security, IP configuration
ContentPage {
    id: page
    forceWidth: true
    readonly property string ssid: pageArgs.ssid ?? ""
    pageTitle: Showcase.wifi(ssid)

    signal goBack()

    readonly property var ap: NetSettings.networks.find(n => n.ssid === page.ssid) ?? null
    readonly property bool connected: ap?.active ?? false
    readonly property bool saved: NetSettings.isSaved(page.ssid)
    readonly property var d: NetSettings.details

    Component.onCompleted: Qt.callLater(() => {
        NetSettings.refreshSaved();
        NetSettings.loadDetails(page.ssid, page.connected);
    })

    SettingsHeader {
        icon: page.ap ? NetSettings.signalIcon(page.ap.strength) : "wifi"
        title: Showcase.wifi(page.ssid)
        summary: NetSettings.connectingSsid === page.ssid ? Translation.tr("Connecting…")
            : page.connected ? Translation.tr("Connected") : page.ap ? Translation.tr("Not connected") : Translation.tr("Out of range")
    }

    SettingsActionButtons {
        actions: [
            page.connected
                ? { icon: "link_off", label: Translation.tr("Disconnect"), run: () => NetSettings.disconnect(page.ssid) }
                : { icon: "link", label: Translation.tr("Connect"), enabled: page.ap !== null && page.saved, run: () => NetSettings.connect(page.ssid, "", false) },
            { icon: "delete", label: Translation.tr("Forget"), danger: true, enabled: page.saved, run: () => forgetDialog.open() }
        ]
    }

    ContentSection {
        SegmentedRow {
            interactive: false
            title: Translation.tr("Signal strength")
            subtitle: page.ap ? `${NetSettings.signalLabel(page.ap.strength)} (${page.ap.strength}%)` : Translation.tr("Not in range")
        }
        SegmentedRow {
            visible: page.ap !== null
            interactive: false
            title: Translation.tr("Frequency")
            subtitle: page.ap ? `${NetSettings.bandLabel(page.ap.frequency)} (${page.ap.frequency} MHz)` : ""
        }
        SegmentedRow {
            visible: page.ap !== null
            interactive: false
            title: Translation.tr("Security")
            subtitle: page.ap ? (page.ap.security.length > 0 ? page.ap.security : Translation.tr("None")) : ""
        }
        ConfigSwitch {
            id: autoSwitch
            visible: page.saved
            text: Translation.tr("Auto-connect")
            onCheckedChanged: if (checked !== (page.d.autoconnect ?? checked)) NetSettings.setAutoconnect(page.ssid, checked)
            Binding {
                target: autoSwitch
                property: "checked"
                value: page.d.autoconnect ?? false
            }
        }
    }

    ContentSection {
        visible: page.connected
        title: Translation.tr("Network details")
        SegmentedRow {
            interactive: false
            title: Translation.tr("IP address")
            subtitle: page.d.ip ? page.d.ip : Translation.tr("Loading…")
        }
        SegmentedRow {
            visible: (page.d.gateway ?? "").length > 0
            interactive: false
            title: Translation.tr("Gateway")
            subtitle: page.d.gateway ?? ""
        }
        SegmentedRow {
            visible: (page.d.dns ?? "").length > 0
            interactive: false
            title: Translation.tr("DNS")
            subtitle: page.d.dns ?? ""
        }
        SegmentedRow {
            visible: (page.d.mac ?? "").length > 0
            interactive: false
            title: Translation.tr("MAC address")
            subtitle: page.d.mac ?? ""
        }
    }

    SettingsDialog {
        id: forgetDialog
        title: Translation.tr("Forget “%1”?").arg(Showcase.wifi(page.ssid))
        acceptText: Translation.tr("Forget")
        onAccepted: {
            NetSettings.forget(page.ssid);
            page.goBack();
        }
        StyledText {
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            wrapMode: Text.Wrap
            text: Translation.tr("The saved password and settings of this network will be deleted.")
            font.pixelSize: Appearance.typescale.bodyMedium.size
            color: Appearance.colors.colOnSurfaceVariant
        }
    }
}
