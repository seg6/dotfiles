# Packages that are only installed, with nothing to configure: the lists in
# nix/packages, one name per line, which `dot add` and `dot rm` edit. A package
# that comes with configuration belongs to the feature it serves instead.
#
#   common.txt  the home, on every machine     linux.txt  every NixOS machine
#   mac.txt     every Mac                      casks.txt, brews.txt  Homebrew
{ lib, ... }:
let
  # The names in a list, without comments or blank lines.
  read =
    list:
    lib.filter (name: name != "") (
      map (line: lib.trim (lib.head (lib.splitString "#" line))) (
        lib.splitString "\n" (builtins.readFile (../packages + "/${list}.txt"))
      )
    );

  # A name may be an attribute path, such as nerd-fonts.jetbrains-mono.
  from =
    pkgs: list:
    map (
      name:
      lib.attrByPath (lib.splitString "." name) (throw "nix/packages/${list}.txt: nixpkgs has no ${name}")
        pkgs
    ) (read list);

  home =
    { pkgs, ... }:
    {
      home.packages = from pkgs "common";
    };
in
{
  flake.modules.nixos.packages =
    { pkgs, ... }:
    {
      environment.systemPackages = from pkgs "linux";
      hm.imports = [ home ];
    };

  flake.modules.darwin.packages =
    { pkgs, ... }:
    {
      environment.systemPackages = from pkgs "mac";
      homebrew.casks = read "casks";
      homebrew.brews = read "brews";
      hm.imports = [ home ];
    };
}
