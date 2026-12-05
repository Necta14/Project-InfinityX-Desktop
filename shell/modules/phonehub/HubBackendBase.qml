import QtQuick

// The API every Phone Hub backend exposes (real daemon, mock, offline). Pages only talk to this.
Item {
    visible: false

    property bool daemonAvailable: false
    property var devices: [] // [{ id, name, iconName, reachable, paired, pairRequestedByPeer, pairRequested }]
    property string deviceId: ""
    property var incomingPairRequest: null // device object from `devices`

    property string deviceName: ""
    property string deviceType: "phone"
    property bool reachable: false
    property bool paired: false
    property string verificationKey: ""

    property int batteryCharge: -1
    property bool batteryCharging: false
    property string networkType: ""
    property int networkStrength: -1 // 0..4, -1 = unknown

    property bool mediaAvailable: false
    property string mediaTitle: ""
    property string mediaArtist: ""
    property bool mediaPlaying: false
    property string mediaArt: ""

    // Rows: appName, title, notitext, appIcon, repliable, dismissable, dbusInterface
    property var notificationsModel: null
    property int notificationCount: 0

    readonly property bool connected: paired && reachable

    function ring() {}
    function sendClipboard() {}
    function shareUrls(urls) {}
    function shareText(text) {}
    function browse() {}
    function requestPairing(id) {}
    function acceptPairing(id) {}
    function rejectPairing(id) {}
    function unpair(id) {}
    function mediaAction(action) {}
    function replyTo(notification, text) {}
    function dismiss(notification) {}
    function refreshDevices() {}
}
