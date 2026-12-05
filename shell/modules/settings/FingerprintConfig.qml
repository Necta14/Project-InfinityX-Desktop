import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

/**
 * Fingerprint Unlock (Android 16 "Fingerprint Unlock" page) on top of fprintd:
 * finger map of both hands, up to 10 fingerprints (one per finger), enrollment with live
 * progress for every touch, recognition test, deleting, where fingerprint sign-in is used
 * (ii lock screen, PAM services) and sensor details.
 * Everything goes through scripts/settings/fingerprint.sh. Enrolling and deleting ask for the
 * password once through polkit (the shell's authentication dialog).
 */
ContentPage {
    id: page
    forceWidth: true

    readonly property int maxFingerprints: 10
    readonly property string helper: Quickshell.shellPath("scripts/settings/fingerprint.sh")
    // Palms down, as seen on screen: left little finger ... left thumb | right thumb ... right little finger
    readonly property var handOrder: ["left-little-finger", "left-ring-finger", "left-middle-finger", "left-index-finger", "left-thumb", "right-thumb", "right-index-finger", "right-middle-finger", "right-ring-finger", "right-little-finger"]

    // Sensor state (from `fingerprint.sh info`)
    property bool loaded: false
    property var info: ({})
    property var enrolled: []
    readonly property int enrolledCount: enrolled.length
    readonly property bool available: info.available === "1"
    readonly property int totalStages: Number(info.stages ?? 0)
    readonly property bool canAdd: available && enrolledCount < maxFingerprints
    readonly property var notEnrolled: handOrder.filter(f => !enrolled.includes(f))

    // Current (or last finished) operation, shown in the hero card
    readonly property bool busy: opProc.running
    property string op: "" // enroll, verify, delete
    property string target: "" // finger, "any" or "all"
    property string phase: "" // starting, auth, scan, done, failed, canceled
    property string message: ""
    property string tone: "neutral" // neutral, good, retry, bad
    property int stagesDone: 0
    property bool canceling: false
    property string lastLine: ""
    property bool choosing: false
    property string selectedFinger: ""
    property string pendingDelete: "" // waits for a second tap; "all" = every fingerprint
    property var lastTest: null // { ok, finger, time }
    readonly property real enrollProgress: totalStages > 0 ? Math.min(1, stagesDone / totalStages) : 0

    function fingerName(id) {
        switch (id) {
        case "left-thumb": return Translation.tr("Left thumb");
        case "left-index-finger": return Translation.tr("Left index finger");
        case "left-middle-finger": return Translation.tr("Left middle finger");
        case "left-ring-finger": return Translation.tr("Left ring finger");
        case "left-little-finger": return Translation.tr("Left little finger");
        case "right-thumb": return Translation.tr("Right thumb");
        case "right-index-finger": return Translation.tr("Right index finger");
        case "right-middle-finger": return Translation.tr("Right middle finger");
        case "right-ring-finger": return Translation.tr("Right ring finger");
        case "right-little-finger": return Translation.tr("Right little finger");
        case "any": return Translation.tr("Any saved finger");
        }
        return id;
    }
    function fingerStatus(id) {
        if (page.op === "enroll" && page.target === id && page.busy) return Translation.tr("adding…");
        return page.enrolled.includes(id) ? Translation.tr("saved") : Translation.tr("tap to add");
    }
    function touchPrompt() {
        return page.info.scanType === "swipe" ? Translation.tr("Swipe your finger across the sensor") : Translation.tr("Touch the sensor");
    }
    function setMessage(text, tone) {
        page.message = text;
        page.tone = tone;
    }
    function feedback(kind) {
        if (kind === "good") pulseAnim.restart();
        else shakeAnim.restart();
    }
    function dbusError(line) {
        return line.replace(/^.*?GDBus\.Error:[\w.]+:\s*/, "").replace(/^(Impossible to \w+|EnrollStart failed|VerifyStart failed|Failed to delete fingerprints):\s*/, "");
    }
    function fail(text) {
        if (page.phase === "done" || page.phase === "failed") return;
        page.phase = "failed";
        page.setMessage(text, "bad");
        page.feedback("bad");
    }

    // After switching PAM in the terminal: look again for a minute
    Timer {
        id: pamRefresh
        property int ticks: 0
        interval: 3000
        repeat: true
        onTriggered: {
            page.refresh();
            if (++ticks >= 20) stop();
        }
    }

    function refresh() {
        infoProc.running = false;
        infoProc.running = true;
    }
    function start(op, target, args) {
        if (page.busy) return;
        clearTimer.stop();
        page.op = op;
        page.target = target;
        page.phase = "starting";
        page.stagesDone = 0;
        page.canceling = false;
        page.lastLine = "";
        page.choosing = false;
        page.pendingDelete = "";
        page.setMessage(op === "delete" ? Translation.tr("Confirm with your password if a dialog appears") : Translation.tr("Getting the sensor ready…"), "neutral");
        opProc.command = [page.helper].concat(args);
        opProc.running = true;
    }
    function startEnroll(finger) {
        if (!page.canAdd || page.enrolled.includes(finger)) return;
        page.selectedFinger = "";
        page.contentY = 0;
        page.start("enroll", finger, ["enroll", finger]);
    }
    function startVerify(finger) {
        if (!page.available || page.enrolledCount === 0) return;
        page.contentY = 0;
        page.start("verify", finger, ["verify", finger]);
    }
    function deleteFinger(finger) {
        if (finger === "all") page.start("delete", "all", ["delete-all"]);
        else page.start("delete", finger, ["delete", finger]);
    }
    function requestDelete(finger) {
        if (page.pendingDelete === finger) {
            page.pendingDelete = "";
            page.deleteFinger(finger);
        } else {
            page.pendingDelete = finger;
            deleteConfirmTimer.restart();
        }
    }
    function cancel() {
        if (!page.busy) return;
        page.canceling = true;
        opProc.running = false;
    }
    function clearResult() {
        clearTimer.stop();
        page.op = "";
        page.target = "";
        page.phase = "";
        page.stagesDone = 0;
        page.setMessage("", "neutral");
    }

    function handleEnrollResult(result) {
        switch (result) {
        case "enroll-stage-passed":
            page.stagesDone += 1;
            page.setMessage(page.totalStages > 0 && page.stagesDone >= Math.ceil(page.totalStages * 0.6)
                ? Translation.tr("Now the edges: tilt your finger a little each time")
                : Translation.tr("Lift, then touch again"), "good");
            page.feedback("good");
            break;
        case "enroll-retry-scan":
            page.setMessage(Translation.tr("Didn't catch that. Touch the sensor again"), "retry");
            page.feedback("retry");
            break;
        case "enroll-swipe-too-short":
            page.setMessage(Translation.tr("Swipe was too short. Try again"), "retry");
            page.feedback("retry");
            break;
        case "enroll-finger-not-centered":
            page.setMessage(Translation.tr("Center your finger on the sensor"), "retry");
            page.feedback("retry");
            break;
        case "enroll-remove-and-retry":
            page.setMessage(Translation.tr("Lift your finger and try again"), "retry");
            page.feedback("retry");
            break;
        case "enroll-completed":
            if (page.totalStages > 0) page.stagesDone = page.totalStages;
            page.phase = "done";
            page.setMessage(Translation.tr("This finger can now unlock your device"), "good");
            page.feedback("good");
            break;
        case "enroll-duplicate":
            page.fail(Translation.tr("This finger is already saved as another fingerprint"));
            break;
        case "enroll-data-full":
            page.fail(Translation.tr("The sensor's memory is full. Delete a fingerprint first"));
            break;
        case "enroll-disconnected":
            page.fail(Translation.tr("The sensor was disconnected"));
            break;
        default:
            page.fail(Translation.tr("Enrollment failed. Try again"));
        }
    }
    function handleVerifyResult(result, done) {
        const time = Qt.formatTime(new Date(), "hh:mm");
        if (result === "verify-match") {
            page.phase = "done";
            page.setMessage(page.target === "any" ? Translation.tr("Recognized: this finger is saved") : Translation.tr("Recognized"), "good");
            page.lastTest = { ok: true, finger: page.target, time: time };
            page.feedback("good");
        } else if (result === "verify-no-match") {
            page.phase = "failed";
            page.setMessage(page.target === "any" ? Translation.tr("Not recognized: this finger isn't saved") : Translation.tr("Not recognized"), "bad");
            page.lastTest = { ok: false, finger: page.target, time: time };
            page.feedback("bad");
        } else if (!done) {
            page.setMessage(result === "verify-finger-not-centered" ? Translation.tr("Center your finger on the sensor")
                : result === "verify-swipe-too-short" ? Translation.tr("Swipe was too short. Try again")
                : result === "verify-remove-and-retry" ? Translation.tr("Lift your finger and try again")
                : Translation.tr("Didn't catch that. Touch the sensor again"), "retry");
            page.feedback("retry");
        } else {
            page.fail(result === "verify-disconnected" ? Translation.tr("The sensor was disconnected") : Translation.tr("The test failed. Try again"));
        }
    }
    function handleLine(raw) {
        const line = raw.trim();
        if (line.length === 0) return;
        page.lastLine = line;
        let m;
        if (page.op === "enroll") {
            if (line.startsWith("Using device")) {
                page.phase = "auth";
                page.setMessage(Translation.tr("Confirm with your password if a dialog appears"), "neutral");
                return;
            }
            if (/^Enrolling .* finger\.$/.test(line)) {
                page.phase = "scan";
                page.setMessage(page.touchPrompt(), "neutral");
                return;
            }
            m = line.match(/^Enroll result: ([a-z-]+)/);
            if (m) {
                page.handleEnrollResult(m[1]);
                return;
            }
        } else if (page.op === "verify") {
            if (line.startsWith("Using device") || line.startsWith("Listing enrolled") || line.startsWith("- #") || line.startsWith("Verifying:")) return;
            if (line === "Verify started!") {
                page.phase = "scan";
                page.setMessage(page.target === "any" ? Translation.tr("Touch the sensor with any finger") : page.touchPrompt(), "neutral");
                return;
            }
            m = line.match(/^Verify result: ([a-z-]+) \((done|not done)\)/);
            if (m) {
                page.handleVerifyResult(m[1], m[2] === "done");
                return;
            }
            if (/No fingers enrolled|not enrolled for user/.test(line)) {
                page.fail(Translation.tr("There is no saved fingerprint to test"));
                return;
            }
        } else if (page.op === "delete") {
            if (/ deleted on /.test(line)) {
                page.phase = "done";
                page.setMessage(page.target === "all" ? Translation.tr("All fingerprints were deleted") : Translation.tr("Fingerprint deleted"), "good");
                return;
            }
            if (/^No fingerprints to delete/.test(line)) {
                page.phase = "done";
                page.setMessage(Translation.tr("There was nothing to delete"), "neutral");
                return;
            }
            if (line.startsWith("Using device") || line.startsWith("Device at")) return;
        }
        // Errors, whatever the command
        if (/PermissionDenied|Not Authorized|NotAuthorized/i.test(line)) page.fail(Translation.tr("Not authorized: the password dialog was canceled"));
        else if (/AlreadyInUse|already claimed|busy/i.test(line)) page.fail(Translation.tr("The sensor is busy: another app is using it (a sudo or login prompt?)"));
        else if (/FingerAlreadyEnrolled/.test(line)) page.fail(Translation.tr("This finger is already saved"));
        else if (/NoSuchDevice|No devices/i.test(line)) page.fail(Translation.tr("No fingerprint reader found"));
        else if (/failed|Impossible|Error/i.test(line)) page.fail(page.dbusError(line));
    }
    function operationFinished(exitCode) {
        if (page.phase !== "done" && page.phase !== "failed") {
            if (page.canceling) {
                page.phase = "canceled";
                page.setMessage(Translation.tr("Canceled"), "neutral");
            } else if (exitCode !== 0) {
                page.fail(page.lastLine.length > 0 ? page.dbusError(page.lastLine) : Translation.tr("Something went wrong (exit code %1)").arg(exitCode));
            } else {
                page.phase = "done";
                if (page.message.length === 0 || page.op === "delete") page.setMessage(Translation.tr("Done"), "good");
            }
        }
        page.canceling = false;
        if (page.op === "enroll" || page.op === "delete") page.refresh();
        if (page.phase === "canceled" || (page.op === "delete" && page.phase === "done")) clearTimer.restart();
    }

    Component.onCompleted: refresh()
    Component.onDestruction: {
        // Leaving the page releases the sensor (fprintd frees it when the client goes away)
        if (opProc.running) {
            page.canceling = true;
            opProc.running = false;
        }
    }

    Process {
        id: infoProc
        command: [page.helper, "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = {};
                const fingers = [];
                text.split("\n").forEach(l => {
                    const i = l.indexOf("=");
                    if (i <= 0) return;
                    const key = l.slice(0, i);
                    const value = l.slice(i + 1).trim();
                    if (key === "finger") fingers.push(value);
                    else d[key] = value;
                });
                page.info = d;
                page.enrolled = page.handOrder.filter(f => fingers.includes(f));
                if (!page.enrolled.includes(page.selectedFinger)) page.selectedFinger = "";
                page.loaded = true;
            }
        }
    }
    Process {
        id: opProc
        stdout: SplitParser {
            onRead: line => page.handleLine(line)
        }
        onExited: (exitCode, exitStatus) => page.operationFinished(exitCode)
    }
    Timer {
        id: clearTimer
        interval: 3500
        onTriggered: if (!page.busy) page.clearResult()
    }
    Timer {
        id: deleteConfirmTimer
        interval: 4000
        onTriggered: page.pendingDelete = ""
    }

    // ---------------------------------------------------------------- Hero: sensor + live status
    ContentSection {
        Item {
            Layout.fillWidth: true
            implicitHeight: heroColumn.implicitHeight + 56

            ColumnLayout {
                id: heroColumn
                anchors {
                    left: parent.left
                    right: parent.right
                    top: parent.top
                    topMargin: 28
                    leftMargin: 24
                    rightMargin: 24
                }
                spacing: 12

                // Morphing shape with the fingerprint glyph and the enrollment ring
                Item {
                    id: heroGlyph
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 176
                    implicitHeight: 176
                    property real shakeX: 0
                    transform: Translate {
                        x: heroGlyph.shakeX
                    }

                    readonly property var stageShapes: [MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Flower, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Puffy, MaterialShape.Shape.Sunny]
                    readonly property bool scanning: page.busy && page.phase === "scan"
                    readonly property var shapeNow: {
                        if (!page.loaded || !page.available) return MaterialShape.Shape.Square;
                        if (page.phase === "done") return MaterialShape.Shape.Circle;
                        if (page.phase === "failed") return MaterialShape.Shape.Cookie4Sided;
                        if (page.op === "enroll") return heroGlyph.stageShapes[page.stagesDone % heroGlyph.stageShapes.length];
                        if (page.op === "verify") return MaterialShape.Shape.Clover4Leaf;
                        if (page.op === "delete") return MaterialShape.Shape.Pentagon;
                        return MaterialShape.Shape.Cookie12Sided;
                    }
                    readonly property color shapeColor: {
                        if (!page.available) return Appearance.m3colors.m3surfaceContainerHighest;
                        if (page.phase === "failed") return Appearance.colors.colErrorContainer;
                        if (page.tone === "retry") return Appearance.colors.colTertiaryContainer;
                        if (page.op.length > 0 && page.phase !== "canceled") return Appearance.colors.colPrimary;
                        return Appearance.colors.colPrimaryContainer;
                    }
                    readonly property color glyphColor: {
                        if (!page.available) return Appearance.colors.colOnSurfaceVariant;
                        if (page.phase === "failed") return Appearance.colors.colOnErrorContainer;
                        if (page.tone === "retry") return Appearance.colors.colOnTertiaryContainer;
                        if (page.op.length > 0 && page.phase !== "canceled") return Appearance.colors.colOnPrimary;
                        return Appearance.colors.colOnPrimaryContainer;
                    }

                    CircularProgress {
                        anchors.centerIn: parent
                        visible: page.op === "enroll" && page.phase !== "canceled"
                        implicitSize: 176
                        lineWidth: 6
                        value: page.enrollProgress
                        colPrimary: page.phase === "failed" ? Appearance.colors.colError : Appearance.colors.colPrimary
                        colSecondary: Appearance.colors.colSecondaryContainer
                        animationDuration: 500
                    }

                    // Breathing while the sensor waits for a touch
                    Item {
                        id: breather
                        anchors.centerIn: parent
                        width: 136
                        height: 136
                        SequentialAnimation on scale {
                            running: heroGlyph.scanning
                            loops: Animation.Infinite
                            alwaysRunToEnd: true
                            NumberAnimation { from: 1; to: 0.94; duration: 900; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.94; to: 1; duration: 900; easing.type: Easing.InOutSine }
                        }

                        MaterialShape {
                            id: heroShape
                            anchors.centerIn: parent
                            implicitSize: 136
                            shape: heroGlyph.shapeNow
                            color: heroGlyph.shapeColor
                            Behavior on color {
                                animation: Appearance.animation.effectsSlow.colorAnimation.createObject(this)
                            }
                            NumberAnimation on rotation {
                                running: heroGlyph.scanning
                                loops: Animation.Infinite
                                from: 0
                                to: 360
                                duration: 16000
                            }
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: !page.available ? "fingerprint_off"
                                : page.phase === "done" ? "check"
                                : page.phase === "failed" ? (page.op === "verify" ? "close" : "priority_high")
                                : page.op === "delete" ? "delete"
                                : "fingerprint"
                            iconSize: 72
                            fill: 1
                            color: heroGlyph.glyphColor
                            Behavior on color {
                                animation: Appearance.animation.effectsSlow.colorAnimation.createObject(this)
                            }
                        }
                    }

                    SequentialAnimation {
                        id: pulseAnim
                        NumberAnimation { target: heroShape; property: "scale"; to: 1.12; duration: 110; easing.type: Easing.OutCubic }
                        NumberAnimation { target: heroShape; property: "scale"; to: 1; duration: 420; easing.type: Easing.OutBack; easing.overshoot: 2.5 }
                    }
                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: heroGlyph; property: "shakeX"; to: -12; duration: 50 }
                        NumberAnimation { target: heroGlyph; property: "shakeX"; to: 12; duration: 80 }
                        NumberAnimation { target: heroGlyph; property: "shakeX"; to: -8; duration: 70 }
                        NumberAnimation { target: heroGlyph; property: "shakeX"; to: 6; duration: 60 }
                        NumberAnimation { target: heroGlyph; property: "shakeX"; to: 0; duration: 60 }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: !page.loaded ? Translation.tr("Fingerprint Unlock")
                        : !page.available ? Translation.tr("No fingerprint reader")
                        : page.op === "enroll" ? (page.phase === "done" ? Translation.tr("Fingerprint added") : page.fingerName(page.target))
                        : page.op === "verify" ? (page.target === "any" ? Translation.tr("Fingerprint test") : page.fingerName(page.target))
                        : page.op === "delete" ? (page.target === "all" ? Translation.tr("Delete all fingerprints") : page.fingerName(page.target))
                        : Translation.tr("Fingerprint Unlock")
                    font.pixelSize: Appearance.typescale.headlineSmall.size
                    color: Appearance.colors.colOnSurface
                    wrapMode: Text.Wrap
                }

                StyledText {
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    text: page.op.length > 0 ? page.message
                        : !page.loaded ? Translation.tr("Looking for the sensor…")
                        : !page.available ? (page.info.reason === "noservice" ? Translation.tr("fprintd isn't responding. Is it installed?") : Translation.tr("Connect a fingerprint reader supported by libfprint"))
                        : page.enrolledCount === 0 ? Translation.tr("Add a fingerprint to unlock with a touch")
                        : Translation.tr("%1 of %2 fingerprints saved").arg(page.enrolledCount).arg(page.maxFingerprints)
                    font.pixelSize: Appearance.typescale.bodyLarge.size
                    color: page.tone === "bad" ? Appearance.colors.colError
                        : page.tone === "retry" ? Appearance.colors.colTertiary
                        : Appearance.colors.colOnSurfaceVariant
                    wrapMode: Text.Wrap
                    Behavior on color {
                        animation: Appearance.animation.effectsFast.colorAnimation.createObject(this)
                    }
                }

                // Enrollment: touches so far + a tip that changes with every touch
                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    visible: page.op === "enroll" && page.phase !== "canceled" && page.phase !== "failed"
                    spacing: 4
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: page.totalStages > 0
                        text: Translation.tr("%1 / %2 touches").arg(page.stagesDone).arg(page.totalStages)
                        font.pixelSize: Appearance.typescale.labelLarge.size
                        font.weight: Font.Medium
                        color: Appearance.colors.colPrimary
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        visible: page.phase === "scan"
                        readonly property var tips: [Translation.tr("Tip: cover the whole sensor with the pad of your finger"), Translation.tr("Tip: move your finger slightly between touches"), Translation.tr("Tip: keep your finger clean and dry"), Translation.tr("Tip: press gently; there's no need to push hard")]
                        text: tips[page.stagesDone % tips.length]
                        font.pixelSize: Appearance.typescale.bodySmall.size
                        color: Appearance.colors.colOnSurfaceVariant
                    }
                }

                // Idle: one dot per possible fingerprint + the sensor
                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    visible: page.op.length === 0 && page.available
                    spacing: 8
                    Row {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 6
                        Repeater {
                            model: page.maxFingerprints
                            delegate: Rectangle {
                                required property int index
                                width: index < page.enrolledCount ? 20 : 10
                                height: 10
                                radius: 5
                                color: index < page.enrolledCount ? Appearance.colors.colPrimary : Appearance.colors.colOutlineVariant
                                Behavior on width {
                                    animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
                                }
                            }
                        }
                    }
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: `${page.info.name ?? ""}${page.info.scanType ? " · " + (page.info.scanType === "swipe" ? Translation.tr("swipe sensor") : Translation.tr("touch sensor")) : ""}`
                        font.pixelSize: Appearance.typescale.bodySmall.size
                        color: Appearance.colors.colOnSurfaceVariant
                    }
                }

                // Actions for the current state
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 8
                    spacing: 8
                    visible: page.available
                    M3Button {
                        visible: page.busy
                        variant: "tonal"
                        iconName: "close"
                        label: Translation.tr("Cancel")
                        onClicked: page.cancel()
                    }
                    M3Button {
                        visible: !page.busy && page.op.length === 0 && page.canAdd
                        iconName: "add"
                        label: Translation.tr("Add fingerprint")
                        onClicked: page.choosing = !page.choosing
                    }
                    // All ten fingers saved: a status chip instead of a dead button
                    Rectangle {
                        visible: !page.busy && page.op.length === 0 && !page.canAdd
                        implicitWidth: fullRow.implicitWidth + 32
                        implicitHeight: 40
                        radius: height / 2
                        color: "transparent"
                        border.width: 1
                        border.color: Appearance.colors.colOutlineVariant
                        RowLayout {
                            id: fullRow
                            anchors.centerIn: parent
                            spacing: 8
                            MaterialSymbol {
                                text: "check_circle"
                                iconSize: 20
                                fill: 1
                                color: Appearance.colors.colPrimary
                            }
                            StyledText {
                                text: Translation.tr("All %1 fingers saved").arg(page.maxFingerprints)
                                font.pixelSize: Appearance.typescale.labelLarge.size
                                font.weight: Font.Medium
                                color: Appearance.colors.colOnSurfaceVariant
                            }
                        }
                    }
                    M3Button {
                        visible: !page.busy && page.op.length === 0
                        enabled: page.enrolledCount > 0
                        variant: "tonal"
                        iconName: "touch_app"
                        label: Translation.tr("Test")
                        onClicked: page.startVerify("any")
                    }
                    M3Button {
                        visible: !page.busy && page.op === "enroll" && page.phase === "failed" && page.canAdd
                        iconName: "refresh"
                        label: Translation.tr("Try again")
                        onClicked: page.startEnroll(page.target)
                    }
                    M3Button {
                        visible: !page.busy && page.op === "enroll" && page.phase === "done" && page.canAdd
                        variant: "tonal"
                        iconName: "add"
                        label: Translation.tr("Add another")
                        onClicked: {
                            page.clearResult();
                            page.choosing = true;
                        }
                    }
                    M3Button {
                        visible: !page.busy && page.op === "verify"
                        variant: "tonal"
                        iconName: "refresh"
                        label: Translation.tr("Test again")
                        onClicked: page.startVerify(page.target)
                    }
                    M3Button {
                        visible: !page.busy && page.op.length > 0 && page.phase !== "canceled" && !(page.op === "delete" && page.phase === "done")
                        variant: page.phase === "done" ? "filled" : "text"
                        label: Translation.tr("Done")
                        onClicked: page.clearResult()
                    }
                }

                // Finger chooser
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    visible: page.choosing && !page.busy && page.op.length === 0 && page.canAdd
                    spacing: 10
                    StyledText {
                        Layout.alignment: Qt.AlignHCenter
                        text: Translation.tr("Which finger?")
                        font.pixelSize: Appearance.typescale.titleSmall.size
                        font.weight: Font.Medium
                        color: Appearance.colors.colOnSurface
                    }
                    Flow {
                        Layout.fillWidth: true
                        Layout.maximumWidth: 600
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8
                        Repeater {
                            model: page.notEnrolled
                            delegate: M3Button {
                                required property string modelData
                                size: 36
                                variant: "outlined"
                                iconName: "fingerprint"
                                label: page.fingerName(modelData)
                                onClicked: page.startEnroll(modelData)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- Finger map
    ContentSection {
        visible: page.available
        title: Translation.tr("Your fingers")

        Item {
            Layout.fillWidth: true
            implicitHeight: handsColumn.implicitHeight + 48
            ColumnLayout {
                id: handsColumn
                anchors.centerIn: parent
                spacing: 20
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 56
                    Repeater {
                        model: ["left", "right"]
                        delegate: FingerprintHand {
                            required property string modelData
                            side: modelData
                            handLabel: modelData === "left" ? Translation.tr("Left hand") : Translation.tr("Right hand")
                            enrolled: page.enrolled
                            activeFinger: page.busy && (page.op === "enroll" || page.op === "verify") ? page.target : ""
                            selectedFinger: page.selectedFinger
                            progress: page.enrollProgress
                            interactive: !page.busy
                            nameOf: id => page.fingerName(id)
                            statusOf: id => page.fingerStatus(id)
                            onFingerClicked: fingerId => {
                                if (page.enrolled.includes(fingerId)) page.selectedFinger = page.selectedFinger === fingerId ? "" : fingerId;
                                else page.startEnroll(fingerId);
                            }
                        }
                    }
                }
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 20
                    RowLayout {
                        spacing: 6
                        Rectangle {
                            implicitWidth: 12
                            implicitHeight: 12
                            radius: 6
                            color: Appearance.colors.colPrimary
                        }
                        StyledText {
                            text: Translation.tr("Saved")
                            font.pixelSize: Appearance.typescale.bodySmall.size
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                    }
                    RowLayout {
                        spacing: 6
                        Rectangle {
                            implicitWidth: 12
                            implicitHeight: 12
                            radius: 6
                            color: Appearance.m3colors.m3surfaceContainerHighest
                            border.width: 1
                            border.color: Appearance.colors.colOutlineVariant
                        }
                        StyledText {
                            text: Translation.tr("Not saved: tap to add")
                            font.pixelSize: Appearance.typescale.bodySmall.size
                            color: Appearance.colors.colOnSurfaceVariant
                        }
                    }
                }
            }
        }
    }

    // ---------------------------------------------------------------- Saved fingerprints
    ContentSection {
        visible: page.available
        title: Translation.tr("Saved fingerprints")

        SegmentedRow {
            visible: page.loaded && page.enrolledCount === 0
            interactive: false
            icon: "fingerprint"
            badgeHue: "grey"
            title: Translation.tr("No fingerprints yet")
            subtitle: Translation.tr("Add one to unlock the screen and confirm sudo with a touch")
        }

        Repeater {
            model: page.enrolled
            delegate: SegmentedRow {
                id: fingerRow
                required property string modelData
                required property int index
                readonly property bool confirming: page.pendingDelete === modelData
                readonly property bool testing: page.op === "verify" && page.target === modelData && page.busy
                icon: "fingerprint"
                badgeHue: modelData.startsWith("left") ? "purple" : "blue"
                title: page.fingerName(modelData)
                subtitle: fingerRow.testing ? page.message
                    : fingerRow.confirming ? Translation.tr("Tap delete again to remove it")
                    : (page.lastTest && page.lastTest.finger === modelData) ? (page.lastTest.ok ? Translation.tr("Recognized at %1").arg(page.lastTest.time) : Translation.tr("Not recognized at %1").arg(page.lastTest.time))
                    : Translation.tr("Fingerprint %1 · %2").arg(index + 1).arg(modelData.startsWith("left") ? Translation.tr("left hand") : Translation.tr("right hand"))
                highlighted: page.selectedFinger === modelData
                onClicked: page.selectedFinger = page.selectedFinger === modelData ? "" : modelData

                M3IconButton {
                    iconName: "touch_app"
                    variant: "standard"
                    enabled: !page.busy
                    opacity: enabled ? 1 : 0.38
                    onClicked: page.startVerify(fingerRow.modelData)
                    StyledToolTip {
                        text: Translation.tr("Test this finger")
                    }
                }
                M3IconButton {
                    iconName: fingerRow.confirming ? "delete_forever" : "delete"
                    variant: fingerRow.confirming ? "filled" : "standard"
                    enabled: !page.busy
                    opacity: enabled ? 1 : 0.38
                    colBackground: fingerRow.confirming ? Appearance.colors.colError : "transparent"
                    colBackgroundHover: fingerRow.confirming ? Appearance.colors.colErrorHover : Appearance.colors.colLayer1Hover
                    colIcon: fingerRow.confirming ? Appearance.colors.colOnError : Appearance.colors.colOnSurfaceVariant
                    onClicked: page.requestDelete(fingerRow.modelData)
                    StyledToolTip {
                        text: fingerRow.confirming ? Translation.tr("Tap again to delete") : Translation.tr("Delete")
                    }
                }
            }
        }

        SegmentedRow {
            visible: page.loaded
            interactive: page.canAdd && !page.busy
            icon: "add"
            title: Translation.tr("Add fingerprint")
            subtitle: page.canAdd ? Translation.tr("%1 of %2 used · one fingerprint per finger").arg(page.enrolledCount).arg(page.maxFingerprints)
                : Translation.tr("Maximum reached: all %1 fingers are saved").arg(page.maxFingerprints)
            opacity: page.canAdd ? 1 : 0.6
            onClicked: {
                page.clearResult();
                page.choosing = true;
                page.contentY = 0;
            }
        }
    }

    // ---------------------------------------------------------------- Test
    ContentSection {
        visible: page.available
        title: Translation.tr("Test")

        SegmentedRow {
            interactive: page.enrolledCount > 0 && !page.busy
            icon: "touch_app"
            badgeHue: "green"
            title: Translation.tr("Test fingerprint")
            subtitle: (page.lastTest && page.lastTest.finger === "any") ? (page.lastTest.ok ? Translation.tr("Last test: recognized at %1").arg(page.lastTest.time) : Translation.tr("Last test: not recognized at %1").arg(page.lastTest.time))
                : Translation.tr("Touch the sensor and see whether the finger is recognized")
            onClicked: page.startVerify("any")
            MaterialSymbol {
                visible: page.lastTest !== null && page.lastTest.finger === "any"
                text: page.lastTest?.ok ? "check_circle" : "cancel"
                iconSize: 24
                fill: 1
                color: page.lastTest?.ok ? Appearance.colors.colPrimary : Appearance.colors.colError
            }
        }
    }

    // ---------------------------------------------------------------- Where it is used
    ContentSection {
        visible: page.available
        title: Translation.tr("Use fingerprint for")

        SegmentedRow {
            id: lockRow
            icon: "lock"
            badgeHue: "purple"
            title: Translation.tr("Unlocking the lock screen")
            subtitle: Config.options.lock.useHyprlock ? Translation.tr("Hyprlock is in use: its own fingerprint option applies")
                : Translation.tr("Touch the sensor on the lock screen instead of typing the password")
            onClicked: Config.options.lock.security.fingerprint = !Config.options.lock.security.fingerprint
            StyledSwitch {
                checked: Config.options.lock.security.fingerprint
                down: lockRow.down
                onClicked: Config.options.lock.security.fingerprint = checked
            }
        }

        Repeater {
            model: [
                { key: "pam.sudo", icon: "terminal", title: Translation.tr("sudo in the terminal"), file: "/etc/pam.d/sudo" },
                { key: "pam.polkit", icon: "admin_panel_settings", title: Translation.tr("Authentication dialogs (polkit)"), file: "polkit-1" },
                { key: "pam.login", icon: "login", title: Translation.tr("Login screen"), file: "plasmalogin" },
                { key: "pam.su", icon: "switch_account", title: Translation.tr("su (switch user)"), file: "/etc/pam.d/su" }
            ]
            delegate: SegmentedRow {
                id: pamRow
                required property var modelData
                readonly property string pamState: page.info[modelData.key] ?? ""
                interactive: false
                icon: modelData.icon
                title: modelData.title
                subtitle: pamState === "on" ? Translation.tr("On: fingerprint first, then the password (PAM: %1)").arg(modelData.file)
                    : pamState === "missing" ? Translation.tr("Not present on this system")
                    : Translation.tr("Off: password only (PAM: %1)").arg(modelData.file)
                // Authentication dialogs can be switched from here (in a terminal, with sudo)
                M3Button {
                    visible: pamRow.modelData.key === "pam.polkit" && pamRow.pamState !== "missing" && pamRow.pamState !== ""
                    size: 32
                    variant: "tonal"
                    label: pamRow.pamState === "on" ? Translation.tr("Turn off") : Translation.tr("Turn on")
                    onClicked: {
                        const turnOn = pamRow.pamState !== "on";
                        SettingsActions.runInTerminal(turnOn ? Translation.tr("Fingerprint for authentication dialogs") : Translation.tr("Password only for authentication dialogs"),
                            `${SettingsActions.shellQuote(page.helper)} pam-polkit ${turnOn ? "on" : "off"}`);
                        pamRefresh.ticks = 0;
                        pamRefresh.restart();
                    }
                }
                Rectangle {
                    implicitWidth: stateText.implicitWidth + 24
                    implicitHeight: 28
                    radius: height / 2
                    color: pamRow.pamState === "on" ? Appearance.colors.colPrimaryContainer : "transparent"
                    border.width: pamRow.pamState === "on" ? 0 : 1
                    border.color: Appearance.colors.colOutlineVariant
                    StyledText {
                        id: stateText
                        anchors.centerIn: parent
                        text: pamRow.pamState === "on" ? Translation.tr("On") : Translation.tr("Off")
                        font.pixelSize: Appearance.typescale.labelMedium.size
                        font.weight: Font.Medium
                        color: pamRow.pamState === "on" ? Appearance.colors.colOnPrimaryContainer : Appearance.colors.colOnSurfaceVariant
                    }
                }
            }
        }

        SegmentedRow {
            interactive: false
            icon: "info"
            badgeHue: "grey"
            title: Translation.tr("System sign-in uses PAM")
            subtitle: Translation.tr("Authentication dialogs can be switched here (sudo, in a terminal). sudo, login and su: add pam_fprintd to /etc/pam.d as root")
        }
    }

    // ---------------------------------------------------------------- Sensor details
    ContentSection {
        title: Translation.tr("Sensor")

        SegmentedRow {
            interactive: false
            icon: page.available ? "fingerprint" : "fingerprint_off"
            badgeHue: page.available ? "cyan" : "grey"
            title: page.available ? (page.info.name ?? "") : Translation.tr("No fingerprint reader found")
            subtitle: page.info.usb ? `USB ${page.info.usb}` : (page.info.path ?? "")
            M3IconButton {
                iconName: "refresh"
                variant: "standard"
                enabled: !page.busy
                onClicked: page.refresh()
                StyledToolTip {
                    text: Translation.tr("Refresh")
                }
            }
        }
        SegmentedRow {
            visible: page.available
            interactive: false
            icon: page.info.scanType === "swipe" ? "swipe_up" : "touch_app"
            title: Translation.tr("Scan type")
            subtitle: page.info.scanType === "swipe" ? Translation.tr("Swipe: slide your finger across the sensor") : Translation.tr("Touch: rest your finger on the sensor")
        }
        SegmentedRow {
            visible: page.available
            interactive: false
            icon: "donut_large"
            title: Translation.tr("Enrollment")
            subtitle: page.totalStages > 0 ? Translation.tr("%1 touches per fingerprint").arg(page.totalStages) : Translation.tr("The sensor decides how many touches it needs")
        }
        SegmentedRow {
            visible: page.available
            interactive: false
            icon: "back_hand"
            title: Translation.tr("Capacity")
            subtitle: Translation.tr("Up to %1 fingerprints, one for each finger (%2 free)").arg(page.maxFingerprints).arg(page.maxFingerprints - page.enrolledCount)
        }
        SegmentedRow {
            interactive: false
            icon: "shield_lock"
            title: Translation.tr("Privacy")
            subtitle: Translation.tr("Never leaves this device: stored by fprintd (root only) or on the sensor chip")
        }
        SegmentedRow {
            interactive: false
            icon: "deployed_code"
            title: Translation.tr("Software")
            subtitle: `fprintd ${page.info.fprintd || "—"} · libfprint ${page.info.libfprint || "—"} · ${page.info.service === "active" ? Translation.tr("service running") : Translation.tr("service starts on demand")}`
        }
    }

    // ---------------------------------------------------------------- Remove everything
    ContentSection {
        visible: page.available && page.enrolledCount > 0
        title: Translation.tr("Remove")

        SegmentedRow {
            interactive: !page.busy
            icon: "delete_sweep"
            badgeHue: "red"
            title: Translation.tr("Delete all fingerprints")
            subtitle: page.pendingDelete === "all" ? Translation.tr("Tap again to delete all %1 fingerprints").arg(page.enrolledCount)
                : Translation.tr("Removes every saved fingerprint for this user")
            onClicked: page.requestDelete("all")
            MaterialSymbol {
                visible: page.pendingDelete === "all"
                text: "warning"
                iconSize: 24
                fill: 1
                color: Appearance.colors.colError
            }
        }
    }
}
