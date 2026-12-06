import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Internet: Wi-Fi switch, networks in range (connected first), saved networks, add network
ContentPage {
    id: page
    forceWidth: true
    headerActions: [
        { icon: "refresh", tooltip: Translation.tr("Scan for networks"), run: () => NetSettings.scan() }
    ]

    signal openPageWith(string name, var args)

    property string passwordTarget: ""
    property bool showPassword: false
    property string addSecurity: "wpa"

    // No scan on open: the shell keeps the list fresh and the refresh button scans on demand
    Component.onCompleted: Qt.callLater(() => NetSettings.refreshSaved())

    function connectTo(n: var): void {
        if (n.active) {
            page.openPageWith("WifiDetailsConfig", { ssid: n.ssid });
        } else if (n.security.length > 0 && !NetSettings.isSaved(n.ssid)) {
            page.passwordTarget = n.ssid;
            page.showPassword = false;
            passwordField.text = "";
            passwordDialog.open();
            passwordField.forceActiveFocus();
        } else {
            NetSettings.connect(n.ssid, "", false);
        }
    }

    SettingsMainSwitch {
        text: Translation.tr("Wi-Fi")
        checked: NetSettings.wifiEnabled
        onToggled: checked => Network.enableWifi(checked)
    }

    SettingsBanner {
        visible: NetSettings.connectError.length > 0
        tone: "error"
        icon: "error"
        title: Translation.tr("Connection failed")
        text: NetSettings.connectError
        primaryLabel: Translation.tr("Dismiss")
        onPrimaryClicked: NetSettings.connectError = ""
    }

    ContentSection {
        visible: NetSettings.wifiEnabled
        title: Translation.tr("Networks")

        SegmentedRow {
            visible: NetSettings.scanning
            interactive: false
            icon: "wifi_find"
            title: Translation.tr("Scanning…")
            StyledIndeterminateProgressBar {
                Layout.preferredWidth: 80
            }
        }
        Repeater {
            model: NetSettings.networks
            delegate: SegmentedRow {
                id: netRow
                required property var modelData
                icon: NetSettings.signalIcon(modelData.strength)
                title: Showcase.wifi(modelData.ssid)
                subtitle: NetSettings.connectingSsid === modelData.ssid ? Translation.tr("Connecting…")
                    : modelData.active ? Translation.tr("Connected")
                    : NetSettings.isSaved(modelData.ssid) ? Translation.tr("Saved")
                    : modelData.security.length > 0 ? Translation.tr("Secured") : Translation.tr("Open")
                onClicked: page.connectTo(modelData)
                MaterialSymbol {
                    visible: netRow.modelData.security.length > 0
                    text: "lock"
                    iconSize: 18
                    color: Appearance.colors.colOnSurfaceVariant
                }
            }
        }
        SegmentedRow {
            visible: NetSettings.networks.length === 0 && !NetSettings.scanning
            interactive: false
            icon: "wifi_find"
            title: Translation.tr("No networks found")
            subtitle: Translation.tr("Use the refresh button to scan again")
        }
        SegmentedRow {
            icon: "add"
            title: Translation.tr("Add network")
            onClicked: {
                addSsid.text = "";
                addPassword.text = "";
                page.showPassword = false;
                addDialog.open();
                addSsid.forceActiveFocus();
            }
        }
    }

    SettingsFooter {
        visible: !NetSettings.wifiEnabled
        text: Translation.tr("Turn on Wi-Fi to see and join networks.")
    }

    ContentSection {
        visible: NetSettings.wifiEnabled && NetSettings.saved.length > 0
        title: Translation.tr("Saved networks")
        Repeater {
            model: NetSettings.saved
            delegate: SegmentedRow {
                required property var modelData
                icon: "wifi"
                title: Showcase.wifi(modelData.name)
                subtitle: NetSettings.activeNetwork?.ssid === modelData.name ? Translation.tr("Connected")
                    : NetSettings.networks.some(n => n.ssid === modelData.name) ? Translation.tr("In range") : ""
                onClicked: page.openPageWith("WifiDetailsConfig", { ssid: modelData.name })
            }
        }
    }

    // Password for a secured network
    SettingsDialog {
        id: passwordDialog
        title: Translation.tr("Connect to “%1”").arg(Showcase.wifi(page.passwordTarget))
        acceptText: Translation.tr("Connect")
        onAccepted: if (passwordField.text.length >= 8) NetSettings.connect(page.passwordTarget, passwordField.text, false)
        MaterialTextField {
            id: passwordField
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            placeholderText: Translation.tr("Password")
            echoMode: page.showPassword ? TextInput.Normal : TextInput.Password
        }
        ConfigSwitch {
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            text: Translation.tr("Show password")
            checked: page.showPassword
            onCheckedChanged: page.showPassword = checked
        }
    }

    // Network that is not in the list (hidden or out of range)
    SettingsDialog {
        id: addDialog
        title: Translation.tr("Add network")
        acceptText: Translation.tr("Connect")
        onAccepted: {
            if (addSsid.text.length === 0) return;
            if (page.addSecurity === "wpa" && addPassword.text.length < 8) return;
            NetSettings.connect(addSsid.text, page.addSecurity === "wpa" ? addPassword.text : "", true);
        }
        MaterialTextField {
            id: addSsid
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 12
            placeholderText: Translation.tr("Network name (SSID)")
        }
        SettingsFilterChips {
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 12
            options: [
                { label: Translation.tr("None"), value: "none" },
                { label: "WPA/WPA2/WPA3-Personal", value: "wpa" }
            ]
            current: page.addSecurity
            onSelected: value => page.addSecurity = value
        }
        MaterialTextField {
            id: addPassword
            visible: page.addSecurity === "wpa"
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            Layout.bottomMargin: 8
            placeholderText: Translation.tr("Password")
            echoMode: page.showPassword ? TextInput.Normal : TextInput.Password
        }
        ConfigSwitch {
            visible: page.addSecurity === "wpa"
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            text: Translation.tr("Show password")
            checked: page.showPassword
            onCheckedChanged: page.showPassword = checked
        }
    }
}
