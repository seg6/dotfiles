# Quickshell.app, put where macOS expects an app and signed as the same signer
# every time. macOS remembers what it allowed an app by its signature; unsigned,
# every rebuild would be a new app that has to be allowed everything again.
{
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
  # Before the agents are started, so that the shell's starts the new build.
  home.activation.quickshell =
    lib.hm.dag.entryBetween
      [ "setupLaunchAgents" ]
      [
        "writeBoundary"
      ]
      "run ${install}";
}
