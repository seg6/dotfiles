# A Mac. A profile only gathers modules: the system's on one side, the home's
# on the other.
{
  imports = [
    ../modules/darwin/defaults.nix
    ../modules/darwin/apps.nix
    ../modules/darwin/browser.nix
    ../modules/darwin/fonts.nix
  ];

  home-manager.users.null.imports = [
    ../home/terminal.nix
    ../home/folio.nix
    ../home/onepassword.nix
    ../home/darwin/desktop.nix
    ../home/darwin/quickshell.nix
    ../home/darwin/onepassword.nix
    ../home/darwin/shell.nix
  ];
}
