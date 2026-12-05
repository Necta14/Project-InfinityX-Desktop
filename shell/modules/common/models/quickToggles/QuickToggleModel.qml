import QtQuick

QtObject {
    // Textual info
    required property string name
    property string statusText
    property string tooltipText: ""
    property string icon: "close"

    // State
    property bool hasStatusText: true
    property bool available: true
    property bool toggled: false
    // "Connected / in use" for two-part tiles (Android 17): full primary fill when true,
    // primary icon badge only when merely enabled
    property bool activeState: toggled

    // Interactions
    required property var mainAction
    property bool hasMenu: false
    property var altAction: null

    // Allow stuff like Processes to be declared freely
    default property list<QtObject> data
}
