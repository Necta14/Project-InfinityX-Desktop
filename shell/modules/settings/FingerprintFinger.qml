import QtQuick
import qs.modules.common
import qs.modules.common.widgets

/**
 * One finger of the hand map on the Fingerprint page: a pill that is filled (primary) when the
 * finger is enrolled, fills up from the bottom while it is being enrolled and pulses while the
 * sensor waits for it.
 */
Rectangle {
    id: root
    required property string fingerId
    property string label: fingerId
    property bool enrolled: false
    property bool active: false // being enrolled or tested right now
    property bool selected: false
    property bool interactive: true
    property real progress: 0 // enrollment progress, 0..1
    readonly property bool hovered: mouseArea.containsMouse

    signal clicked()

    radius: width / 2
    color: root.enrolled ? (root.hovered && root.interactive ? Appearance.colors.colPrimaryHover : Appearance.colors.colPrimary)
        : root.hovered && root.interactive ? Appearance.colors.colSecondaryContainer
        : Appearance.m3colors.m3surfaceContainerHigh
    // Not enrolled: outlined, so the empty fingers stay visible on the card
    border.width: root.selected ? 3 : root.enrolled ? 0 : 2
    border.color: root.selected ? Appearance.colors.colTertiary : Appearance.colors.colOutlineVariant
    antialiasing: true

    Behavior on color {
        animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
    }
    Behavior on border.width {
        animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
    }

    // Enrollment progress, filling from the fingertip's base upwards
    Rectangle {
        visible: root.active && !root.enrolled
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: Math.max(root.width, root.height * root.progress)
        radius: width / 2
        color: Appearance.colors.colPrimary
        opacity: root.progress > 0 ? 1 : 0.45
        Behavior on height {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }
    }

    // Waiting for this finger: soft pulse
    SequentialAnimation on opacity {
        running: root.active && !root.enrolled
        loops: Animation.Infinite
        alwaysRunToEnd: true
        NumberAnimation { from: 1; to: 0.55; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { from: 0.55; to: 1; duration: 700; easing.type: Easing.InOutSine }
    }

    MaterialSymbol {
        anchors {
            horizontalCenter: parent.horizontalCenter
            top: parent.top
            topMargin: (root.width - iconSize) / 2
        }
        visible: root.enrolled || (root.hovered && root.interactive)
        text: root.enrolled ? "fingerprint" : "add"
        iconSize: 18
        fill: 1
        color: root.enrolled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSurfaceVariant
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: if (root.interactive) root.clicked()
    }

    StyledToolTip {
        extraVisibleCondition: root.hovered
        text: root.label
    }
}
