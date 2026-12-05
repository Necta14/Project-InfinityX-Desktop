import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.services
import qs.modules.common
import qs.modules.common.functions
import qs.modules.common.widgets

/**
 * Authentication dialog (polkit), Material 3 Expressive.
 * With pam_fprintd in the polkit-1 stack the fingerprint comes first (animated scanner with a
 * countdown to the password field), then the password. Success plays a short confirmation.
 */
Item {
    id: root
    focus: true

    readonly property bool usePasswordChars: !PolkitService.flow?.responseVisible ?? true
    readonly property bool succeeded: PolkitService.succeeded
    readonly property bool fingerprint: PolkitService.fingerprintActive
    readonly property bool passwordMode: !succeeded && !fingerprint && (PolkitService.flow?.isResponseRequired ?? false)
    readonly property string fpState: PolkitService.fingerprintState
    readonly property string scannerMode: {
        if (root.succeeded) return "success";
        if (root.fingerprint) return root.fpState === "retry" ? "retry" : root.fpState === "nomatch" ? "nomatch" : "scan";
        return "password";
    }

    // Countdown until pam_fprintd gives up and PAM asks for the password
    property real now: Date.now()
    Timer {
        running: root.fingerprint
        repeat: true
        interval: 100
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }
    readonly property real secondsLeft: Math.max(0, PolkitService.fingerprintTimeout - (root.now - PolkitService.fingerprintTryStartedAt) / 1000)

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape && !root.succeeded) {
            PolkitService.cancel();
            event.accepted = true;
        }
    }

    function submit() {
        if (!PolkitService.interactionAvailable || !root.passwordMode) return;
        PolkitService.submit(inputField.text);
    }

    Connections {
        target: PolkitService
        function onInteractionAvailableChanged() {
            if (!PolkitService.interactionAvailable) return;
            inputField.text = "";
            if (root.passwordMode) inputField.forceActiveFocus();
        }
        function onPasswordFailedChanged() {
            if (PolkitService.passwordFailed) fieldShake.restart();
        }
        function onSucceededChanged() {
            if (PolkitService.succeeded) fadeOutTimer.restart();
        }
    }
    onPasswordModeChanged: {
        if (passwordMode) {
            inputField.text = "";
            inputField.forceActiveFocus();
        } else {
            root.forceActiveFocus();
        }
    }

    // Fade the card out at the end of the success animation
    property bool fadingOut: false
    Timer {
        id: fadeOutTimer
        interval: 680
        onTriggered: root.fadingOut = true
    }

    // Scrim
    Rectangle {
        anchors.fill: parent
        color: Appearance.colors.colScrim
        opacity: card.shown && !root.fadingOut ? 1 : 0
        Behavior on opacity {
            animation: Appearance.animation.elementMoveFast.numberAnimation.createObject(this)
        }
        MouseArea {
            anchors.fill: parent
        }
    }

    Rectangle {
        id: card
        property bool shown: false
        Component.onCompleted: shown = true

        anchors.centerIn: parent
        width: 440
        height: column.implicitHeight + 48
        radius: Appearance.shape.extraLarge
        color: Appearance.m3colors.m3surfaceContainerHigh
        border.width: 1
        border.color: Appearance.colors.colLayer0Border

        opacity: shown && !root.fadingOut ? 1 : 0
        scale: !shown ? 0.9 : root.fadingOut ? 0.96 : 1
        Behavior on opacity {
            animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
        }
        Behavior on scale {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }
        Behavior on height {
            animation: Appearance.animation.elementMove.numberAnimation.createObject(this)
        }

        MouseArea { // Clicks on the card don't reach the scrim
            anchors.fill: parent
        }

        ColumnLayout {
            id: column
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
                margins: 24
            }
            spacing: 14

            FingerprintScanner {
                Layout.alignment: Qt.AlignHCenter
                mode: root.scannerMode
                countdown: PolkitService.fingerprintTimeout > 0 ? root.secondsLeft / PolkitService.fingerprintTimeout : 0
                showCountdown: root.fingerprint && PolkitService.fingerprintTryStartedAt > 0
            }

            // Title
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.typescale.headlineSmall.size
                color: Appearance.colors.colOnSurface
                text: {
                    switch (root.scannerMode) {
                    case "success": return Translation.tr("Verified");
                    case "scan": return Translation.tr("Touch the fingerprint sensor");
                    case "retry": return Translation.tr("Try again");
                    case "nomatch": return Translation.tr("Not recognized");
                    default: return Translation.tr("Authentication required");
                    }
                }
            }

            // Status
            StyledText {
                Layout.fillWidth: true
                Layout.topMargin: -8
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                font.pixelSize: Appearance.typescale.bodyMedium.size
                color: root.scannerMode === "nomatch" ? Appearance.colors.colError : Appearance.colors.colOnSurfaceVariant
                text: {
                    switch (root.scannerMode) {
                    case "success":
                        return Translation.tr("Access granted");
                    case "scan":
                        return root.secondsLeft > 0.5 ? Translation.tr("Or wait %1 s to type your password").arg(Math.ceil(root.secondsLeft))
                            : Translation.tr("Switching to the password…");
                    case "retry":
                        return PolkitService.fingerprintText || Translation.tr("Place your finger on the sensor again");
                    case "nomatch":
                        return PolkitService.fingerprintFailures > 1 ? Translation.tr("Attempt %1. Keep an enrolled finger flat and still").arg(PolkitService.fingerprintFailures)
                            : Translation.tr("Use an enrolled finger and keep it still");
                    default:
                        switch (PolkitService.fingerprintFallback) {
                        case "timeout": return Translation.tr("Fingerprint timed out. Type your password");
                        case "failed": return Translation.tr("Fingerprint not recognized. Type your password");
                        case "error": return Translation.tr("Fingerprint unavailable. Type your password");
                        default: return Translation.tr("Type your password to continue");
                        }
                    }
                }
            }

            // What is being authorized
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 2
                implicitHeight: messageRow.implicitHeight + 24
                radius: Appearance.shape.large
                color: Appearance.colors.colSurfaceContainerHighest
                visible: PolkitService.cleanMessage !== ""
                RowLayout {
                    id: messageRow
                    anchors {
                        fill: parent
                        topMargin: 12
                        bottomMargin: 12
                        leftMargin: 16
                        rightMargin: 16
                    }
                    spacing: 12
                    MaterialSymbol {
                        Layout.alignment: Qt.AlignTop
                        text: "admin_panel_settings"
                        iconSize: 22
                        fill: 1
                        color: Appearance.colors.colPrimary
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        StyledText {
                            Layout.fillWidth: true
                            wrapMode: Text.Wrap
                            font.pixelSize: Appearance.typescale.bodyMedium.size
                            color: Appearance.colors.colOnSurface
                            text: PolkitService.cleanMessage
                        }
                        StyledText {
                            Layout.fillWidth: true
                            visible: text !== ""
                            elide: Text.ElideMiddle
                            font.family: Appearance.font.family.monospace
                            font.pixelSize: Appearance.typescale.labelSmall.size
                            color: Appearance.colors.colOnSurfaceVariant
                            text: PolkitService.flow?.actionId ?? PolkitService.lastActionId
                        }
                    }
                }
            }

            // Password
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                visible: root.passwordMode
                MaterialTextField {
                    id: inputField
                    Layout.fillWidth: true
                    enabled: PolkitService.interactionAvailable
                    placeholderText: PolkitService.cleanPrompt
                    echoMode: root.usePasswordChars ? TextInput.Password : TextInput.Normal
                    onAccepted: root.submit()
                    onTextChanged: if (text.length > 0 && PolkitService.passwordFailed) PolkitService.passwordFailed = false
                    transform: Translate {
                        id: fieldShakeOffset
                    }
                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            PolkitService.cancel();
                            event.accepted = true;
                        }
                    }
                }
                RowLayout {
                    visible: PolkitService.passwordFailed
                    Layout.leftMargin: 4
                    spacing: 6
                    MaterialSymbol {
                        text: "error"
                        iconSize: 16
                        fill: 1
                        color: Appearance.colors.colError
                    }
                    StyledText {
                        font.pixelSize: Appearance.typescale.bodySmall.size
                        color: Appearance.colors.colError
                        text: Translation.tr("Wrong password. Try again")
                    }
                }
            }

            // Buttons
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 2
                spacing: 8
                opacity: root.succeeded ? 0 : 1
                Behavior on opacity {
                    animation: Appearance.animation.effectsFast.numberAnimation.createObject(this)
                }
                Item {
                    Layout.fillWidth: true
                }
                M3Button {
                    variant: "text"
                    label: Translation.tr("Cancel")
                    enabled: !root.succeeded
                    onClicked: PolkitService.cancel()
                }
                M3Button {
                    visible: root.passwordMode
                    enabled: PolkitService.interactionAvailable
                    variant: "filled"
                    label: Translation.tr("Authenticate")
                    onClicked: root.submit()
                }
            }
        }
    }

    SequentialAnimation {
        id: fieldShake
        NumberAnimation { target: fieldShakeOffset; property: "x"; to: -10; duration: 50; easing.type: Easing.OutQuad }
        NumberAnimation { target: fieldShakeOffset; property: "x"; to: 10; duration: 70; easing.type: Easing.InOutQuad }
        NumberAnimation { target: fieldShakeOffset; property: "x"; to: -6; duration: 65; easing.type: Easing.InOutQuad }
        NumberAnimation { target: fieldShakeOffset; property: "x"; to: 6; duration: 60; easing.type: Easing.InOutQuad }
        NumberAnimation { target: fieldShakeOffset; property: "x"; to: 0; duration: 50; easing.type: Easing.OutQuad }
    }
}
