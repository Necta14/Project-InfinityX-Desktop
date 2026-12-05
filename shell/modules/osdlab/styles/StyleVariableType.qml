pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.osdlab

// 5 · Variable Type — no card, just huge type in the bottom-left corner. Numbers roll like an
// odometer and the variable font's weight follows the value (thin when quiet, black when loud).
// The fan's profile name also widens as the fan speeds up.
Item {
    id: root
    required property LabState osd
    anchors.fill: parent

    readonly property real bigSize: 176
    readonly property color accent: osd.isDnd && osd.dnd ? Appearance.colors.colTertiary : Appearance.colors.colPrimary
    readonly property string family: Appearance.font.family.main

    property real level: osd.level
    Behavior on level {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }
    readonly property real clamped: Math.max(0, Math.min(1, level))

    // Variable axes driven by the state; they start thin and "ink up" when the OSD appears
    readonly property real targetWeight: {
        if (osd.isFan)
            return [180, 420, 680, 950][osd.fanIndex];
        if (osd.isDnd)
            return osd.dnd ? 900 : 220;
        if (osd.isVolume && osd.muted)
            return 160;
        return 160 + 790 * osd.level;
    }
    readonly property real targetWidth: osd.isFan ? [70, 90, 112, 135][osd.fanIndex] : 100
    property real weight: osd.shown ? targetWeight : 100
    property real widthAxis: osd.shown ? targetWidth : 100
    Behavior on weight {
        NumberAnimation {
            duration: 700
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }
    Behavior on widthAxis {
        NumberAnimation {
            duration: 700
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
        }
    }
    readonly property var axes: ({ "wght": Math.round(Math.max(100, Math.min(1000, weight))), "wdth": Math.round(Math.max(25, Math.min(151, widthAxis))), "ROND": 100 })

    readonly property string digits: osd.valueIsNumber ? `${osd.percent}` : ""

    Item {
        id: block
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        anchors.leftMargin: 64
        anchors.bottomMargin: root.osd.shown ? 40 : -10
        width: 760
        height: col.implicitHeight
        opacity: root.osd.shown ? 1 : 0
        Behavior on anchors.bottomMargin {
            NumberAnimation {
                duration: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatialDuration : 260
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: root.osd.shown ? 200 : 240
            }
        }

        layer.enabled: true
        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Qt.rgba(0, 0, 0, 0.55)
            shadowBlur: 0.7
            shadowVerticalOffset: 2
            blurMax: 32
        }

        Column {
            id: col
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            spacing: 0

            Row {
                spacing: 10
                leftPadding: 8
                MaterialSymbol {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.osd.icon
                    iconSize: 26
                    fill: 1
                    color: root.accent
                }
                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: (root.osd.isFan ? `Fan · ${root.osd.detail}` : root.osd.label).toUpperCase()
                    color: root.accent
                    font.pixelSize: Appearance.typescale.titleMedium.size
                    font.weight: Font.DemiBold
                    font.letterSpacing: 3
                }
            }

            // Big line
            Item {
                id: bigLine
                width: root.osd.valueIsNumber ? numberRow.width : word.implicitWidth
                height: root.bigSize * 0.92
                Behavior on width {
                    animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                }

                // Odometer
                Row {
                    id: numberRow
                    visible: root.osd.valueIsNumber
                    height: parent.height
                    Repeater {
                        model: 3
                        Item {
                            id: wheel
                            required property int index
                            // Right-aligned digits: wheel 2 = units
                            readonly property int pos: root.digits.length - 3 + index
                            readonly property bool used: pos >= 0
                            readonly property int digit: used ? parseInt(root.digits[pos]) : 0
                            width: used ? probe.implicitWidth : 0
                            height: parent.height
                            clip: true
                            Behavior on width {
                                animation: Appearance.animation.elementMoveSmall.numberAnimation.createObject(this)
                            }
                            Text {
                                id: probe
                                visible: false
                                text: "0"
                                font.family: root.family
                                font.pixelSize: root.bigSize
                                font.variableAxes: root.axes
                            }
                            Column {
                                y: -wheel.digit * wheel.height
                                Behavior on y {
                                    NumberAnimation {
                                        duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: Appearance.animationCurves.expressiveDefaultSpatial
                                    }
                                }
                                Repeater {
                                    model: 10
                                    Text {
                                        required property int index
                                        width: wheel.width
                                        height: wheel.height
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                        text: `${index}`
                                        color: Appearance.colors.colOnSurface
                                        font.family: root.family
                                        font.pixelSize: root.bigSize
                                        font.variableAxes: root.axes
                                    }
                                }
                            }
                        }
                    }
                    Text {
                        height: parent.height
                        verticalAlignment: Text.AlignVCenter
                        topPadding: -root.bigSize * 0.32
                        leftPadding: 6
                        text: "%"
                        color: root.accent
                        font.family: root.family
                        font.pixelSize: root.bigSize * 0.36
                        font.variableAxes: root.axes
                    }
                }

                // Words (Muted / On / Off / fan profile)
                Text {
                    id: word
                    visible: !root.osd.valueIsNumber
                    height: parent.height
                    verticalAlignment: Text.AlignVCenter
                    text: root.osd.valueText
                    color: Appearance.colors.colOnSurface
                    font.family: root.family
                    font.pixelSize: root.bigSize
                    font.variableAxes: root.axes
                    Behavior on text {
                        SequentialAnimation {
                            NumberAnimation {
                                target: word
                                property: "opacity"
                                to: 0
                                duration: 90
                            }
                            PropertyAction {}
                            NumberAnimation {
                                target: word
                                property: "opacity"
                                to: 1
                                duration: 160
                            }
                        }
                    }
                }
            }

            // Level line
            Item {
                width: 520
                height: 18
                Rectangle {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - 8
                    height: 6
                    radius: 3
                    color: Qt.rgba(1, 1, 1, 0.18)
                    Rectangle {
                        height: parent.height
                        radius: 3
                        width: Math.max(height, parent.width * root.clamped)
                        visible: root.clamped > 0.001
                        color: root.accent
                    }
                    // Fan: notches between the four steps
                    Repeater {
                        model: root.osd.isFan ? 3 : 0
                        Rectangle {
                            required property int index
                            x: parent.width * (index + 1) / 4 - 2
                            width: 4
                            height: parent.height
                            color: "black"
                            opacity: 0.5
                        }
                    }
                }
            }
        }
    }
}
