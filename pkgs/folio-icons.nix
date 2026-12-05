# An icon theme of folders drawn in the palette. Everything else is Papirus's.
{
  lib,
  runCommand,
  writeText,
  # The palette's colours; the overlay passes them in.
  colors,
}:
let
  index = writeText "index.theme" ''
    [Icon Theme]
    Name=Folio
    Comment=Folio folders and Papirus desktop icons
    Inherits=Papirus-Dark,Papirus,Adwaita,hicolor
    Directories=scalable/places
    [scalable/places]
    Size=48
    Type=Scalable
    MinSize=16
    MaxSize=256
    Context=Places
  '';

  # Each folder is the same shape with a mark of its own cut into it.
  marks = {
    folder = "";
    user-home = ''<path d="m15 29 7-6 7 6v8H15z"/>'';
    folder-download = ''<path d="M20 22h4v8h5l-7 7-7-7h5z"/>'';
    folder-documents = ''<path d="M17 22h11v14H17zm2 3v2h7v-2zm0 5v2h7v-2z" fill-rule="evenodd"/>'';
    folder-music = ''<path d="M24 21h5v4h-3v9a4 4 0 1 1-3-4v-9z"/>'';
    folder-pictures = ''<path d="M13 34 20 25l5 6 4-5 7 8z"/>'';
    folder-videos = ''<path d="m18 23 13 7-13 7z"/>'';
    folder-desktop = ''<path d="M13 22h20v12h-8v3h-4v-3h-8zm3 3v6h14v-6z" fill-rule="evenodd"/>'';
  };
  icon =
    name: mark:
    writeText "${name}.svg" (
      ''<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">''
      + ''<path fill="${colors.surface_alt}" d="M6 11h14l4 5h19v27H6z"/>''
      + ''<path fill="${colors.accent}" d="M3 7h15l4 5h20v27H3z"/>''
      + ''<path fill="${colors.bg}" d="M3 17h39v3H3z" opacity=".32"/>''
      + lib.optionalString (mark != "") ''<g fill="${colors.bg}">${mark}</g>''
      + "</svg>"
    );
in
runCommand "folio-icons" { } ''
  theme=$out/share/icons/Folio
  install -Dm444 ${index} $theme/index.theme
  ${lib.concatStrings (
    lib.mapAttrsToList (name: mark: ''
      install -Dm444 ${icon name mark} $theme/scalable/places/${name}.svg
    '') marks
  )}
''
