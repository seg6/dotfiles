import QtQuick
import Quickshell
import Quickshell.Services.Pam

Scope {
    id: auth
    required property string config

    // "starting" | "touch" | "password" | "done"
    property string mode: "starting"
    // "still" | "waiting" | "wrong" | "done"
    property string markState: "still"
    property string typed: ""
    property string verdict: ""
    property alias devices: choices
    KeyState { id: choices }
    readonly property string cueText: mode === "done" ? "Unlocked." : choices.hint
    property bool waitingForResponse: false
    property bool pendingFallbackToPassword: false

    readonly property bool checking: (pam.active && !waitingForResponse) || mode === "done"

    signal passwordRejected()

    function begin(): void {
        if (!ShellState.locked)
            return;
        if (pam.active)
            pam.abort();
        choices.reset();
        typed = "";
        verdict = "";
        waitingForResponse = false;
        pendingFallbackToPassword = false;
        mode = "starting";
        markState = "still";
        restartTimer.stop();
        pam.start();
    }

    function retryKey(): void {
        if (!ShellState.locked || mode !== "password" || checking)
            return;
        begin();
    }

    function attempt(): void {
        if (mode !== "password" || !ShellState.locked)
            return;
        if (typed.length === 0) {
            if (!checking)
                retryKey();
            return;
        }
        if (waitingForResponse && pam.active) {
            const answer = typed;
            typed = "";
            verdict = "";
            waitingForResponse = false;
            pam.respond(answer);
            return;
        }
        if (!pam.active) {
            verdict = "";
            pam.start();
        }
    }

    function finishDoneAnimation(): void {
        if (mode !== "done")
            return;
        unlockFallbackTimer.stop();
        ShellState.locked = false;
    }

    function finishWrongAnimation(): void {
        if (pendingFallbackToPassword) {
            pendingFallbackToPassword = false;
            choices.reset();
            verdict = "";
            mode = "password";
            markState = "still";
            return;
        }
        if (mode === "touch")
            markState = "waiting";
    }

    Timer {
        id: unlockFallbackTimer
        interval: 720
        onTriggered: auth.finishDoneAnimation()
    }

    Timer {
        id: restartTimer
        interval: 450
        onTriggered: if (ShellState.locked) auth.begin()
    }

    Connections {
        target: ShellState
        function onLockedChanged() {
            if (ShellState.locked) {
                auth.begin();
            } else {
                unlockFallbackTimer.stop();
                restartTimer.stop();
                if (pam.active)
                    pam.abort();
                auth.typed = "";
                auth.verdict = "";
                choices.reset();
                auth.mode = "starting";
                auth.markState = "still";
                auth.waitingForResponse = false;
                auth.pendingFallbackToPassword = false;
            }
        }
    }

    PamContext {
        id: pam
        config: Quickshell.env("FOLIO_PAM_CONFIG") || auth.config
        configDirectory: Quickshell.env("FOLIO_PAM_DIRECTORY") || "/etc/pam.d"

        onPamMessage: {
            if (message.startsWith("vaultd-key-v1 ")) {
                const reply = !messageIsError && (!responseRequired || responseVisible)
                    ? choices.receive(message) : "";
                if (reply) {
                    auth.typed = "";
                    auth.waitingForResponse = false;
                    auth.mode = "touch";
                    auth.markState = "waiting";
                    auth.verdict = "";
                }
                if (responseRequired)
                    respond(reply);
                return;
            }
            if (responseRequired && responseVisible) {
                respond("");
                return;
            }
            if (!responseRequired) {
                if (!messageIsError && choices.legacy(message)) {
                    auth.mode = "touch";
                    auth.markState = "waiting";
                    auth.verdict = "";
                } else if (messageIsError) {
                    const clean = String(message || "").trim();
                    if (clean.length > 0)
                        auth.verdict = clean;
                    if (auth.mode === "touch")
                        auth.markState = "wrong";
                }
                return;
            }

            if (auth.mode === "password" && auth.typed.length > 0) {
                const answer = auth.typed;
                auth.typed = "";
                auth.waitingForResponse = false;
                respond(answer);
                return;
            }

            auth.waitingForResponse = true;
            if (auth.mode === "touch") {
                auth.verdict = "Use your password.";
                auth.pendingFallbackToPassword = true;
                auth.markState = "wrong";
            } else {
                auth.mode = "password";
                auth.markState = "still";
            }
        }

        onCompleted: result => {
            if (!ShellState.locked)
                return;
            auth.typed = "";
            auth.waitingForResponse = false;
            auth.pendingFallbackToPassword = false;
            if (result === PamResult.Success) {
                auth.verdict = "";
                if (auth.mode === "touch") {
                    auth.mode = "done";
                    auth.markState = "done";
                    unlockFallbackTimer.restart();
                } else {
                    ShellState.locked = false;
                }
            } else {
                auth.verdict = result === PamResult.MaxTries
                    ? "Too many tries. Wait a moment."
                    : "That was not it.";
                if (auth.mode === "touch") {
                    auth.markState = "wrong";
                } else {
                    auth.passwordRejected();
                }
                if (ShellState.locked && result !== PamResult.MaxTries)
                    restartTimer.restart();
            }
        }

        onError: {
            auth.typed = "";
            auth.waitingForResponse = false;
            auth.pendingFallbackToPassword = false;
            auth.mode = "password";
            auth.markState = "still";
            auth.verdict = "The password could not be checked.";
        }
    }
}
