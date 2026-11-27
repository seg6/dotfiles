import QtQuick
import Quickshell
import Quickshell.Services.Pam

// Checks the password typed at the locked screen.
Scope {
    id: auth
    // The PAM service that decides.
    required property string config
    property string typed: ""
    property string verdict: ""
    readonly property bool checking: pam.active
    function attempt(): void {
        if (typed.length === 0 || pam.active)
            return;
        verdict = "";
        pam.start();
    }
    PamContext {
        id: pam
        config: Quickshell.env("FOLIO_PAM_CONFIG") || auth.config
        configDirectory: Quickshell.env("FOLIO_PAM_DIRECTORY") || "/etc/pam.d"
        onPamMessage: {
            if (responseRequired)
                respond(auth.typed);
        }
        onCompleted: result => {
            auth.typed = "";
            if (result === PamResult.Success) {
                auth.verdict = "";
                ShellState.locked = false;
            } else {
                auth.verdict = result === PamResult.MaxTries ? "Too many tries. Wait a moment." : "That was not it.";
            }
        }
        onError: {
            auth.typed = "";
            auth.verdict = "The password could not be checked.";
        }
    }
}
