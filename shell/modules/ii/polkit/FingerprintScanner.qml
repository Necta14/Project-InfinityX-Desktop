pragma ComponentBehavior: Bound
import QtQuick
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * Animated fingerprint for the authentication dialog (Material 3 Expressive).
 * - scan:     ripples from the shape, a light sweeping over the ridges, slowly turning cookie shape,
 *             countdown ring until PAM falls back to the password
 * - retry:    tertiary colors and a small shake (finger moved / too short)
 * - nomatch:  error colors, ridges lit red, a firm shake, a spiky shape
 * - success:  morphs into a circle, the fingerprint turns into a check, particles burst out
 * - password: compact lock badge (the fingerprint step is over or not used)
 */
Item {
    id: root

    property string mode: "scan" // scan, retry, nomatch, success, password
    property real countdown: 1 // 1 -> 0 until the password field (scan modes only)
    property bool showCountdown: false

    readonly property bool scanning: mode === "scan" || mode === "retry"
    readonly property bool compact: mode === "password"
    readonly property real fullSize: 176
    readonly property real shapeSize: 112

    implicitWidth: fullSize
    implicitHeight: compact ? 88 : fullSize
    Behavior on implicitHeight {
        animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
    }

    readonly property color containerColor: {
        switch (mode) {
        case "success": return Appearance.colors.colPrimary;
        case "nomatch": return Appearance.colors.colErrorContainer;
        case "retry": return Appearance.colors.colTertiaryContainer;
        case "password": return Appearance.colors.colSecondaryContainer;
        default: return Appearance.colors.colPrimaryContainer;
        }
    }
    readonly property color glyphColor: {
        switch (mode) {
        case "success": return Appearance.colors.colOnPrimary;
        case "nomatch": return Appearance.colors.colOnErrorContainer;
        case "retry": return Appearance.colors.colOnTertiaryContainer;
        case "password": return Appearance.colors.colOnSecondaryContainer;
        default: return Appearance.colors.colOnPrimaryContainer;
        }
    }
    readonly property color accent: mode === "nomatch" ? Appearance.colors.colError
        : mode === "retry" ? Appearance.colors.colTertiary : Appearance.colors.colPrimary

    onModeChanged: {
        if (mode !== "success") {
            check.opacity = 0;
            check.scale = 0.3;
        }
        if (mode === "nomatch") {
            lightUp.restart();
            shake.amplitude = 14;
            shake.restart();
        } else if (mode === "retry") {
            shake.amplitude = 7;
            shake.restart();
        } else if (mode === "success") {
            successPop.restart();
            burst.restart();
        }
    }

    // Everything shakes together
    Item {
        id: stage
        width: root.fullSize
        height: root.fullSize
        anchors.centerIn: parent
        scale: root.compact ? 0.62 : 1
        Behavior on scale {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }
        transform: Translate {
            id: shakeOffset
        }

        // Ripples: three rings, then a short rest
        Repeater {
            model: 3
            delegate: Rectangle {
                id: ring
                required property int index
                anchors.centerIn: parent
                width: root.shapeSize
                height: width
                radius: width / 2
                color: "transparent"
                border.width: 2
                border.color: root.accent
                opacity: 0
                SequentialAnimation {
                    running: root.scanning
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) ring.opacity = 0
                    PauseAnimation {
                        duration: ring.index * 650
                    }
                    ParallelAnimation {
                        NumberAnimation {
                            target: ring
                            property: "scale"
                            from: 1
                            to: 1.55
                            duration: 1950
                            easing.type: Easing.OutCubic
                        }
                        NumberAnimation {
                            target: ring
                            property: "opacity"
                            from: 0.5
                            to: 0
                            duration: 1950
                            easing.type: Easing.OutQuad
                        }
                    }
                    PauseAnimation {
                        duration: (2 - ring.index) * 650 + 500
                    }
                }
            }
        }

        // Countdown to the password field
        CircularProgress {
            anchors.centerIn: parent
            implicitSize: root.shapeSize + 34
            width: implicitSize
            height: implicitSize
            lineWidth: 4
            value: root.countdown
            enableAnimation: false
            colPrimary: root.accent
            colSecondary: ColorUtils.transparentize(root.accent, 0.85)
            opacity: root.showCountdown && root.scanning ? 1 : 0
            Behavior on opacity {
                animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
            }
        }

        // Success particles
        Repeater {
            model: 10
            delegate: Rectangle {
                id: particle
                required property int index
                readonly property real angle: index * Math.PI * 2 / 10 + 0.3
                property real distance: 0
                width: index % 2 === 0 ? 10 : 7
                height: width
                radius: width / 2
                color: index % 3 === 0 ? Appearance.colors.colTertiary : Appearance.colors.colPrimary
                x: stage.width / 2 - width / 2 + Math.cos(angle) * distance
                y: stage.height / 2 - height / 2 + Math.sin(angle) * distance
                opacity: 0
                Connections {
                    target: burst
                    function onStarted() {
                        particleAnim.restart();
                    }
                }
                ParallelAnimation {
                    id: particleAnim
                    NumberAnimation {
                        target: particle
                        property: "distance"
                        from: root.shapeSize / 2 - 6
                        to: root.shapeSize / 2 + 30 + (particle.index % 3) * 8
                        duration: 620
                        easing.type: Easing.OutCubic
                    }
                    SequentialAnimation {
                        NumberAnimation {
                            target: particle
                            property: "opacity"
                            from: 0
                            to: 1
                            duration: 90
                        }
                        NumberAnimation {
                            target: particle
                            property: "opacity"
                            to: 0
                            duration: 530
                            easing.type: Easing.InQuad
                        }
                    }
                }
            }
        }

        // The shape: turns slowly while waiting, morphs with every state
        MaterialShape {
            id: shape
            anchors.centerIn: parent
            implicitSize: root.shapeSize
            color: root.containerColor
            shape: {
                switch (root.mode) {
                case "success": return MaterialShape.Shape.Circle;
                case "nomatch": return MaterialShape.Shape.SoftBoom;
                case "retry": return MaterialShape.Shape.Cookie9Sided;
                case "password": return MaterialShape.Shape.Cookie7Sided;
                default: return MaterialShape.Shape.Cookie12Sided;
                }
            }
            Behavior on color {
                animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
            }
            RotationAnimation on rotation {
                running: root.scanning
                loops: Animation.Infinite
                from: 0
                to: 360
                duration: 18000
            }
            // Gentle breathing while waiting
            SequentialAnimation on scale {
                running: root.scanning
                loops: Animation.Infinite
                NumberAnimation {
                    to: 1.045
                    duration: 1300
                    easing.type: Easing.InOutSine
                }
                NumberAnimation {
                    to: 1
                    duration: 1300
                    easing.type: Easing.InOutSine
                }
            }
        }

        // The fingerprint: dim ridges, lit ridges revealed by a sweeping light
        Item {
            id: glyphBox
            anchors.centerIn: parent
            width: 64
            height: 64
            property real sweep: 0.5
            opacity: root.mode === "success" || root.compact ? 0 : 1
            scale: root.mode === "success" ? 0.5 : 1
            Behavior on opacity {
                animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
            }
            Behavior on scale {
                animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
            }

            SequentialAnimation on sweep {
                running: root.scanning
                loops: Animation.Infinite
                NumberAnimation {
                    from: 0
                    to: 1
                    duration: 1350
                    easing.type: Easing.InOutSine
                }
                PauseAnimation {
                    duration: 150
                }
                NumberAnimation {
                    from: 1
                    to: 0
                    duration: 1350
                    easing.type: Easing.InOutSine
                }
                PauseAnimation {
                    duration: 150
                }
            }
            // No match: the whole print lights up (in red)
            NumberAnimation {
                id: lightUp
                target: glyphBox
                property: "sweep"
                to: 1
                duration: 200
                easing.type: Easing.OutQuad
            }

            MaterialSymbol {
                anchors.centerIn: parent
                text: "fingerprint"
                iconSize: 64
                fill: 0
                color: ColorUtils.transparentize(root.glyphColor, 0.6)
            }
            Item {
                id: litPart
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                }
                height: parent.height * glyphBox.sweep
                clip: true
                MaterialSymbol {
                    x: 0
                    y: 0
                    width: glyphBox.width
                    height: glyphBox.height
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "fingerprint"
                    iconSize: 64
                    fill: 0
                    color: root.glyphColor
                    Behavior on color {
                        animation: Appearance.animation.elementMoveFast.colorAnimation.createObject(this)
                    }
                }
            }
            // The light at the edge of the sweep
            Rectangle {
                visible: root.scanning
                anchors.horizontalCenter: parent.horizontalCenter
                y: parent.height * glyphBox.sweep - height / 2
                width: parent.width + 18
                height: 14
                radius: height / 2
                gradient: Gradient {
                    GradientStop {
                        position: 0
                        color: ColorUtils.transparentize(root.accent, 1)
                    }
                    GradientStop {
                        position: 0.5
                        color: ColorUtils.transparentize(root.accent, 0.55)
                    }
                    GradientStop {
                        position: 1
                        color: ColorUtils.transparentize(root.accent, 1)
                    }
                }
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width - 10
                    height: 2
                    radius: 1
                    color: root.accent
                }
            }
        }

        // Success check
        MaterialSymbol {
            id: check
            anchors.centerIn: parent
            text: "check"
            iconSize: 60
            fill: 1
            color: Appearance.colors.colOnPrimary
            opacity: 0
            scale: 0.3
        }

        // Password step: lock badge
        MaterialSymbol {
            anchors.centerIn: parent
            text: "lock"
            iconSize: 56
            fill: 1
            color: root.glyphColor
            opacity: root.compact ? 1 : 0
            Behavior on opacity {
                animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
            }
        }
    }

    SequentialAnimation {
        id: shake
        property real amplitude: 12
        NumberAnimation { target: shakeOffset; property: "x"; to: -shake.amplitude; duration: 55; easing.type: Easing.OutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: shake.amplitude; duration: 75; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: -shake.amplitude * 0.6; duration: 70; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: shake.amplitude * 0.6; duration: 65; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: -shake.amplitude * 0.25; duration: 60; easing.type: Easing.InOutQuad }
        NumberAnimation { target: shakeOffset; property: "x"; to: 0; duration: 55; easing.type: Easing.OutQuad }
    }

    // Check pops in with an overshoot, the shape bounces
    ParallelAnimation {
        id: successPop
        SequentialAnimation {
            PauseAnimation { duration: 90 }
            ParallelAnimation {
                NumberAnimation { target: check; property: "opacity"; from: 0; to: 1; duration: 160 }
                NumberAnimation { target: check; property: "scale"; from: 0.3; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.2 }
            }
        }
        SequentialAnimation {
            NumberAnimation { target: shape; property: "scale"; to: 0.9; duration: 110; easing.type: Easing.OutQuad }
            NumberAnimation { target: shape; property: "scale"; to: 1.1; duration: 220; easing.type: Easing.OutQuad }
            NumberAnimation { target: shape; property: "scale"; to: 1; duration: 260; easing.type: Easing.OutBack }
        }
    }
    // Only a trigger for the particles
    PauseAnimation {
        id: burst
        duration: 1
    }
}
