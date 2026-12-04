# The workspace switcher kept in tools/cli.
{ buildGoModule }:
buildGoModule {
  pname = "ws";
  version = "0";
  src = ../../tools/cli;
  vendorHash = "sha256-wk4yUELHauVGm0Dx4W3EZr8dkiStWV3uCyIlPNEtGRo=";
  subPackages = [ "cmd/ws" ];
  meta.mainProgram = "ws";
}
