import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

Scope {
    id: auth

    property string user: Quickshell.env("FOLIO_GREETER_USER") || "null"
    property var sessionCommand: ["uwsm", "start", "-e", "-D", "Hyprland", "hyprland.desktop"]

    readonly property bool demoMode: Quickshell.env("FOLIO_GREETER_DEMO") === "1" || !Greetd.available

    // "starting" | "touch" | "password" | "done"
    property string mode: "starting"
    // "still" | "waiting" | "wrong" | "done"
    property string markState: "still"
    property string typed: ""
    property string verdict: ""
    property alias devices: choices
    KeyState {
        id: choices
        preview: auth.demoMode
        nodStatus: auth.demoMode ? "" : availability.hint
    }

    // Display only. The selected key and all decisions still come from PAM.
    FileView {
        id: availability
        property string hint: "-"
        path: "/run/nod/greeter"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: hint = text().trim() || "-"
        onLoadFailed: hint = "-"
    }
    readonly property string cueText: mode === "done" ? "Welcome back." : choices.hint
    property bool checking: false
    property bool waitingForResponse: false
    property bool launching: false
    property bool pendingFallbackToPassword: false

    signal passwordRejected()

    function begin(): void {
        if (launching)
            return;
        choices.reset();
        typed = "";
        verdict = "";
        waitingForResponse = false;
        pendingFallbackToPassword = false;

        if (demoMode) {
            demoState("waiting");
            return;
        }

        mode = "starting";
        markState = "still";
        checking = true;
        Greetd.createSession(auth.user);
    }

    function retryKey(): void {
        if (launching || checking)
            return;
        checking = true;
        typed = "";
        if (demoMode) {
            begin();
            return;
        }
        if (Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        restartTimer.restart();
    }

    function submitPassword(): void {
        if (checking)
            return;
        if (typed.length === 0) {
            retryKey();
            return;
        }
        if (demoMode) {
            checking = true;
            demoCheckTimer.restart();
            return;
        }
        if (!waitingForResponse)
            return;
        const answer = typed;
        typed = "";
        checking = true;
        waitingForResponse = false;
        verdict = "";
        Greetd.respond(answer);
    }

    function finishDoneAnimation(): void {
        if (mode !== "done")
            return;
        if (demoMode) {
            demoResetTimer.restart();
            return;
        }
        doLaunch();
    }

    function finishWrongAnimation(): void {
        if (pendingFallbackToPassword) {
            pendingFallbackToPassword = false;
            choices.reset();
            verdict = "";
            mode = "password";
            markState = "still";
            checking = false;
            return;
        }
        if (mode === "touch") {
            markState = "waiting";
        }
    }

    function doLaunch(): void {
        if (launching || demoMode || Greetd.state !== GreetdState.ReadyToLaunch)
            return;
        launching = true;
        launchFallbackTimer.stop();
        Greetd.launch(auth.sessionCommand, ["UWSM_SILENT_START=1"], true);
    }

    // Demo helpers for live preview
    function demoState(kind: string): void {
        if (!demoMode)
            return;
        demoResetTimer.stop();
        pendingFallbackToPassword = false;
        waitingForResponse = false;
        if (kind === "waiting" || !choices.methods)
            choices.receive("vaultd-key-v1 2 bs");
        if (kind === "waiting") {
            mode = "touch";
            markState = "waiting";
            checking = true;
            verdict = "";
        } else if (kind === "wrong") {
            mode = "touch";
            markState = "wrong";
            checking = true;
            verdict = "Use your password.";
            pendingFallbackToPassword = true;
        } else if (kind === "done") {
            mode = "done";
            markState = "done";
            checking = true;
            verdict = "";
        } else if (kind === "password") {
            mode = "password";
            markState = "still";
            checking = false;
            waitingForResponse = true;
            verdict = "";
            typed = "";
        }
    }

    Timer {
        id: restartTimer
        interval: 220
        onTriggered: auth.begin()
    }

    Timer {
        id: launchFallbackTimer
        interval: 260
        onTriggered: auth.doLaunch()
    }

    Timer {
        id: demoCheckTimer
        interval: 400
        onTriggered: {
            const ok = auth.typed === "ok" || auth.typed === "folio";
            auth.typed = "";
            auth.checking = false;
            if (ok) {
                auth.demoState("done");
            } else {
                auth.verdict = "That was not it.";
                auth.passwordRejected();
            }
        }
    }

    Timer {
        id: demoResetTimer
        interval: 1200
        onTriggered: auth.demoState("waiting")
    }

    Connections {
        target: Greetd
        enabled: !auth.demoMode

        function onAuthMessage(message: string, isError: bool, responseRequired: bool, echoResponse: bool) {
            if (message.startsWith("vaultd-key-v1 ")) {
                const reply = !isError && (!responseRequired || echoResponse)
                    ? choices.receive(message) : "";
                if (reply) {
                    auth.typed = "";
                    auth.waitingForResponse = false;
                    auth.mode = "touch";
                    auth.markState = "waiting";
                    auth.verdict = "";
                    auth.checking = true;
                }
                if (responseRequired)
                    Greetd.respond(reply);
                return;
            }
            if (responseRequired && echoResponse) {
                Greetd.respond("");
                return;
            }
            if (!responseRequired) {
                // Quickshell automatically posts the empty acknowledgment for info/error messages.
                if (!isError && choices.legacy(message)) {
                    auth.mode = "touch";
                    auth.markState = "waiting";
                    auth.checking = true;
                    auth.verdict = "";
                } else if (isError) {
                    const clean = String(message || "").trim();
                    if (clean.length > 0)
                        auth.verdict = clean;
                    if (auth.mode === "touch")
                        auth.markState = "wrong";
                }
                return;
            }

            // PAM is asking for a response (password fallback or direct password when no key is plugged in).
            auth.waitingForResponse = true;
            auth.typed = "";
            if (auth.mode === "touch") {
                auth.verdict = "Use your password.";
                auth.pendingFallbackToPassword = true;
                auth.markState = "wrong";
            } else {
                auth.mode = "password";
                auth.markState = "still";
                auth.checking = false;
                if (isError && String(message || "").trim().length > 0)
                    auth.verdict = String(message).trim();
            }
        }

        function onAuthFailure(message: string) {
            auth.typed = "";
            auth.checking = false;
            auth.waitingForResponse = false;
            auth.pendingFallbackToPassword = false;
            auth.verdict = "That was not it.";
            if (auth.mode === "touch") {
                auth.markState = "wrong";
            } else {
                auth.passwordRejected();
            }
            restartTimer.interval = 450;
            restartTimer.restart();
        }

        function onReadyToLaunch() {
            auth.typed = "";
            auth.checking = true;
            auth.waitingForResponse = false;
            auth.pendingFallbackToPassword = false;
            auth.verdict = "";
            if (auth.mode === "touch") {
                auth.mode = "done";
                auth.markState = "done";
                launchFallbackTimer.restart();
            } else {
                auth.doLaunch();
            }
        }

        function onError(err: string) {
            auth.typed = "";
            auth.checking = true;
            auth.waitingForResponse = false;
            auth.verdict = String(err || "Authentication error.");
            restartTimer.interval = 600;
            restartTimer.restart();
        }
    }

    Component.onCompleted: begin()
}
