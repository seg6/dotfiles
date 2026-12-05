# ilo. On Linux it ships only as a Flatpak from its own repository; on the Mac
# as a disk image. Either way it updates itself, so it is fetched once, on the
# first boot or activation, and left to keep itself current.
{ config, ... }:
let
  desktop = "app.ilo.browser.desktop";
in
{
  flake.modules.nixos.browser =
    { pkgs, ... }:
    {
      services.flatpak.enable = true;

      systemd.services.ilo-browser = {
        description = "Install the ilo browser";
        wantedBy = [ "multi-user.target" ];
        wants = [ "network-online.target" ];
        after = [ "network-online.target" ];
        unitConfig.ConditionPathExists = "!/var/lib/flatpak/app/app.ilo.browser";
        path = [ pkgs.flatpak ];
        serviceConfig = {
          Type = "oneshot";
          Restart = "on-failure";
          RestartSec = 30;
        };
        script = ''
          flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
          flatpak remote-add --system --if-not-exists --no-enumerate --title=ilo \
            --gpg-import=${./ilo.gpg} ilo https://flatpak.ilobrowser.com/
          flatpak install --system --noninteractive ilo app.ilo.browser
        '';
      };

      # ilo's command line for agents; the browser itself is `flatpak run app.ilo.browser`.
      environment.systemPackages = [
        (pkgs.writeShellScriptBin "ilo" ''
          exec flatpak run --command=/app/ilo/ilo-command app.ilo.browser "$@"
        '')
      ];

      xdg.mime.defaultApplications = {
        "text/html" = desktop;
        "application/xhtml+xml" = desktop;
        "x-scheme-handler/http" = desktop;
        "x-scheme-handler/https" = desktop;
        "x-scheme-handler/about" = desktop;
        "x-scheme-handler/unknown" = desktop;
      };

      # In its sandbox, ilo's 1Password extension can neither see nor start the
      # native messaging helper. A bridge inside the sandbox asks Flatpak to
      # start it on the host instead. Both files are copied rather than linked:
      # /nix/store is not visible in the sandbox. 1Password is told to trust the
      # bridge in onepassword.nix.
      hm =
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
        };
    };

  # Copied into /Applications, since nothing in the store can update itself.
  flake.modules.darwin.browser =
    { pkgs, ... }:
    let
      image = pkgs.fetchurl {
        url = "https://github.com/MartinPTielemans/woven/releases/download/ilo-v0.3.0/ilo-mac-arm64.dmg";
        hash = "sha256-ZM//5wfapeFxaZDw4FRyBIICfHabowveS0/Vcnw+j+A=";
      };
    in
    {
      system.activationScripts.postActivation.text = ''
        if [ ! -d /Applications/ilo.app ]; then
          volume=$(mktemp -d)
          /usr/bin/hdiutil attach -quiet -nobrowse -readonly -mountpoint "$volume" ${image}
          cp -R "$volume/ilo.app" /Applications/
          /usr/bin/hdiutil detach -quiet "$volume"
          rmdir "$volume"
          # Its updater replaces the app as the person using it.
          chown -R ${config.me.user}:staff /Applications/ilo.app
        fi
      '';
    };
}
