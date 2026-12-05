import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts

// OSD for a mode/state rather than a value (Do Not Disturb, fan profile).
// Icon in a tonal circle, title + subtitle, and optionally a connected
// segmented row (M3 Expressive button group look) marking the current option.
Item {
    id: root
    required property string icon
    required property string title
    property string subtitle: ""
    property bool active: false // tints the icon circle with primary
    property bool warning: false // tints the subtitle with error
    property var options: [] // [{ label }]
    property int currentIndex: -1

    readonly property bool hasOptions: options.length > 0
    readonly property real cardPadding: hasOptions ? 12 : 8

    implicitWidth: (hasOptions ? 320 : 240) + 2 * Appearance.sizes.elevationMargin
    implicitHeight: card.implicitHeight + 2 * Appearance.sizes.elevationMargin

    StyledRectangularShadow {
        target: card
    }
    Rectangle {
        id: card
        anchors {
            fill: parent
            margins: Appearance.sizes.elevationMargin
        }
        radius: root.hasOptions ? Appearance.shape.extraLarge : height / 2
        color: Appearance.colors.colSurfaceContainer
        border.width: 1
        border.color: Appearance.colors.colOutlineVariant
        implicitHeight: content.implicitHeight + 2 * root.cardPadding

        ColumnLayout {
            id: content
            anchors {
                fill: parent
                margins: root.cardPadding
            }
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    id: iconCircle
                    implicitWidth: 44
                    implicitHeight: 44
                    radius: Appearance.shape.full
                    color: root.active ? Appearance.colors.colPrimary : Appearance.colors.colSurfaceContainerHighest
                    Behavior on color {
                        animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                    }

                    MaterialSymbol {
                        id: iconSymbol
                        anchors.centerIn: parent
                        text: root.icon
                        iconSize: 24
                        fill: root.active ? 1 : 0
                        color: root.active ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSurfaceVariant
                        Behavior on color {
                            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                        }
                    }

                    // Small expressive pop whenever the mode changes
                    SequentialAnimation {
                        id: pop
                        NumberAnimation {
                            target: iconCircle
                            property: "scale"
                            to: 0.82
                            duration: 90
                            easing.type: Easing.OutQuad
                        }
                        NumberAnimation {
                            target: iconCircle
                            property: "scale"
                            to: 1
                            duration: Appearance.animationCurves.expressiveFastSpatialDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
                        }
                    }
                    Connections {
                        target: root
                        function onIconChanged() {
                            pop.restart();
                        }
                        function onActiveChanged() {
                            pop.restart();
                        }
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.rightMargin: root.hasOptions ? 4 : 16
                    spacing: 0

                    StyledText {
                        Layout.fillWidth: true
                        text: root.title
                        elide: Text.ElideRight
                        color: Appearance.colors.colOnLayer0
                        font.pixelSize: Appearance.typescale.titleSmall.size
                        font.weight: Appearance.typescale.titleSmall.weight
                    }
                    StyledText {
                        Layout.fillWidth: true
                        visible: root.subtitle !== ""
                        text: root.subtitle
                        elide: Text.ElideRight
                        color: root.warning ? Appearance.m3colors.m3error : Appearance.colors.colOnSurfaceVariant
                        font.pixelSize: Appearance.typescale.bodySmall.size
                    }
                }
            }

            RowLayout {
                id: segments
                visible: root.hasOptions
                Layout.fillWidth: true
                spacing: 2

                Repeater {
                    model: root.options

                    Rectangle {
                        id: segment
                        required property var modelData
                        required property int index
                        readonly property bool selected: index === root.currentIndex
                        readonly property bool first: index === 0
                        readonly property bool last: index === root.options.length - 1
                        readonly property real outer: height / 2
                        readonly property real inner: selected ? height / 2 : 6

                        Layout.fillWidth: true
                        implicitHeight: 32
                        color: selected ? Appearance.colors.colPrimary : Appearance.colors.colSurfaceContainerHighest
                        topLeftRadius: first ? outer : inner
                        bottomLeftRadius: first ? outer : inner
                        topRightRadius: last ? outer : inner
                        bottomRightRadius: last ? outer : inner

                        Behavior on color {
                            animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                        }
                        Behavior on topLeftRadius {
                            animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                        }
                        Behavior on bottomLeftRadius {
                            animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                        }
                        Behavior on topRightRadius {
                            animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                        }
                        Behavior on bottomRightRadius {
                            animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                        }

                        StyledText {
                            anchors.centerIn: parent
                            text: segment.modelData.label
                            color: segment.selected ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSurfaceVariant
                            font.pixelSize: Appearance.typescale.labelMedium.size
                            font.weight: Appearance.typescale.labelMedium.weight
                        }
                    }
                }
            }
        }
    }
}
