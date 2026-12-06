import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Wi-Fi hotspot through NetworkManager's "Hotspot" profile
ContentPage {
    id: page
    forceWidth: true

    property bool showPassword: false
    readonly property var h: NetSettings.hotspot

    Component.onCompleted: Qt.callLater(() => NetSettings.refreshHotspot())

    SettingsMainSwitch {
        text: Translation.tr("Use Wi-Fi hotspot")
        checked: page.h.active
        enabled: NetSettings.apSupported && (NetSettings.fake || NetSettings.wifiDevice.length > 0)
        onToggled: checked => checked ? NetSettings.startHotspot("", "", "") : NetSettings.stopHotspot()
    }

    SettingsBanner {
        visible: NetSettings.hotspotError.length > 0
        tone: "error"
        icon: "error"
        title: Translation.tr("Hotspot problem")
        text: NetSettings.hotspotError
        primaryLabel: Translation.tr("Dismiss")
        onPrimaryClicked: NetSettings.hotspotError = ""
    }
    SettingsBanner {
        visible: !NetSettings.apSupported
        icon: "wifi_off"
        title: Translation.tr("Hotspot not available")
        text: Translation.tr("This Wi-Fi card cannot create a hotspot.")
    }

    ContentSection {
        ContentSubsection {
            title: Translation.tr("Hotspot name")
            ConfigTextField {
                placeholderText: Translation.tr("Network name")
                // Showcase mode shows a made-up name, which must never be written back
                enabled: !Showcase.enabled
                text: Showcase.enabled ? Showcase.hotspotName : page.h.ssid
                onTextChanged: if (!Showcase.enabled && text.length > 0 && text !== page.h.ssid) NetSettings.setHotspotField("802-11-wireless.ssid", text)
            }
        }
        SegmentedRow {
            interactive: false
            title: Translation.tr("Security")
            subtitle: "WPA2-Personal"
        }
        SegmentedRow {
            title: Translation.tr("Hotspot password")
            subtitle: page.h.hasPassword ? "••••••••" : Translation.tr("Generated when the hotspot starts")
            onClicked: {
                NetSettings.hotspotPassword = "";
                page.showPassword = false;
                passwordField.text = "";
                if (page.h.exists) NetSettings.revealHotspotPassword();
                passwordDialog.open();
            }
        }
        ContentSubsection {
            title: Translation.tr("Speed & compatibility")
            ConfigSelectionArray {
                currentValue: page.h.band
                onSelected: newValue => NetSettings.setHotspotField("802-11-wireless.band", newValue)
                options: [
                    { displayName: Translation.tr("Automatic"), value: "" },
                    { displayName: Translation.tr("2.4 GHz (compatible with most devices)"), value: "bg" },
                    { displayName: Translation.tr("5 GHz (faster)"), value: "a" }
                ]
            }
        }
    }

    SettingsFooter {
        text: Translation.tr("Changes apply the next time the hotspot starts. Many Wi-Fi cards cannot run a hotspot and stay connected to a network at the same time: Wi-Fi may disconnect while the hotspot is on.")
    }

    SettingsDialog {
        id: passwordDialog
        title: Translation.tr("Hotspot password")
        onAccepted: {
            if (passwordField.text.length >= 8 && passwordField.text !== NetSettings.hotspotPassword)
                NetSettings.setHotspotField("802-11-wireless-security.psk", passwordField.text);
        }
        MaterialTextField {
            id: passwordField
            Layout.fillWidth: true
            Layout.leftMargin: 24
            Layout.rightMargin: 24
            placeholderText: Translation.tr("At least 8 characters")
            echoMode: page.showPassword ? TextInput.Normal : TextInput.Password
            // Fills in the current password once it has been read
            readonly property string current: NetSettings.hotspotPassword
            onCurrentChanged: if (current.length > 0) text = current
        }
        ConfigSwitch {
            Layout.leftMargin: 12
            Layout.rightMargin: 12
            text: Translation.tr("Show password")
            checked: page.showPassword
            onCheckedChanged: page.showPassword = checked
        }
    }
}
