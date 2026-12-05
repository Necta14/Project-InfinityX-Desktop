import QtQuick
import qs.modules.common
import qs.modules.common.widgets

/**
 * A hand (seen from the back, palms down) for the Fingerprint page's finger map:
 * four finger pills over a rounded palm, the thumb angled out on the inner side.
 */
Item {
    id: root
    required property string side // left, right
    property var enrolled: []
    property string activeFinger: ""
    property string selectedFinger: ""
    property real progress: 0
    property bool interactive: true
    property var nameOf: fingerId => fingerId
    property var statusOf: fingerId => ""
    property string handLabel: ""

    signal fingerClicked(string fingerId)

    readonly property bool isLeft: side === "left"
    readonly property real fingerWidth: 30
    readonly property real fingerGap: 8
    readonly property real fingersBottom: 96
    readonly property real palmWidth: 4 * fingerWidth + 3 * fingerGap
    readonly property real palmHeight: 76
    readonly property real palmX: isLeft ? 0 : width - palmWidth
    // Left to right as seen on screen
    readonly property var fingers: isLeft
        ? [{ id: "left-little-finger", h: 62 }, { id: "left-ring-finger", h: 84 }, { id: "left-middle-finger", h: 96 }, { id: "left-index-finger", h: 86 }]
        : [{ id: "right-index-finger", h: 86 }, { id: "right-middle-finger", h: 96 }, { id: "right-ring-finger", h: 84 }, { id: "right-little-finger", h: 62 }]
    readonly property string thumbId: `${side}-thumb`

    implicitWidth: 222
    implicitHeight: fingersBottom + 4 + palmHeight

    Repeater {
        model: root.fingers
        delegate: FingerprintFinger {
            required property var modelData
            required property int index
            fingerId: modelData.id
            x: root.palmX + index * (root.fingerWidth + root.fingerGap)
            y: root.fingersBottom - modelData.h
            width: root.fingerWidth
            height: modelData.h
            label: `${root.nameOf(fingerId)}${root.statusOf(fingerId).length > 0 ? " · " + root.statusOf(fingerId) : ""}`
            enrolled: root.enrolled.includes(fingerId)
            active: root.activeFinger === fingerId
            selected: root.selectedFinger === fingerId
            progress: active ? root.progress : 0
            interactive: root.interactive
            onClicked: root.fingerClicked(fingerId)
        }
    }

    // Palm
    Rectangle {
        x: root.palmX
        y: root.fingersBottom + 4
        width: root.palmWidth
        height: root.palmHeight
        topLeftRadius: Appearance.shape.medium
        topRightRadius: Appearance.shape.medium
        bottomLeftRadius: Appearance.shape.extraLarge
        bottomRightRadius: Appearance.shape.extraLarge
        color: Appearance.m3colors.m3surfaceContainerHigh

        StyledText {
            anchors.centerIn: parent
            text: root.handLabel
            font.pixelSize: Appearance.typescale.labelLarge.size
            font.weight: Font.Medium
            color: Appearance.colors.colOnSurfaceVariant
        }
    }

    // Thumb, angled outwards from the palm's inner side
    FingerprintFinger {
        fingerId: root.thumbId
        x: root.isLeft ? root.palmX + root.palmWidth + 4 : root.palmX - 4 - width
        y: root.fingersBottom + 4 + root.palmHeight * 0.62 - height
        width: root.fingerWidth
        height: 72
        transformOrigin: Item.Bottom
        rotation: root.isLeft ? 35 : -35
        label: `${root.nameOf(fingerId)}${root.statusOf(fingerId).length > 0 ? " · " + root.statusOf(fingerId) : ""}`
        enrolled: root.enrolled.includes(fingerId)
        active: root.activeFinger === fingerId
        selected: root.selectedFinger === fingerId
        progress: active ? root.progress : 0
        interactive: root.interactive
        onClicked: root.fingerClicked(fingerId)
    }
}
