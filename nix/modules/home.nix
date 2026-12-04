# The home every machine gives its one user. Profiles add to the imports.
{ inputs, dotfiles, ... }:
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "before-nix";
    extraSpecialArgs = { inherit inputs dotfiles; };
    users.null = {
      imports = [
        ../home/shell.nix
        ../home/editor.nix
        ../home/git.nix
      ];
      home.stateVersion = "26.11";
    };
  };
}
