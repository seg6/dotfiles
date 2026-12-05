# Folio, the desktop shell: the QML Quickshell runs and the palette it reads.
# What starts it is each system's own: nix/home/linux, nix/home/darwin.
{
  config,
  lib,
  dotfiles,
  osConfig,
  ...
}:
let
  cfg = config.folio;
  inherit (import ../palette.nix) colors;

  # The headline says where the machine is: the city its time zone is named for.
  city = lib.replaceStrings [ "_" ] [ " " ] (lib.last (lib.splitString "/" osConfig.time.timeZone));

  # Links every file of a folder under dotfiles/ into ~/.config, one by one.
  # With a checkout named, the links lead there instead of into the store.
  link =
    target: folder:
    let
      root = dotfiles + "/${folder}";
      within = file: lib.removePrefix "${toString root}/" (toString file);
    in
    lib.listToAttrs (
      map (file: {
        name = "${target}/${within file}";
        value.source =
          if cfg.checkout == null then
            file
          else
            config.lib.file.mkOutOfStoreSymlink "${cfg.checkout}/dotfiles/${folder}/${within file}";
      }) (lib.filesystem.listFilesRecursive root)
    );
in
{
  options.folio.platform = lib.mkOption {
    type = lib.types.enum [
      "linux"
      "macos"
    ];
    description = "Which folder under dotfiles/ holds this system's half of the shell.";
  };

  options.folio.checkout = lib.mkOption {
    type = lib.types.nullOr lib.types.str;
    default = null;
    example = "/home/null/workspace/personal/dotfiles";
    description = ''
      A checkout of this repository to run the shell from. Edits to its QML
      then show at once, without a rebuild; a new file still needs one.
    '';
  };

  config = {
    xdg.configFile =
      link "quickshell/folio" "common/quickshell/folio"
      // link "quickshell/folio/platform" "${cfg.platform}/quickshell/folio-platform"
      // {
        "quickshell/folio/colors.json".text = builtins.toJSON colors;
        "quickshell/folio/who.json".text = builtins.toJSON {
          inherit city;
          place = city;
        };
      };
  };
}
