# The two faces the shell is set in, as the files kept in dotfiles/common/fonts.
{ runCommand }:
runCommand "folio-fonts" { } ''
  install -Dm444 -t $out/share/fonts/opentype ${../../dotfiles/common/fonts}/*.otf
  install -Dm444 -t $out/share/fonts/truetype ${../../dotfiles/common/fonts}/*.ttf
''
