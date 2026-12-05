pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.osdlab

// 3 · Island — a black capsule at the top centre. It pops in as a small pill, then stretches
// sideways with a spring to fit what it has to say. Volume and brightness show a staircase
// meter, DND a switch, the fan its four profiles.
Item {
    id: root
    required property LabState osd
    anchors.fill: parent

    readonly property color ink: "#0a0a0b"
    readonly property color text1: "#f4f1f3"
    readonly property color text2: Qt.rgba(1, 1, 1, 0.62)
    readonly property color accent: osd.isDnd && osd.dnd ? Appearance.m3colors.m3tertiaryFixedDim : Appearance.m3colors.m3primaryFixedDim
    readonly property color onAccent: osd.isDnd && osd.dnd ? Appearance.m3colors.m3onTertiaryFixed : Appearance.m3colors.m3onPrimaryFixed

    property real level: osd.level
    Behavior on level {
        animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
    }

    readonly property real expandedWidth: 14 + 44 + 14 + textCol.implicitWidth + 24 + rightSide.width + 18
    readonly property real expandedHeight: 68

    Rectangle {
        id: island
        anchors.horizontalCenter: parent.horizontalCenter
        y: 10
        width: root.osd.shown ? root.expandedWidth : 124
        height: root.osd.shown ? root.expandedHeight : 34
        radius: height / 2
        color: root.ink
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveSlowSpatialDuration : 260
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveSlowSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }
        Behavior on height {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatialDuration : 240
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }

        opacity: root.osd.shown ? 1 : 0
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation {
                    duration: root.osd.shown ? 0 : 200
                }
                NumberAnimation {
                    duration: 160
                }
            }
        }

        // Breath on every change
        property real bump: 1
        scale: bump
        SequentialAnimation {
            id: bumpAnim
            NumberAnimation {
                target: island
                property: "bump"
                to: 1.035
                duration: 90
                easing.type: Easing.OutQuad
            }
            NumberAnimation {
                target: island
                property: "bump"
                to: 1
                duration: 320
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Appearance.animationCurves.expressiveFastSpatial
            }
        }
        Connections {
            target: root.osd
            function onPulseChanged() {
                if (root.osd.shown)
                    bumpAnim.restart();
            }
        }

        Item {
            id: content
            anchors.fill: parent
            opacity: root.osd.shown ? 1 : 0
            Behavior on opacity {
                SequentialAnimation {
                    PauseAnimation {
                        duration: root.osd.shown ? 140 : 0
                    }
                    NumberAnimation {
                        duration: 140
                    }
                }
            }

            Rectangle {
                id: iconCircle
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                width: 44
                height: 44
                radius: 22
                color: root.osd.isVolume && root.osd.muted ? Qt.rgba(1, 1, 1, 0.14) : root.accent
                Behavior on color {
                    animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                }
                MaterialSymbol {
                    anchors.centerIn: parent
                    text: root.osd.icon
                    iconSize: 24
                    fill: 1
                    color: root.osd.isVolume && root.osd.muted ? root.text1 : root.onAccent
                }
            }

            ColumnLayout {
                id: textCol
                anchors.left: iconCircle.right
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0
                StyledText {
                    text: root.osd.isFan ? `Fan · ${root.osd.detail}` : root.osd.label
                    color: root.text2
                    font.pixelSize: Appearance.typescale.labelMedium.size
                }
                StyledText {
                    text: root.osd.valueIsNumber ? `${root.osd.valueText}%` : root.osd.valueText
                    color: root.text1
                    font.pixelSize: Appearance.typescale.titleLarge.size
                    font.weight: Font.DemiBold
                }
            }

            Item {
                id: rightSide
                anchors.right: parent.right
                anchors.rightMargin: 18
                anchors.verticalCenter: parent.verticalCenter
                width: root.osd.isFan ? fanRow.implicitWidth : root.osd.isDnd ? 54 : meter.implicitWidth
                height: 40

                // Staircase meter
                Row {
                    id: meter
                    visible: root.osd.isValue
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    spacing: 4
                    Repeater {
                        model: 10
                        Item {
                            id: bar
                            required property int index
                            width: 5
                            height: 30
                            readonly property real litFraction: Math.max(0, Math.min(1, root.level * 10 - index))
                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: 8 + bar.index * 2.4
                                radius: 2.5
                                color: Qt.rgba(1, 1, 1, 0.16)
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    width: parent.width
                                    height: parent.height * bar.litFraction
                                    radius: 2.5
                                    color: root.accent
                                }
                            }
                        }
                    }
                }

                // Switch
                Rectangle {
                    visible: root.osd.isDnd
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    width: 54
                    height: 32
                    radius: 16
                    color: root.osd.dnd ? root.accent : Qt.rgba(1, 1, 1, 0.16)
                    Behavior on color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        x: root.osd.dnd ? parent.width - width - 4 : 6
                        width: root.osd.dnd ? 24 : 18
                        height: width
                        radius: width / 2
                        color: root.osd.dnd ? root.onAccent : root.text2
                        Behavior on x {
                            animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                        }
                        Behavior on width {
                            animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            visible: root.osd.dnd
                            text: "bedtime"
                            iconSize: 15
                            fill: 1
                            color: root.accent
                        }
                    }
                }

                // Fan profiles
                Row {
                    id: fanRow
                    visible: root.osd.isFan
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.right: parent.right
                    spacing: 4
                    Repeater {
                        model: root.osd.profiles
                        Rectangle {
                            id: dot
                            required property var modelData
                            required property int index
                            readonly property bool current: root.osd.fanIndex === index
                            width: current ? 40 : 30
                            height: 30
                            radius: 15
                            color: current ? root.accent : Qt.rgba(1, 1, 1, index < root.osd.fanIndex ? 0.22 : 0.1)
                            Behavior on width {
                                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                            }
                            Behavior on color {
                                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                            }
                            MaterialSymbol {
                                anchors.centerIn: parent
                                text: dot.modelData.icon
                                iconSize: 18
                                fill: dot.current ? 1 : 0
                                color: dot.current ? root.onAccent : root.text2
                            }
                        }
                    }
                }
            }
        }
    }
}
