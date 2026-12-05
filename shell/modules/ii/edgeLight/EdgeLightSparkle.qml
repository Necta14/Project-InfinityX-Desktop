import QtQuick

/**
 * One sparkle of the "sparkle" effect: a dot that is born at a spot chosen by the owner
 * (`respawn`), swells and fades in about half a second, rests a random moment and is born again.
 * Size follows sin(life * pi) and opacity follows life, like the phone's.
 */
Rectangle {
    id: root
    property color baseColor
    property real maxSize: 16
    property real spotX: 0
    property real spotY: 0
    property bool active: false
    // Frozen: the owner sets `frozenLife` and the dot just sits there
    property bool frozen: false
    property real frozenLife: 0.5
    property real life: 0
    property int restMs: 0

    signal respawn()

    readonly property real shownLife: frozen ? frozenLife : life
    readonly property real size: maxSize * Math.sin(shownLife * Math.PI)

    width: size
    height: size
    x: spotX - size / 2
    y: spotY - size / 2
    radius: size / 2
    color: baseColor
    opacity: shownLife
    visible: active && shownLife > 0.01

    SequentialAnimation {
        running: root.active && !root.frozen
        loops: Animation.Infinite
        PauseAnimation { duration: root.restMs }
        ScriptAction {
            script: {
                root.respawn();
                root.restMs = Math.random() * 250;
            }
        }
        NumberAnimation {
            target: root
            property: "life"
            from: 1
            to: 0
            duration: 560
        }
    }
    Component.onCompleted: restMs = Math.random() * 700
}
