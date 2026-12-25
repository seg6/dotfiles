import QtQuick

// The same PAM conversation drives the lock screen and the greeter.
// Only the helper maps indices to devices and only PAM can report success.
QtObject {
    property string methods: ""
    property int selected: 0
    property int pending: 0
    property bool preview: false
    property string nodStatus: ""
    readonly property string method: selected ? methods.charAt(selected - 1) : ""
    readonly property string hint: {
        if (method === "s" || method === "t" || method === "n") {
            switch (nodStatus) {
            case "N": return "Waiting for network…";
            case "P": return "Open nod on your phone.";
            case "C": return "nod connected.";
            case "A": break;
            case "": break;
            default: return "Waiting for nod…";
            }
        }
        switch (method) {
        case "b":
        case "f": return "Use your fingerprint."
        case "s": return "Use Face ID in nod."
        case "t": return "Use Touch ID in nod."
        case "n": return "Approve in nod."
        case "": return "Choose a security key."
        default: return "Use your security key."
        }
    }

    function reset(): void {
        pending = 0;
        selected = 0;
        methods = "";
    }

    function receive(message: string): string {
        const match = /^vaultd-key-v1 (0|[1-9][0-9]?) ([bfstnyk]{1,16})$/.exec(message);
        if (!match || Number(match[1]) > match[2].length) {
            reset();
            return "";
        }
        // Never apply a click to a different list of methods.
        const reply = methods === match[2] ? pending : 0;
        pending = 0;
        methods = match[2];
        selected = Number(match[1]);
        return String(reply);
    }

    function legacy(message: string): bool {
        if (!/(touch|finger|fido|security key|authenticator)/i.test(message))
            return false;
        reset();
        methods = /finger|touch id/i.test(message) ? "f" : "k";
        selected = 1;
        return true;
    }

    function choose(index: int): void {
        if (index < 1 || index > methods.length)
            return;
        if (preview)
            selected = index;
        else
            pending = selected === index ? 0 : index;
    }

    function navigate(key: int): bool {
        const back = key === Qt.Key_Left || key === Qt.Key_Backtab;
        if (methods.length < 2 || (!back && key !== Qt.Key_Right && key !== Qt.Key_Tab))
            return false;
        const current = pending || selected || (back ? 1 : methods.length);
        choose((current - 1 + (back ? -1 : 1) + methods.length) % methods.length + 1);
        return true;
    }

    function label(index: int): string {
        const names = { b: "YubiKey Bio", f: "Fingerprint", s: "nod", t: "nod",
                        n: "nod", y: "YubiKey", k: "Security key" };
        const name = names[methods.charAt(index)];
        let count = 0, ordinal = 0;
        for (let i = 0; i < methods.length; ++i) {
            if (names[methods.charAt(i)] === name) {
                count++;
                if (i <= index)
                    ordinal = count;
            }
        }
        return count > 1 ? name + " " + ordinal : name;
    }
}
