{
  description = "seg6's machines";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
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

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      disko,
      nix-darwin,
      nix-homebrew,
      ...
    }:
    let
      # A machine is a folder under nix/hosts. Whatever it is, it is given the
      # same arguments and its system's core and user, and adds to them there.
      machine = name: modules: {
        specialArgs = {
          inherit inputs;
          dotfiles = ./dotfiles;
        };
        modules = modules ++ [
          ./nix/hosts/${name}
          {
            networking.hostName = name;
            nixpkgs.overlays = [ self.overlays.default ];
          }
        ];
      };

      nixos =
        name:
        nixpkgs.lib.nixosSystem (
          machine name [
            disko.nixosModules.disko
            home-manager.nixosModules.home-manager
            ./nix/modules/nixos/core.nix
            ./nix/modules/nixos/user.nix
          ]
        );

      mac =
        name:
        nix-darwin.lib.darwinSystem (
          machine name [
            home-manager.darwinModules.home-manager
            nix-homebrew.darwinModules.nix-homebrew
            ./nix/modules/darwin/core.nix
            ./nix/modules/darwin/user.nix
          ]
        );

      each =
        use:
        nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-darwin" ] (
          system:
          use (
            import nixpkgs {
              inherit system;
              overlays = [ self.overlays.default ];
            }
          )
        );
    in
    {
      nixosConfigurations = nixpkgs.lib.genAttrs [ "vm" "workstation" ] nixos;
      darwinConfigurations = nixpkgs.lib.genAttrs [ "macbook" ] mac;

      # What this repo packages itself, added to nixpkgs under the same names.
      overlays.default = import ./nix/pkgs inputs;
      packages = each (pkgs: {
        inherit (pkgs)
          ws
          felix-cli
          folio-fonts
          folio-icons
          ;
      });

      formatter = each (pkgs: pkgs.nixfmt-tree);
    };
}
