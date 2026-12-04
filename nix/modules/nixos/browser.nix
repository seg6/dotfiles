# ilo ships only as a Flatpak from its own repository, so it is fetched on the
# machine's first boot and kept current by Flatpak from then on.
{ pkgs, ... }:
let
  desktop = "app.ilo.browser.desktop";
in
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
}
