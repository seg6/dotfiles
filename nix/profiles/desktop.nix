# A NixOS machine with a screen. A profile only gathers modules: the system's
# on one side, the home's on the other.
{
  imports = [
    ../modules/nixos/desktop.nix
    ../modules/nixos/audio.nix
    ../modules/nixos/fonts.nix
    ../modules/nixos/onepassword.nix
    ../modules/nixos/browser.nix
    ../modules/nixos/apps.nix
    ../modules/nixos/containers.nix
  ];

  home-manager.users.null.imports = [
    ../home/terminal.nix
    ../home/folio.nix
    ../home/onepassword.nix
    ../home/linux/desktop.nix
    ../home/linux/theme.nix
    ../home/linux/onepassword.nix
    ../home/linux/browser.nix
    ../home/linux/shell.nix
  ];
}
