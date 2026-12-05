# Folio, the desktop shell: the QML Quickshell runs, the palette it reads, and
# what starts it on each system — a systemd unit in the Sway session, a launchd
# agent and a signed Quickshell.app on the Mac.
{ config, ... }:
let
  inherit (config.flake.modules) homeManager;
  inherit (config.flake.lib) launchAgent;
  dotfiles = ../../dotfiles;
in
{
  flake.modules.homeManager.folio =
    {
      config,
      lib,
      osConfig,
      ...
    }:
    let
      cfg = config.folio;

      # The headline says where the machine is: the city its time zone is named for.
      city = lib.replaceStrings [ "_" ] [ " " ] (lib.last (lib.splitString "/" osConfig.time.timeZone));

      # Links every file of a folder under dotfiles/ into ~/.config, one by one.
      # With a checkout named, the links lead there instead of into the store.
      link =
        target: folder:
        let
          root = dotfiles + "/${folder}";
          within = file: lib.removePrefix "${toString root}/" (toString file);
        in
        lib.listToAttrs (
          map (file: {
            name = "${target}/${within file}";
            value.source =
              if cfg.checkout == null then
                file
              else
                config.lib.file.mkOutOfStoreSymlink "${cfg.checkout}/dotfiles/${folder}/${within file}";
          }) (lib.filesystem.listFilesRecursive root)
        );
    in
    {
      options.folio.platform = lib.mkOption {
        type = lib.types.enum [
          "linux"
          "macos"
        ];
        description = "Which folder under dotfiles/ holds this system's half of the shell.";
      };

      options.folio.checkout = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        example = "/home/null/workspace/personal/dotfiles";
        description = ''
          A checkout of this repository to run the shell from. Edits to its QML
          then show at once, without a rebuild; a new file still needs one.
        '';
      };

      config = {
        xdg.configFile =
          link "quickshell/folio" "common/quickshell/folio"
          // link "quickshell/folio/platform" "${cfg.platform}/quickshell/folio-platform"
          // {
            # The shell is told to read it again when the scheme changes.
            "quickshell/folio/colors.json".source = config.lib.scheme.current "colors.json";
            "quickshell/folio/who.json".text = builtins.toJSON {
              inherit city;
              place = city;
            };
          };
        # The tints ride along under their own key, for the marker strokes.
        scheme.files."colors.json" =
          { colors, tints, ... }:
          builtins.toJSON (colors // lib.optionalAttrs (tints != null) { inherit tints; });
      };
    };

  flake.modules.nixos.folio =
    { lib, pkgs, ... }:
    {
      hm = {
        imports = [ homeManager.folio ];
        folio.platform = "linux";

        home.packages = with pkgs; [
          quickshell
          # qsb, for rebuilding the shell's shaders after an edit.
          qt6.qtshadertools
        ];

        systemd.user.services.desktop-shell = {
          Unit = {
            Description = "Desktop shell";
            PartOf = [ "graphical-session.target" ];
            After = [ "graphical-session.target" ];
            StartLimitIntervalSec = 30;
            StartLimitBurst = 5;
            # A switch restarts a unit only when the unit changes. Naming the
            # QML here makes a change to it one, so the shell runs what was built.
            X-Restart-Triggers = [
              "${dotfiles + "/common/quickshell"}"
              "${dotfiles + "/linux/quickshell"}"
            ];
          };
          Service = {
            ExecStart = "${lib.getExe' pkgs.quickshell "qs"} -c folio --no-duplicate";
            # Qt on Sway has no desktop to ask which icon theme is in use.
            Environment = [ "QS_ICON_THEME=Folio" ];
            Restart = "on-failure";
            RestartSec = 2;
            KillMode = "process";
          };
          Install.WantedBy = [ "sway-session.target" ];
        };
      };
    };

  flake.modules.darwin.folio = {
    # What the Quickshell fork's own build and gate use, for working on it.
    homebrew.brews = [
      "qt"
      "cmake"
      "ninja"
      "cli11"
    ];

    hm =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        quickshell = pkgs.quickshell-macos;
        signer = "Quickshell Local Signing";

        certificate = pkgs.writeText "certificate.conf" ''
          [req]
          distinguished_name = subject
          x509_extensions = extensions
          prompt = no
          [subject]
          CN = ${signer}
          [extensions]
          basicConstraints = critical,CA:false
          keyUsage = critical,digitalSignature
          extendedKeyUsage = critical,codeSigning
        '';

        # Nix has no way to say "a certificate in a keychain", so this part is a
        # script. The certificate is made once and kept in a keychain of its own;
        # the password next to it guards nothing but the ability to sign as it.
        install = pkgs.writeShellScript "install-quickshell" ''
          set -eu
          app=$HOME/Applications/Quickshell.app
          signing=$HOME/.config/dotfiles/signing
          keychain=$signing/quickshell.keychain-db
          password=$signing/password
          installed=$signing/installed

          if [ -x "$app/Contents/MacOS/Quickshell" ] && [ "$(cat "$installed" 2>/dev/null)" = ${quickshell} ]; then
            exit 0
          fi

          if [ ! -f "$keychain" ] || [ ! -f "$password" ]; then
            mkdir -p "$signing"
            chmod 700 "$signing"
            rm -f "$keychain" "$password"
            (umask 077 && /usr/bin/openssl rand -hex 24 >"$password")
            scratch=$(mktemp -d)
            /usr/bin/openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
              -config ${certificate} \
              -keyout "$scratch/key.pem" -out "$scratch/certificate.pem" 2>/dev/null
            /usr/bin/openssl pkcs12 -export -name ${lib.escapeShellArg signer} \
              -inkey "$scratch/key.pem" -in "$scratch/certificate.pem" \
              -out "$scratch/identity.p12" -passout pass:transfer
            /usr/bin/security create-keychain -p "$(cat "$password")" "$keychain"
            # No timeout: it only ever unlocks to sign a build.
            /usr/bin/security set-keychain-settings "$keychain"
            /usr/bin/security unlock-keychain -p "$(cat "$password")" "$keychain"
            /usr/bin/security import "$scratch/identity.p12" -k "$keychain" -P transfer -T /usr/bin/codesign >/dev/null
            # Lets codesign use the key without a prompt nobody is there to answer.
            /usr/bin/security set-key-partition-list -S apple-tool:,apple: -s -k "$(cat "$password")" "$keychain" >/dev/null
            rm -rf "$scratch"
          fi
          /usr/bin/security unlock-keychain -p "$(cat "$password")" "$keychain"

          rm -rf "$app"
          mkdir -p "$HOME/Applications"
          cp -R ${quickshell}/Applications/Quickshell.app "$app"
          chmod -R u+w "$app"
          /usr/bin/codesign --force --keychain "$keychain" --sign ${lib.escapeShellArg signer} "$app"
          printf '%s\n' ${quickshell} >"$installed"
        '';
      in
      {
        imports = [ homeManager.folio ];
        folio.platform = "macos";

        launchd.agents.folio = {
          enable = true;
          config = launchAgent config "folio" {
            ProgramArguments = [
              "${config.home.homeDirectory}/Applications/Quickshell.app/Contents/MacOS/Quickshell"
              "--config"
              "folio"
              "--no-duplicate"
            ];
            EnvironmentVariables = quickshell.environment;
          };
        };

        home.activation = {
          # Quickshell.app, put where macOS expects an app and signed as the same
          # signer every time. macOS remembers what it allowed an app by its
          # signature; unsigned, every rebuild would be a new app that has to be
          # allowed everything again. Before the agents are started, so that the
          # shell's starts the new build.
          quickshell = lib.hm.dag.entryBetween [ "setupLaunchAgents" ] [ "writeBoundary" ] "run ${install}";

          # Takes cmd+space (symbolic hotkey 64) from Spotlight, for the shell's
          # launcher. Added to the hotkeys macOS already has rather than replacing them.
          freeCommandSpace = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
            run /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 64 \
              '<dict><key>enabled</key><false/><key>value</key><dict><key>type</key><string>standard</string><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>1048576</integer></array></dict></dict>'
            run /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
          '';
        };
      };
  };
}
