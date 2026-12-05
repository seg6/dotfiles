# nixpkgs installs Felix as "fx", the name the JSON viewer already has.
{ runCommand, felix-fm }:
runCommand "felix-cli" { } ''
  mkdir -p $out/bin
  ln -s ${felix-fm}/bin/fx $out/bin/felix
''
