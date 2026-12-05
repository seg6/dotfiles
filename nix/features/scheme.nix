# Colour schemes worn without a rebuild. Every scheme of the palette is written
# out whole, a folder each, under ~/.config/dotfiles/schemes; ~/.config/dotfiles/current
# leads to the one being worn. Each feature adds its files to `scheme.files`,
# and links its program's config to `current` with `config.lib.scheme.current`.
# `scheme NAME` moves the link and tells what is running to look again.
{ config, ... }:
let
  inherit (config.palette) schemes default;
in
{
  flake.modules.homeManager.scheme =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      here = "${config.xdg.configHome}/dotfiles";

      # A file of a scheme is text, or a path when it has to be more than that
      # (a script that runs).
      write =
        name: file: content:
        if builtins.isString content then pkgs.writeText "${name}-${file}" content else content;

      folder = pkgs.linkFarm "schemes" (
        [
          {
            name = "index.json";
            path = pkgs.writeText "schemes.json" (
              builtins.toJSON (
                lib.mapAttrsToList (name: scheme: {
                  inherit name;
                  inherit (scheme) mode;
                }) schemes
              )
            );
          }
        ]
        ++ lib.concatLists (
          lib.mapAttrsToList (
            name: scheme:
            lib.mapAttrsToList (file: make: {
              name = "${name}/${file}";
              path = write name file (make scheme);
            }) (config.scheme.files // { mode = scheme: scheme.mode; })
          ) schemes
        )
      );
    in
    {
      options.scheme.files = lib.mkOption {
        type = lib.types.attrsOf (lib.types.functionTo (lib.types.either lib.types.str lib.types.path));
        default = { };
        description = ''
          What each scheme's folder holds: a file name, and how to write it from
          a scheme of the palette.
        '';
      };

      config = {
        # Where a program's config links to: the file of that name in the
        # scheme being worn.
        lib.scheme.current = file: config.lib.file.mkOutOfStoreSymlink "${here}/current/${file}";

        xdg.configFile."dotfiles/schemes".source = folder;

        # Worn from the first switch on; and again if the one worn is gone.
        home.activation.scheme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
          if [ ! -e ${lib.escapeShellArg here}/current ]; then
            run ln -sfn schemes/${default} ${lib.escapeShellArg here}/current
          fi
        '';

        home.file.".local/bin/scheme" = {
          source = ../../dotfiles/common/bin/scheme;
          executable = true;
        };
      };
    };
}
