import qs.services
import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

HubPage {
    id: page
    signal openPage(string id)

    // Continue On (Googlebook): recent phone apps, filled by the Phone Hub Android app (phase 3)
    SectionCard {
        title: Translation.tr("Continue from your phone")
        visible: page.hub?.connected ?? false
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: continueRow.implicitHeight + 32
            radius: 24
            color: Appearance.colors.colSegmentFill
            RowLayout {
                id: continueRow
                anchors {
                    fill: parent
                    margins: 16
                }
                spacing: 16
                MaterialShape {
                    implicitSize: 52
                    shape: MaterialShape.Shape.Clover4Leaf
                    color: Appearance.colors.colTertiaryContainer
                    MaterialSymbol {
                        anchors.centerIn: parent
                        text: "devices"
                        iconSize: 24
                        color: Appearance.colors.colOnTertiaryContainer
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    StyledText {
                        text: Translation.tr("Pick up where you left off")
                        color: Appearance.colors.colOnSurface
                        font.pixelSize: Appearance.typescale.titleSmall.size
                        font.weight: Appearance.typescale.titleSmall.weight
                    }
                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: Translation.tr("Apps you just used on the phone will show up here, ready to open in a window on the laptop.")
                        color: Appearance.colors.colOnSurfaceVariant
                        font.pixelSize: Appearance.typescale.bodySmall.size
                    }
                }
                M3Button {
                    variant: "tonal"
                    size: 40
                    iconName: "apps"
                    label: Translation.tr("All apps")
                    onClicked: page.openPage("apps")
                }
            }
        }
    }

    // Second-screen fluidity: the same 120 fps video on the laptop, over the cable and over Wi-Fi
    SectionCard {
        id: fluidity
        title: Translation.tr("Second screen fluidity")
        actionText: page.adb?.benchRunning ? Translation.tr("Testing…") : Translation.tr("Run test (~40 s)")
        onActionClicked: page.adb.runBench()
        visible: (page.adb?.serial ?? "") !== "" || !!page.adb?.bench

        Repeater {
            model: [
                { key: "local", icon: "laptop", label: Translation.tr("On the laptop (reference)") },
                { key: "cable", icon: "usb", label: Translation.tr("Phone over cable") },
                { key: "network", icon: "wifi", label: Translation.tr("Phone over Wi-Fi") }
            ]
            delegate: InfoRow {
                required property var modelData
                required property int index
                readonly property var r: page.adb?.bench?.results?.[modelData.key] ?? null
                first: index === 0
                last: index === 2 && !benchNote.visible
                icon: modelData.icon
                label: modelData.label + (r?.error ? ` · ${r.error}` : "")
                value: !r ? "–" : r.error ? Translation.tr("unavailable")
                    : Translation.tr("%1 ms (spikes %2) · %3 fps · %4% lost").arg(r.latency_ms).arg(Math.round(r.latency_p95_ms)).arg(Math.round(r.fps)).arg(r.lost_pct)
                    + (r.when && r.when !== page.adb.bench.when ? ` · ${r.when.slice(11)}` : "")
            }
        }
        InfoRow {
            id: benchNote
            visible: !!(page.adb?.bench || page.adb?.benchMessage)
            last: true
            icon: "info"
            label: page.adb?.benchMessage ? page.adb.benchMessage : Translation.tr("Typical delay per frame (spikes: the slowest 5%), without screen capture. Last run: %1").arg(page.adb?.bench?.when ?? "")
            value: ""
        }
    }

    // Phone details over ADB (status bar network label, hotspot, battery, storage, system)
    SectionCard {
        id: details
        readonly property var st: page.adb?.status ?? ({})
        title: Translation.tr("About the phone")
        visible: details.st.ok === true

        InfoRow {
            first: true
            icon: "signal_cellular_alt"
            label: Translation.tr("Mobile network")
            value: [details.st.network, details.st.operator, details.st.roaming ? Translation.tr("roaming") : ""].filter(x => x).join(" · ")
        }
        InfoRow {
            visible: (details.st.hotspotClients ?? -1) >= 0
            icon: "wifi_tethering"
            label: Translation.tr("Hotspot")
            value: details.st.hotspotClients === 1 ? Translation.tr("1 device connected") : Translation.tr("%1 devices connected").arg(details.st.hotspotClients)
        }
        InfoRow {
            icon: "thermostat"
            label: Translation.tr("Battery")
            value: [`${(details.st.batteryTemp ?? 0).toFixed(1)} °C`, details.st.batteryCurrentMa ? `${details.st.batteryCurrentMa} mA` : ""].filter(x => x).join(" · ")
        }
        InfoRow {
            visible: (details.st.storageTotalGb ?? 0) > 0
            icon: "hard_drive"
            label: Translation.tr("Storage")
            value: Translation.tr("%1 of %2 GB").arg(Math.round(details.st.storageUsedGb ?? 0)).arg(Math.round(details.st.storageTotalGb ?? 0))
            progress: (details.st.storageUsedGb ?? 0) / Math.max(1, details.st.storageTotalGb ?? 1)
        }
        InfoRow {
            icon: (details.st.ringer ?? 2) === 0 ? "notifications_off" : (details.st.ringer ?? 2) === 1 ? "vibration" : "notifications_active"
            label: Translation.tr("Sound")
            value: [[Translation.tr("Silent"), Translation.tr("Vibrate"), Translation.tr("Ring")][details.st.ringer ?? 2] ?? "", (details.st.dnd ?? 0) > 0 ? Translation.tr("Do Not Disturb") : ""].filter(x => x).join(" · ")
        }
        InfoRow {
            last: true
            icon: "android"
            label: Translation.tr("System")
            value: `Android ${details.st.android ?? ""}${details.st.rom ? " · Infinity-X " + details.st.rom : ""}`
        }
    }

    NotificationList {
        hub: page.hub
        limit: 3
        title: Translation.tr("Recent notifications")
        actionText: (page.hub?.notificationCount ?? 0) > 3 ? Translation.tr("See all (%1)").arg(page.hub.notificationCount) : ""
        onActionClicked: page.openPage("notifications")
    }

    SectionCard {
        title: Translation.tr("Send to phone")
        visible: page.hub?.connected ?? false
        DropZone {
            hub: page.hub
            adb: page.adb
            compact: true
        }
    }

    EmptyState {
        visible: !(page.hub?.daemonAvailable ?? false)
        icon: "install_desktop"
        shape: MaterialShape.Shape.Cookie12Sided
        title: Translation.tr("Phone Hub service is not installed")
        text: Translation.tr("Build and install the phonehub package, then start it with: systemctl --user enable --now phonehub.service")
    }
    EmptyState {
        visible: (page.hub?.daemonAvailable ?? false) && (page.hub?.deviceId ?? "") === ""
        icon: "add_to_home_screen"
        shape: MaterialShape.Shape.Cookie9Sided
        title: Translation.tr("Pair your phone")
        text: Translation.tr("Open Phone Hub (or KDE Connect) on the phone, on the same network, and pair it from the Devices page.")
        M3Button {
            variant: "filled"
            size: 40
            iconName: "devices"
            label: Translation.tr("Devices")
            onClicked: page.openPage("devices")
        }
    }
    EmptyState {
        visible: (page.hub?.deviceId ?? "") !== "" && !(page.hub?.reachable ?? false)
        icon: "phonelink_off"
        shape: MaterialShape.Shape.Cookie7Sided
        title: Translation.tr("%1 is not reachable").arg(page.hub?.deviceName ?? "")
        text: Translation.tr("Make sure the phone is on the same network (or its hotspot) and the app is running.")
        M3Button {
            variant: "tonal"
            size: 40
            iconName: "refresh"
            label: Translation.tr("Try again")
            onClicked: page.hub.refreshDevices()
        }
    }
}
