pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.osdlab

// 7 · Dot Matrix — a small black LED panel in the top-right corner (Nothing-style glyphs).
// Everything is drawn with dots from a 5×7 font: label, big value, a dotted level bar and a
// detail line. It powers on like an old CRT, scans in from the left and flashes on changes.
Item {
    id: root
    required property LabState osd
    anchors.fill: parent

    readonly property color lit: osd.isDnd && osd.dnd ? Appearance.m3colors.m3tertiaryFixedDim : Appearance.m3colors.m3primaryFixedDim
    readonly property color red: "#ff4d4d"

    readonly property string tag: osd.isVolume ? "VOL" : osd.isBrightness ? "LUX" : osd.isDnd ? "DND" : "FAN"
    readonly property string big: osd.valueIsNumber ? `${osd.percent}%` : osd.valueText.toUpperCase()
    readonly property string small: {
        if (osd.isVolume)
            return osd.muted ? "OUTPUT OFF" : "SPEAKERS";
        if (osd.isBrightness)
            return "DISPLAY";
        if (osd.isDnd)
            return osd.dnd ? "SILENCED" : "ALERTS ON";
        return `${osd.rpm} RPM`;
    }
    readonly property string corner: osd.isFan ? `${osd.temp}°C` : ""

    // 5×7 glyphs, one string of 0/1 per row
    readonly property var glyphs: ({
        "0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00010", "00100", "01000", "11111"],
        "3": ["11111", "00010", "00100", "00010", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["00110", "01000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
        "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
        "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
        "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
        "D": ["11100", "10010", "10001", "10001", "10001", "10010", "11100"],
        "E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
        "F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
        "G": ["01110", "10001", "10000", "10111", "10001", "10001", "01111"],
        "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
        "I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
        "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
        "L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
        "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
        "N": ["10001", "10001", "11001", "10101", "10011", "10001", "10001"],
        "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
        "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
        "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
        "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
        "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
        "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
        "W": ["10001", "10001", "10001", "10101", "10101", "10101", "01010"],
        "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
        "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
        "%": ["11000", "11001", "00010", "00100", "01000", "10011", "00011"],
        "°": ["01100", "10010", "10010", "01100", "00000", "00000", "00000"],
        " ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"]
    })

    property real level: osd.level
    Behavior on level {
        NumberAnimation {
            duration: Appearance.animationCurves.expressiveDefaultSpatialDuration
            easing.type: Easing.OutCubic
        }
    }
    property real reveal: 0 // 0..1 scan from the left
    property real flash: 0 // 1 right after a change
    property real blink: 1

    onLevelChanged: matrix.requestPaint()
    onRevealChanged: matrix.requestPaint()
    onFlashChanged: matrix.requestPaint()
    onBlinkChanged: matrix.requestPaint()
    onBigChanged: matrix.requestPaint()
    onSmallChanged: matrix.requestPaint()
    onLitChanged: matrix.requestPaint()

    NumberAnimation {
        id: revealAnim
        target: root
        property: "reveal"
        from: 0
        to: 1
        duration: 650
        easing.type: Easing.OutCubic
    }
    NumberAnimation {
        id: flashAnim
        target: root
        property: "flash"
        from: 1
        to: 0
        duration: 450
        easing.type: Easing.OutQuad
    }
    SequentialAnimation {
        running: root.osd.isDnd && root.osd.dnd && root.osd.shown
        loops: Animation.Infinite
        onStopped: root.blink = 1
        NumberAnimation {
            target: root
            property: "blink"
            to: 0.15
            duration: 520
        }
        NumberAnimation {
            target: root
            property: "blink"
            to: 1
            duration: 520
        }
    }
    Connections {
        target: root.osd
        function onShownChanged() {
            if (root.osd.shown)
                revealAnim.restart();
        }
        function onPulseChanged() {
            if (root.osd.shown)
                flashAnim.restart();
        }
    }

    Item {
        id: panelBox
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.margins: 20
        width: 340
        height: 226

        // CRT power on / off: squash vertically, then fade
        property real yScale: root.osd.shown ? 1 : 0.02
        property real xScale: root.osd.shown ? 1 : 0.6
        transform: Scale {
            origin.x: panelBox.width / 2
            origin.y: panelBox.height / 2
            xScale: panelBox.xScale
            yScale: panelBox.yScale
        }
        Behavior on yScale {
            NumberAnimation {
                duration: root.osd.shown ? 380 : 220
                easing.type: Easing.BezierSpline
                easing.bezierCurve: root.osd.shown ? Appearance.animationCurves.expressiveDefaultSpatial : Appearance.animationCurves.emphasizedAccel
            }
        }
        Behavior on xScale {
            NumberAnimation {
                duration: root.osd.shown ? 220 : 320
                easing.type: Easing.OutCubic
            }
        }
        opacity: root.osd.shown ? 1 : 0
        Behavior on opacity {
            SequentialAnimation {
                PauseAnimation {
                    duration: root.osd.shown ? 0 : 200
                }
                NumberAnimation {
                    duration: 140
                }
            }
        }

        StyledRectangularShadow {
            target: panel
        }
        Rectangle {
            id: panel
            anchors.fill: parent
            radius: 30
            color: "#0b0b0c"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.08)
        }

        Canvas {
            id: matrix
            anchors.fill: parent
            anchors.margins: 24
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const W = width;
                const litCol = root.lit;
                const mix = (a, b, t) => Qt.rgba(a.r + (b.r - a.r) * t, a.g + (b.g - a.g) * t, a.b + (b.b - a.b) * t, 1);
                const hot = mix(litCol, Qt.rgba(1, 1, 1, 1), root.flash * 0.8);
                const dim = Qt.rgba(1, 1, 1, 0.07);
                // Left-to-right scan: dots to the right of the beam are still dark
                const visibleAt = x => Math.max(0, Math.min(1, (root.reveal * (W + 60) - x) / 60));

                const dot = (x, y, r, on, col) => {
                    const v = visibleAt(x);
                    ctx.globalAlpha = on ? Math.max(0.07, v) : 1;
                    ctx.fillStyle = on && v > 0.07 ? col : dim;
                    ctx.beginPath();
                    ctx.arc(x, y, r, 0, 2 * Math.PI);
                    ctx.fill();
                };
                const text = (str, x0, y0, pitch, col, ghost) => {
                    let x = x0;
                    for (const ch of str) {
                        const g = root.glyphs[ch] ?? root.glyphs[" "];
                        for (let r = 0; r < 7; r++)
                            for (let c = 0; c < 5; c++) {
                                const on = g[r][c] === "1";
                                if (on || ghost)
                                    dot(x + c * pitch + pitch / 2, y0 + r * pitch + pitch / 2, pitch * 0.38, on, col);
                            }
                        x += 6 * pitch;
                    }
                    return x - x0 - pitch;
                };
                const textWidth = (str, pitch) => str.length * 6 * pitch - pitch;

                // Row 1: tag + corner reading / DND recording dot
                text(root.tag, 0, 0, 4, litCol, false);
                if (root.corner !== "")
                    text(root.corner, W - textWidth(root.corner, 4), 0, 4, litCol, false);
                if (root.osd.isDnd && root.osd.dnd) {
                    ctx.globalAlpha = root.blink;
                    ctx.fillStyle = root.red;
                    ctx.beginPath();
                    ctx.arc(W - 8, 14, 7, 0, 2 * Math.PI);
                    ctx.fill();
                }

                // Row 2: big value, pitch shrinks for long words
                const pitch = Math.min(11, W / (root.big.length * 6 - 1));
                const bigY = 44 + (77 - 7 * pitch) / 2;
                text(root.big, 0, bigY, pitch, hot, true);

                // Row 3: dotted level bar
                const n = 24, barY = 140, step = W / n;
                const lv = Math.max(0, Math.min(1, root.level));
                for (let i = 0; i < n; i++) {
                    const on = (i + 0.5) / n <= lv;
                    const groupGap = root.osd.isFan && i % 6 === 5;
                    dot(step * i + step / 2, barY, groupGap ? 2.2 : 4, on, litCol);
                }

                // Row 4: detail
                text(root.small, 0, 156, 3, Qt.rgba(1, 1, 1, 0.55), false);
                ctx.globalAlpha = 1;
            }
        }
    }
}
