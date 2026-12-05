# Working on these machines from any directory: where the checkout of this
# repository is, `dot` (the justfile, run from there), nh pointed at it, and
# nix-index, which says which package has a command that is not installed
# (and runs it once with `, <command>`).
{ config, inputs, ... }:
let
  inherit (config.me) user;

  # Declared for both systems; a host whose checkout is elsewhere says where.
  checkout =
    { config, lib, ... }:
    {
      options.checkout = lib.mkOption {
        type = lib.types.str;
        default = "${config.users.users.${user}.home}/workspace/personal/dotfiles";
        description = "Where this repository is checked out on the machine.";
      };

      config.hm =
        { lib, ... }:
        {
          imports = [ inputs.nix-index-database.homeModules.nix-index ];

          programs.nix-index.enable = true;
          programs.nix-index-database.comma.enable = true;

          home.sessionVariables = {
            DOTFILES = config.checkout;
            # `nh search` looks in the release the flake follows, not unstable.
            NH_SEARCH_CHANNEL = "nixos-${lib.trivial.release}";
          };
        };
    };
in
{
  flake.modules.nixos.dot =
    { config, ... }:
    {
      imports = [ checkout ];

      # Readable rebuild output and a diff of what changed.
      programs.nh = {
        enable = true;
        flake = config.checkout;
      };
      # It looks things up in a channel these machines don't have; nix-index
      # answers in its place.
      programs.command-not-found.enable = false;
    };

  flake.modules.darwin.dot =
    { config, ... }:
    {
      imports = [ checkout ];

      hm.programs.nh = {
        enable = true;
        flake = config.checkout;
      };
    };
}
