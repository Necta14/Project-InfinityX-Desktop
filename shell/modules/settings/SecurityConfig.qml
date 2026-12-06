import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Security & privacy: device unlock entry points and a read-only status of the system's
 * protections. Everything shown is readable without root and nothing is changed from here.
 */
ContentPage {
    id: page
    forceWidth: true

    signal openPage(string name)
    signal openLabel(string name, string label)

    property var fingers: []
    property bool fingerLoaded: false
    property bool readerAvailable: false
    property var status: ({})

    readonly property string fingerSummary: !page.fingerLoaded ? Translation.tr("Loading…")
        : page.fingers.length === 0 ? Translation.tr("Not set up")
        : page.fingers.length === 1 ? Translation.tr("1 fingerprint")
        : Translation.tr("%1 fingerprints").arg(page.fingers.length)

    readonly property string encryptionText: page.status.encryption === undefined ? Translation.tr("Loading…")
        : page.status.encryption === "yes" ? Translation.tr("The system drive is encrypted")
        : Translation.tr("The system drive is not encrypted")
    readonly property string secureBootText: page.status.secureboot === undefined ? Translation.tr("Loading…")
        : page.status.secureboot === "on" ? Translation.tr("On")
        : page.status.secureboot === "off" ? Translation.tr("Off")
        : Translation.tr("Not available on this device")
    readonly property string firewallText: page.status.firewall === undefined ? Translation.tr("Loading…")
        : page.status.firewall === "ufw" ? Translation.tr("On (ufw)")
        : page.status.firewall === "firewalld" ? Translation.tr("On (firewalld)")
        : Translation.tr("No firewall is running")
    readonly property string updatesText: !Updates.available ? Translation.tr("Open software updates to check")
        : Updates.checking ? Translation.tr("Checking for updates…")
        : Updates.count > 0 ? Translation.tr("%1 updates available").arg(Updates.count)
        : Translation.tr("Up to date")

    // Started after the page is shown; both are quick read-only commands
    Component.onCompleted: {
        Updates.load();
        fingerProc.running = true;
        statusProc.running = true;
    }

    Process {
        id: fingerProc
        command: ["bash", Quickshell.shellPath("scripts/settings/fingerprint.sh"), "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                page.readerAvailable = lines.includes("available=1");
                page.fingers = lines.filter(l => l.startsWith("finger=")).map(l => l.slice(7));
                page.fingerLoaded = true;
            }
        }
    }
    Process {
        id: statusProc
        command: ["bash", Quickshell.shellPath("scripts/settings/security-status.sh")]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                text.split("\n").forEach(l => {
                    const i = l.indexOf("=");
                    if (i > 0) out[l.slice(0, i)] = l.slice(i + 1).trim();
                });
                page.status = out;
            }
        }
    }

    ContentSection {
        title: Translation.tr("Device unlock")

        SegmentedRow {
            icon: "lock"
            title: Translation.tr("Screen lock")
            subtitle: Translation.tr("Password")
            onClicked: page.openLabel("LockScreenConfig", "Behavior and security")
        }
        SegmentedRow {
            visible: page.fingerLoaded && page.readerAvailable
            icon: "fingerprint"
            title: Translation.tr("Fingerprint")
            subtitle: page.fingerSummary
            onClicked: page.openPage("FingerprintConfig")
        }
    }

    ContentSection {
        title: Translation.tr("System security")

        SegmentedRow {
            interactive: false
            icon: "enhanced_encryption"
            title: Translation.tr("Disk encryption")
            subtitle: page.encryptionText
        }
        SegmentedRow {
            interactive: false
            icon: "verified_user"
            title: Translation.tr("Secure Boot")
            subtitle: page.secureBootText
        }
        SegmentedRow {
            interactive: false
            icon: "local_fire_department"
            title: Translation.tr("Firewall")
            subtitle: page.firewallText
        }
        SegmentedRow {
            icon: "system_update"
            title: Translation.tr("Security updates")
            subtitle: page.updatesText
            onClicked: page.openPage("UpdatesConfig")
        }
    }

    ContentSection {
        title: Translation.tr("Privacy")

        ConfigSwitch {
            buttonIcon: "visibility_off"
            text: Translation.tr("Showcase mode")
            checked: Config.options.showcase.enable
            onCheckedChanged: if (checked !== Config.options.showcase.enable) Config.options.showcase.enable = checked
            StyledToolTip {
                text: Translation.tr("For screenshots and screen recordings: Wi-Fi networks get generic names, and the File Manager restarts with a demo home folder and generic drive names")
            }
        }
    }

    SettingsFooter {
        text: Translation.tr("This is a read-only overview. Disk encryption, Secure Boot and the firewall are set up outside the shell.")
    }
}
