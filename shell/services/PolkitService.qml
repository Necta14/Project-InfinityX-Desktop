pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Polkit

/**
 * Polkit authentication agent.
 * Fingerprint: when pam_fprintd is in the polkit-1 PAM stack, PAM first sends fingerprint
 * messages (no response needed), then falls back to the password prompt after a timeout or
 * too many failed tries. Those messages drive `fingerprintState` for the dialog's scanner.
 */
Singleton {
    id: root
    property alias agent: polkitAgent
    property alias active: polkitAgent.isActive
    property alias flow: polkitAgent.flow
    property bool interactionAvailable: false
    property string cleanMessage: {
        if (!root.flow) return root.lastMessage;
        return root.flow.message.endsWith(".")
            ? root.flow.message.slice(0, -1)
            : root.flow.message
    }
    property string cleanPrompt: {
        const inputPrompt = PolkitService.flow?.inputPrompt.trim() ?? "";
        const cleanedInputPrompt = inputPrompt.endsWith(":") ? inputPrompt.slice(0, -1) : inputPrompt;
        const usePasswordChars = !PolkitService.flow?.responseVisible ?? true
        return cleanedInputPrompt || (usePasswordChars ? Translation.tr("Password") : Translation.tr("Input"))
    }

    // ---- Dialog lifetime: stays up a moment after success for the confirmation animation ----
    property bool showing: false
    property bool succeeded: false
    property string lastMessage: ""
    property string lastActionId: ""
    onActiveChanged: {
        if (root.active) {
            lingerTimer.stop();
            root.showing = true;
        } else {
            settleTimer.restart();
        }
    }
    Timer {
        id: settleTimer
        interval: 60
        onTriggered: {
            if (root.active) return;
            if (root.succeeded) lingerTimer.restart();
            else root.showing = false;
        }
    }
    Timer {
        id: lingerTimer
        interval: 900
        onTriggered: if (!root.active) root.showing = false
    }

    // ---- Fingerprint ----
    // "" (none yet / not used), "scan", "retry", "nomatch"; after PAM moves on: "timeout", "failed", "error"
    property string fingerprintState: ""
    property string fingerprintText: "" // PAM's own (localized) message
    property int fingerprintFailures: 0
    property real fingerprintTryStartedAt: 0 // ms, for the countdown (pam_fprintd's timeout is per try)
    property int fingerprintTimeout: 30 // seconds, from the PAM config (pam_fprintd default 30)
    // pam_fprintd is in the polkit-1 stack (directly or through system-auth)
    property bool fingerprintConfigured: false
    property bool sessionSettled: false // A moment after each PAM session starts (avoids a scanner flash without fingers)
    readonly property bool fingerprintActive: root.flow !== null && !(root.flow?.isResponseRequired ?? false) && !root.succeeded
        && (["scan", "retry", "nomatch"].includes(root.fingerprintState)
            || (root.fingerprintConfigured && root.fingerprintState === "" && root.sessionSettled))
    // The password prompt came after the fingerprint step: why the fingerprint didn't do it
    readonly property string fingerprintFallback: ["timeout", "failed", "error"].includes(root.fingerprintState) ? root.fingerprintState : ""
    property bool passwordFailed: false

    function classifyFingerprintMessage(message) {
        const m = (message ?? "").toLowerCase();
        if (m === "") return "";
        if (/timed out|expirat/.test(m)) return "timeout";
        if (/failed to match|not match|nu .*potriv/.test(m)) return "nomatch";
        if (/unknown error|protocol error|disconnected|eroare/.test(m)) return "error";
        if (/again|din nou|o dat[aă]|too short|too fast|not centered|centrat|prea scurt/.test(m)) return "retry";
        if (/finger|fingerprint|swipe|deget|amprent|plasa[tț]i|trece[tț]i/.test(m)) return "scan";
        return "";
    }

    // A PAM session starts (new request, or a retry after a wrong password): fingerprint first again
    function resetFingerprint() {
        root.fingerprintState = "";
        root.fingerprintText = "";
        root.fingerprintFailures = 0;
        root.fingerprintTryStartedAt = Date.now();
        root.sessionSettled = false;
        settleSessionTimer.restart();
    }
    Timer {
        id: settleSessionTimer
        interval: 350
        onTriggered: root.sessionSettled = true
    }

    function handleSupplementary() {
        const message = root.flow?.supplementaryMessage ?? "";
        const kind = root.classifyFingerprintMessage(message);
        if (kind === "") return;
        root.fingerprintText = message;
        if (kind === "scan") {
            // A new try (first one, or after a failed match): pam_fprintd restarts its timeout
            if (root.fingerprintState === "nomatch")
                root.fingerprintTryStartedAt = Date.now();
        } else if (kind === "nomatch") {
            root.fingerprintFailures++;
        }
        root.fingerprintState = kind;
    }

    function cancel() {
        root.flow.cancelAuthenticationRequest()
    }

    function submit(string) {
        root.passwordFailed = false;
        root.flow.submit(string)
        root.interactionAvailable = false
    }

    Connections {
        target: root.flow
        function onSupplementaryMessageChanged() {
            root.handleSupplementary();
        }
        function onIsResponseRequiredChanged() {
            // PAM gave up on the fingerprint and asks for the password
            if (!root.flow?.isResponseRequired) return;
            if (root.fingerprintState === "nomatch" || (root.fingerprintFailures > 0 && root.fingerprintState !== "timeout"))
                root.fingerprintState = "failed";
            else if (["scan", "retry"].includes(root.fingerprintState))
                root.fingerprintState = "timeout";
        }
        function onAuthenticationFailed() {
            root.interactionAvailable = true;
            root.passwordFailed = true;
            // A new PAM session starts: the fingerprint step runs again
            root.resetFingerprint();
        }
        function onAuthenticationSucceeded() {
            root.succeeded = true;
        }
        function onIsSuccessfulChanged() {
            if (root.flow?.isSuccessful) root.succeeded = true;
        }
        function onMessageChanged() {
            if (root.flow?.message) root.lastMessage = root.cleanMessage;
        }
    }

    onFlowChanged: {
        if (!root.flow) return;
        root.succeeded = false;
        root.passwordFailed = false;
        root.resetFingerprint();
        root.lastMessage = root.cleanMessage;
        root.lastActionId = root.flow.actionId ?? "";
        root.handleSupplementary();
    }

    // Is pam_fprintd used, and with which timeout ("password in N s" countdown)
    function readPamConfig() {
        const text = `${pamPolkit.loaded ? pamPolkit.text() : ""}\n${pamSystemAuth.loaded ? pamSystemAuth.text() : ""}`;
        const line = /^\s*-?auth\s+[^\n]*pam_fprintd\.so[^\n]*$/m.exec(text);
        root.fingerprintConfigured = line !== null;
        const timeout = line ? /\btimeout=(\d+)/.exec(line[0]) : null;
        root.fingerprintTimeout = timeout ? Math.max(1, parseInt(timeout[1])) : 30;
    }
    FileView {
        id: pamPolkit
        property bool loaded: false
        path: "/etc/pam.d/polkit-1"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { loaded = true; root.readPamConfig(); }
        onLoadFailed: { loaded = false; root.readPamConfig(); }
    }
    FileView {
        id: pamSystemAuth
        property bool loaded: false
        path: "/etc/pam.d/system-auth"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { loaded = true; root.readPamConfig(); }
        onLoadFailed: { loaded = false; root.readPamConfig(); }
    }

    PolkitAgent {
        id: polkitAgent
        onAuthenticationRequestStarted: {
            root.interactionAvailable = true;
        }
    }
}
