pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.osdlab

// 2 · Edge Rail — a tall pill glued to the right edge (Android 16 volume panel feel).
// The fill rises from the bottom with the icon riding inside it; a value bubble follows the
// fill level on the left. For the fan the rail splits into four stacked steps.
Item {
    id: root
    required property LabState osd
    anchors.fill: parent

    readonly property real railWidth: 68
    readonly property real railHeight: 320
    readonly property color accent: osd.isDnd && osd.dnd ? Appearance.colors.colTertiary : Appearance.colors.colPrimary
    readonly property color onAccent: osd.isDnd && osd.dnd ? Appearance.colors.colOnTertiary : Appearance.colors.colOnPrimary

    property real level: osd.level
    Behavior on level {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }
    // Fill height never gets shorter than the icon's circle
    readonly property real fillHeight: railWidth + Math.max(0, Math.min(1, level)) * (railHeight - railWidth)

    Item {
        id: body
        width: bubble.width + 12 + root.railWidth
        height: root.railHeight
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: parent.right
        anchors.rightMargin: root.osd.shown ? 20 : -(width + 30)
        opacity: root.osd.shown ? 1 : 0
        Behavior on anchors.rightMargin {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatialDuration : 280
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }

        StyledRectangularShadow {
            target: rail
        }
        Rectangle {
            id: rail
            anchors.right: parent.right
            width: root.railWidth
            height: root.railHeight
            radius: width / 2
            color: Appearance.colors.colSurfaceContainerHigh
            border.width: 1
            border.color: Appearance.colors.colOutlineVariant

            // Continuous fill (volume, brightness, DND)
            Rectangle {
                id: fill
                opacity: root.osd.isFan ? 0 : 1
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                    margins: 6
                }
                height: root.fillHeight - 12
                radius: width / 2
                color: root.accent
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
            }

            // Fan: four stacked steps, connected-button style (small inner radii)
            ColumnLayout {
                id: steps
                opacity: root.osd.isFan ? 1 : 0
                Behavior on opacity {
                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                }
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4
                Repeater {
                    model: 4
                    Rectangle {
                        id: step
                        required property int index
                        readonly property int profile: 3 - index // top = Ultra
                        readonly property bool lit: root.osd.fanIndex >= profile
                        readonly property bool current: root.osd.fanIndex === profile
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        readonly property real outer: width / 2
                        topLeftRadius: index === 0 ? outer : 8
                        topRightRadius: index === 0 ? outer : 8
                        bottomLeftRadius: index === 3 ? outer : 8
                        bottomRightRadius: index === 3 ? outer : 8
                        color: lit ? Appearance.colors.colPrimary : Appearance.colors.colSurfaceContainerHighest
                        scale: current ? 1 : 0.94
                        Behavior on color {
                            animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                        }
                        Behavior on scale {
                            animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: root.osd.profiles[step.profile].icon
                            iconSize: 24
                            fill: step.current ? 1 : 0
                            color: step.lit ? Appearance.colors.colOnPrimary : Appearance.colors.colOnSurfaceVariant
                        }
                    }
                }
            }

            // Icon riding at the bottom of the fill
            MaterialSymbol {
                visible: !root.osd.isFan
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: (root.railWidth - iconSize) / 2
                text: root.osd.icon
                iconSize: 28
                fill: 1
                color: root.onAccent
            }
        }

        // Value bubble that follows the top of the fill
        Rectangle {
            id: bubble
            anchors.right: rail.left
            anchors.rightMargin: 12
            readonly property real targetY: root.osd.isFan
                ? (3 - root.osd.fanIndex) * (root.railHeight - 12) / 4 + 6 + (root.railHeight - 12) / 8 - height / 2
                : root.railHeight - root.fillHeight + 6 + (root.railWidth - 12) / 2 - height / 2
            y: Math.max(0, Math.min(root.railHeight - height, targetY))
            Behavior on y {
                enabled: root.osd.isFan
                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
            }
            width: bubbleCol.implicitWidth + 32
            height: bubbleCol.implicitHeight + 18
            radius: Appearance.rounding.large
            color: Appearance.colors.colSurfaceContainerHighest
            Behavior on width {
                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
            }

            ColumnLayout {
                id: bubbleCol
                anchors.centerIn: parent
                spacing: 0
                StyledText {
                    Layout.alignment: Qt.AlignRight
                    text: root.osd.valueIsNumber ? `${root.osd.valueText}%` : root.osd.valueText
                    color: Appearance.colors.colOnSurface
                    font.pixelSize: Appearance.typescale.headlineSmall.size
                    font.weight: Font.DemiBold
                }
                StyledText {
                    Layout.alignment: Qt.AlignRight
                    text: root.osd.isFan ? root.osd.detail : root.osd.label
                    color: Appearance.colors.colOnSurfaceVariant
                    font.pixelSize: Appearance.typescale.labelMedium.size
                }
            }
        }
    }
}
