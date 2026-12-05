import QtQuick
import Quickshell
import org.kde.kdeconnect as KDEConnect

// Real backend: the Phone Hub daemon (fork of kdeconnectd, phonehub.service) through the
// org.kde.kdeconnect QML module. PhoneHubMock.qml exposes the same API for headless screenshots.
// The window falls back to PhoneHubOffline.qml when the module (= the daemon package) is missing.
HubBackendBase {
    id: root

    daemonAvailable: true

    KDEConnect.DevicesModel {
        id: allDevices
    }
    KDEConnect.DevicesModel {
        id: pairedDevices
        displayFilter: KDEConnect.DevicesModel.Paired
    }

    // Device list (paired first, then reachable ones that can be paired)
    Instantiator {
        id: deviceRows
        model: allDevices
        delegate: QtObject {
            required property string deviceId
            required property string name
            required property string iconName
            required property var device
            readonly property bool reachable: device?.isReachable ?? false
            readonly property bool paired: device?.isPaired ?? false
            readonly property bool pairRequestedByPeer: device?.isPairRequestedByPeer ?? false
            readonly property bool pairRequested: device?.isPairRequested ?? false
        }
        onObjectAdded: root.rebuildDevices()
        onObjectRemoved: root.rebuildDevices()
    }
    Timer {
        // pairing / reachability changes do not reorder the model, poll the cheap list
        interval: 1500
        running: true
        repeat: true
        onTriggered: root.rebuildDevices()
    }

    function rebuildDevices() {
        const list = [];
        for (let i = 0; i < deviceRows.count; i++) {
            const d = deviceRows.objectAt(i);
            if (!d)
                continue;
            list.push({
                id: d.deviceId,
                name: d.name,
                iconName: d.iconName,
                reachable: d.reachable,
                paired: d.paired,
                pairRequestedByPeer: d.pairRequestedByPeer,
                pairRequested: d.pairRequested
            });
        }
        list.sort((a, b) => (b.paired - a.paired) || (b.reachable - a.reachable) || a.name.localeCompare(b.name));
        root.devices = list;
        // Keep the user's choice; otherwise the first reachable paired phone, then any paired one
        if (!list.some(d => d.id === root.deviceId && d.paired)) {
            const pick = list.find(d => d.paired && d.reachable) ?? list.find(d => d.paired);
            root.deviceId = pick?.id ?? "";
        }
        // A phone asking to pair takes precedence in the UI
        root.incomingPairRequest = list.find(d => d.pairRequestedByPeer) ?? null;
    }

    readonly property var device: deviceId ? KDEConnect.DeviceDbusInterfaceFactory.create(deviceId) : null
    readonly property var battery: deviceId ? KDEConnect.DeviceBatteryDbusInterfaceFactory.create(deviceId) : null
    readonly property var connectivity: deviceId ? KDEConnect.DeviceConnectivityReportDbusInterfaceFactory.create(deviceId) : null
    readonly property var share: deviceId ? KDEConnect.ShareDbusInterfaceFactory.create(deviceId) : null
    readonly property var clipboard: deviceId ? KDEConnect.ClipboardDbusInterfaceFactory.create(deviceId) : null
    readonly property var findMyPhone: deviceId ? KDEConnect.FindMyPhoneDbusInterfaceFactory.create(deviceId) : null
    readonly property var sftp: deviceId ? KDEConnect.SftpDbusInterfaceFactory.create(deviceId) : null
    readonly property var mpris: deviceId ? KDEConnect.MprisDbusInterfaceFactory.create(deviceId) : null

    deviceName: device?.name ?? ""
    deviceType: device?.type ?? "phone"
    reachable: device?.isReachable ?? false
    paired: device?.isPaired ?? false
    verificationKey: device?.verificationKey ?? ""

    batteryCharge: (battery?.hasBattery ?? false) ? battery.charge : -1
    batteryCharging: battery?.isCharging ?? false
    networkType: connectivity?.cellularNetworkType ?? ""
    networkStrength: connectivity?.cellularNetworkStrength ?? -1

    mediaAvailable: (mpris?.title ?? "") !== ""
    mediaTitle: mpris?.title ?? ""
    mediaArtist: mpris?.artist ?? ""
    mediaPlaying: mpris?.isPlaying ?? false
    mediaArt: mpris?.localAlbumArtUrl ?? ""

    notificationsModel: KDEConnect.NotificationsModel {
        deviceId: root.deviceId
    }
    notificationCount: notificationsModel.count

    function ring() {
        findMyPhone?.ring();
    }
    function sendClipboard() {
        clipboard?.sendClipboard();
    }
    function shareUrls(urls) {
        if (share && urls.length > 0)
            share.shareUrls(urls.map(u => u.toString()));
    }
    function shareText(text) {
        share?.shareText(text);
    }
    function browse() {
        sftp?.startBrowsing();
    }
    function requestPairing(id) {
        KDEConnect.DeviceDbusInterfaceFactory.create(id).requestPairing();
    }
    function acceptPairing(id) {
        KDEConnect.DeviceDbusInterfaceFactory.create(id).acceptPairing();
    }
    function rejectPairing(id) {
        KDEConnect.DeviceDbusInterfaceFactory.create(id).cancelPairing();
    }
    function unpair(id) {
        KDEConnect.DeviceDbusInterfaceFactory.create(id).unpair();
    }
    function mediaAction(action) {
        mpris?.sendAction(action);
    }
    function replyTo(notification, text) {
        notification?.sendReply(text);
    }
    function dismiss(notification) {
        notification?.dismiss();
    }
    function refreshDevices() {
        KDEConnect.DaemonDbusInterface.forceOnNetworkChange();
    }
}
