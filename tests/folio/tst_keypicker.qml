import QtQuick
import QtTest
import "." as Folio

TestCase {
    name: "FolioKeyPicker"
    when: windowShown
    visible: true
    width: 500
    height: 100

    Folio.KeyState { id: keys }
    Folio.KeySelector {
        id: selector
        devices: keys
        available: 500
        family: "monospace"
        size: 14
        ink: "black"
        muted: "grey"
        accent: "red"
    }

    function init() {
        keys.reset();
        keys.nodStatus = "";
    }

    function test_nod_availability_is_only_a_hint() {
        keys.receive("vaultd-key-v1 2 bs");
        keys.nodStatus = "N";
        compare(keys.hint, "Waiting for network…");
        keys.nodStatus = "P";
        compare(keys.hint, "Open nod on your phone.");
        keys.nodStatus = "C";
        compare(keys.hint, "nod connected.");
        keys.nodStatus = "A";
        compare(keys.hint, "Use Face ID in nod.");
        keys.nodStatus = "unexpected";
        compare(keys.hint, "Waiting for nod…");
        compare(keys.selected, 2);
        compare(keys.pending, 0);
        keys.receive("vaultd-key-v1 1 bs");
        compare(keys.hint, "Use your fingerprint.");
        keys.nodStatus = "N";
        compare(keys.hint, "Use your fingerprint.");
        keys.receive("vaultd-key-v1 1 t");
        compare(keys.hint, "Waiting for network…");
        keys.nodStatus = "A";
        compare(keys.hint, "Use Touch ID in nod.");
    }

    function test_switch_requires_confirmation() {
        compare(keys.receive("vaultd-key-v1 2 bs"), "0");
        compare(keys.method, "s");
        compare(keys.hint, "Use Face ID in nod.");
        verify(keys.navigate(Qt.Key_Left));
        compare(keys.receive("vaultd-key-v1 2 bs"), "1");
        compare(keys.selected, 2);
        compare(keys.receive("vaultd-key-v1 1 bs"), "0");
        compare(keys.hint, "Use your fingerprint.");
        verify(keys.navigate(Qt.Key_Tab));
        compare(keys.receive("vaultd-key-v1 1 bs"), "2");
    }

    function test_list_change_drops_pending_switch() {
        keys.receive("vaultd-key-v1 1 bs");
        keys.choose(2);
        compare(keys.receive("vaultd-key-v1 1 t"), "0");
        compare(keys.hint, "Use Touch ID in nod.");
        verify(!keys.navigate(Qt.Key_Left));
        compare(keys.receive("vaultd-key-v1 1 bs"), "0");
        keys.choose(2);
        keys.reset();
        compare(keys.receive("vaultd-key-v1 1 bs"), "0");
    }

    function test_ambiguous_hardware() {
        keys.receive("vaultd-key-v1 0 bb");
        compare(keys.method, "");
        compare(keys.label(0), "YubiKey Bio 1");
        compare(keys.label(1), "YubiKey Bio 2");
        verify(keys.navigate(Qt.Key_Backtab));
        compare(keys.receive("vaultd-key-v1 0 bb"), "2");
    }

    function test_click() {
        keys.receive("vaultd-key-v1 1 bs");
        tryVerify(() => selector.width > 0);
        waitForRendering(selector);
        mouseClick(selector, selector.width - 8, selector.height / 2);
        compare(keys.receive("vaultd-key-v1 1 bs"), "2");
    }

    function test_invalid() {
        for (const msg of ["vaultd-key-v1 2 n", "vaultd-key-v1 1 alien", "vaultd-key-v1 1 b extra",
                           "vaultd-key-v1 0 ", "vaultd-key-v1 1 kkkkkkkkkkkkkkkkk", "Password: "]) {
            keys.receive("vaultd-key-v1 1 bs");
            keys.choose(2);
            compare(keys.receive(msg), "");
            compare(keys.selected, 0);
            compare(keys.pending, 0);
        }
    }

    function test_ordinary_pam_messages() {
        verify(!keys.legacy("Please verify your password"));
        verify(keys.legacy("Use your security key to approve."));
        compare(keys.method, "k");
        verify(keys.legacy("Use your fingerprint"));
        compare(keys.method, "f");
    }
}
