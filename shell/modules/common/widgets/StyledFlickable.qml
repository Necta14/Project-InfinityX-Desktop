import QtQuick
import QtQuick.Controls
import qs.modules.common

Flickable {
    id: root
    maximumFlickVelocity: 3500
    boundsBehavior: Flickable.DragOverBounds

    property real touchpadScrollFactor: Config?.options.interactions.scrolling.touchpadScrollFactor ?? 100
    property real mouseScrollFactor: Config?.options.interactions.scrolling.mouseScrollFactor ?? 50
    property real mouseScrollDeltaThreshold: Config?.options.interactions.scrolling.mouseScrollDeltaThreshold ?? 120
    // Accumulated scroll destination so wheel deltas stack while animating
    property real scrollTargetY: 0

    ScrollBar.vertical: StyledScrollBar {}

    // Springy overscroll as in Infinity X Settings (SpringNestScrollView): scrolling past an edge
    // drags the whole content by a tenth of the travel, then a spring (stiffness 590, damping
    // ratio 0.5) brings it back. Off by default; the settings pages turn it on.
    property bool springOverscroll: false
    property real overscrollShift: 0 // px; > 0 pulled down at the top, < 0 pulled up at the bottom
    property real overscrollVelocity: 0
    readonly property real overscrollLimit: 56

    function pullOverscroll(pixels) {
        if (!root.springOverscroll || pixels === 0) return;
        overscrollSpring.stop();
        root.overscrollVelocity = 0;
        root.overscrollShift = Math.max(-root.overscrollLimit, Math.min(root.overscrollLimit, root.overscrollShift + pixels * 0.1));
        overscrollRelease.restart();
    }
    Timer {
        id: overscrollRelease
        interval: 90 // no more scroll events: let go
        onTriggered: overscrollSpring.start()
    }
    FrameAnimation {
        id: overscrollSpring
        onTriggered: {
            // x'' = -k x - c x', with k = 590 and c = 2 * 0.5 * sqrt(590)
            let left = Math.min(0.05, frameTime);
            while (left > 0) {
                const dt = Math.min(0.004, left);
                root.overscrollVelocity += (-590 * root.overscrollShift - 24.29 * root.overscrollVelocity) * dt;
                root.overscrollShift += root.overscrollVelocity * dt;
                left -= dt;
            }
            if (Math.abs(root.overscrollShift) < 0.4 && Math.abs(root.overscrollVelocity) < 30) {
                root.overscrollShift = 0;
                root.overscrollVelocity = 0;
                overscrollSpring.stop();
            }
        }
    }
    Translate {
        id: overscrollTranslate
        y: root.overscrollShift
    }
    Component.onCompleted: root.contentItem.transform = [overscrollTranslate]
    // Wheel and touchpad scrolling handled by the Flickable itself: only watch for pushes past an edge
    WheelHandler {
        enabled: root.springOverscroll
        blocking: false
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * 100;
            if ((dy > 0 && root.atYBeginning) || (dy < 0 && root.atYEnd)) root.pullOverscroll(dy);
        }
    }

    MouseArea {
        visible: Config?.options.interactions.scrolling.fasterTouchpadScroll
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        onWheel: function(wheelEvent) {
            const delta = wheelEvent.angleDelta.y / root.mouseScrollDeltaThreshold;
            // The angleDelta.y of a touchpad is usually small and continuous,
            // while that of a mouse wheel is typically in multiples of ±120.
            var scrollFactor = Math.abs(wheelEvent.angleDelta.y) >= root.mouseScrollDeltaThreshold ? root.mouseScrollFactor : root.touchpadScrollFactor;

            const maxY = Math.max(0, root.contentHeight - root.height);
            const base = scrollAnim.running ? root.scrollTargetY : root.contentY;
            const wantedY = base - delta * scrollFactor;
            var targetY = Math.max(0, Math.min(wantedY, maxY));
            if (wantedY !== targetY && base === targetY) root.pullOverscroll(targetY - wantedY); // already at that edge

            root.scrollTargetY = targetY;
            root.contentY = targetY;
            wheelEvent.accepted = true;
        }
    }

    Behavior on contentY {
        NumberAnimation {
            id: scrollAnim
            duration: Appearance.animation.scroll.duration
            easing.type: Appearance.animation.scroll.type
            easing.bezierCurve: Appearance.animation.scroll.bezierCurve
        }
    }

    // Keep target synced when not animating (e.g., drag/flick or programmatic changes)
    onContentYChanged: {
        if (!scrollAnim.running) {
            root.scrollTargetY = root.contentY;
        }
    }

}
