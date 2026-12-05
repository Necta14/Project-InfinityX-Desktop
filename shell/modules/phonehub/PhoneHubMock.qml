import QtQuick

// Fake phone for headless screenshots (PHONEHUB_MOCK=1). Never touches the network.
HubBackendBase {
    id: root
    daemonAvailable: true
    deviceId: "phone"
    Component.onCompleted: devices = [
            { id: "phone", name: "Pixel 9", iconName: "smartphone", reachable: true, paired: true, pairRequestedByPeer: false, pairRequested: false },
            { id: "tab", name: "Tablet", iconName: "tablet", reachable: true, paired: false, pairRequestedByPeer: false, pairRequested: false }
        ]
    deviceName: "Pixel 9"
    reachable: true
    paired: true
    verificationKey: "4F 2A 91 C7"
    batteryCharge: 68
    batteryCharging: true
    networkType: "5G"
    networkStrength: 3
    mediaAvailable: true
    mediaTitle: "Sample Track"
    mediaArtist: "Sample Artist"
    mediaPlaying: true
    notificationsModel: ListModel {
        ListElement { appName: "Messages"; title: "Alex"; notitext: "Are you coming at 7? I booked a table."; appIcon: ""; repliable: true; dismissable: true }
        ListElement { appName: "Mail"; title: "Monthly invoice"; notitext: "Your invoice is available in your online account."; appIcon: ""; repliable: false; dismissable: true }
        ListElement { appName: "Wallet"; title: "Payment approved"; notitext: "You paid 12.50 at the corner store."; appIcon: ""; repliable: false; dismissable: true }
        ListElement { appName: "Calendar"; title: "Meeting moved to 3 PM"; notitext: "Team sync is now at 3 PM in room B."; appIcon: ""; repliable: true; dismissable: true }
    }
    notificationCount: 4
}
