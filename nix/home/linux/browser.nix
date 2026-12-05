# ilo runs in a Flatpak sandbox, so 1Password's browser extension cannot see
# or start the native messaging helper. A bridge inside the sandbox asks
# Flatpak to start it on the host instead. Both files are copied rather than
# linked: /nix/store is not visible in the sandbox. The system's side, which
# tells 1Password to trust the bridge, is in nix/modules/nixos/onepassword.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  hosts = "${config.home.homeDirectory}/.var/app/app.ilo.browser/config/ilo/NativeMessagingHosts";
  bridge = pkgs.writeText "1password-bridge" ''
    #!/bin/sh
    exec flatpak-spawn --host /run/wrappers/bin/1Password-BrowserSupport "$@"
  '';
  manifest = pkgs.writeText "com.1password.1password.json" (
    builtins.toJSON {
      name = "com.1password.1password";
      description = "1Password BrowserSupport";
      path = "${hosts}/1password-bridge";
      type = "stdio";
      allowed_origins = [
        "chrome-extension://hjlinigoblmkhjejkmbegnoaljkphmgo/"
        "chrome-extension://bkpbhnjcbehoklfkljkkbbmipaphipgl/"
        "chrome-extension://gejiddohjgogedgjnonbofjigllpkmbf/"
        "chrome-extension://khgocmkkpikpnmmkgmdnfckapcdkgfaf/"
        "chrome-extension://aeblfdkhhhdcdjpifhhbdiojplfjncoa/"
        "chrome-extension://dppgmdbiimibapkepcbdbmkaabgiofem/"
      ];
    }
  );
in
{
  home.activation.iloOnePassword = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p "${hosts}"
    run install -m 0755 ${bridge} "${hosts}/1password-bridge"
    run install -m 0644 ${manifest} "${hosts}/com.1password.1password.json"
  '';

  # flatpak-spawn --host needs to talk to Flatpak itself.
  xdg.dataFile."flatpak/overrides/app.ilo.browser".text = ''
    [Session Bus Policy]
    org.freedesktop.Flatpak=talk
  '';
}
