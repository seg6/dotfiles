# An overlay: a function from nixpkgs to the packages added to it.
inputs: final: _prev: {
  ws = final.callPackage ./ws.nix { };
  felix-cli = final.callPackage ./felix-cli.nix { };
  folio-fonts = final.callPackage ./folio-fonts.nix { };
  folio-icons = final.callPackage ./folio-icons.nix { };
  quickshell-macos = final.callPackage ./quickshell-macos.nix { src = inputs.quickshell-macos; };
}
