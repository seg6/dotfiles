{
  description = "seg6's machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # nix/ is read as flake-parts modules, all of them, by import-tree.
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    import-tree.url = "github:vic/import-tree";
    # Which package has a file, for command-not-found and comma; built weekly.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Rex, the terminal multiplexer, prebuilt by its maker. The URL is the stable
    # channel; the lock records the release it found there.
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Installs Homebrew itself; nix-darwin then tells it what to install.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    # The editor's configuration uses what no release has yet.
    helix.url = "github:helix-editor/helix";
    # Claude Desktop on Linux: Anthropic's own .deb, pinned by hash and wrapped
    # by someone else's flake. The Mac has Homebrew's cask instead.
    claude-desktop = {
      url = "github:poeck/claude-desktop-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    spicetify = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Quickshell with macOS support. The repository is private, so the Mac
    # needs a GitHub token in its Nix settings; nothing else reads this input.
    quickshell-macos = {
      url = "github:seg6/quickshell/macos";
      flake = false;
    };
  };

  # Every .nix file under nix/ is a flake-parts module and is loaded without
  # being listed. A path with a part that starts with `_` is skipped: those are
  # imported by the file beside them.
  outputs = inputs: inputs.flake-parts.lib.mkFlake { inherit inputs; } (inputs.import-tree ./nix);
}
