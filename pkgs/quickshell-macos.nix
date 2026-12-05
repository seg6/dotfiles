# Quickshell from the fork that runs on macOS, built as Quickshell.app.
{
  lib,
  stdenv,
  cmake,
  ninja,
  pkg-config,
  spirv-tools,
  qt6,
  cli11,
  apple-sdk_26,
  writeShellScriptBin,
  src,
}:
let
  qt = [
    qt6.qtbase
    qt6.qtdeclarative
    qt6.qtsvg
  ];
  # The build signs the app with no identity. Here that has nothing to sign
  # with and no use: nix/home/darwin/quickshell.nix signs the copy that runs.
  codesign = writeShellScriptBin "codesign" "exit 0";
in
stdenv.mkDerivation (self: {
  pname = "quickshell-macos";
  version = "0.3.2";
  inherit src;

  nativeBuildInputs = [
    cmake
    ninja
    pkg-config
    spirv-tools
    qt6.qtshadertools
    codesign
  ];
  buildInputs = qt ++ [
    qt6.qtshadertools
    cli11
    # Newer than the one nixpkgs builds with by default, for ScreenCaptureKit
    # and the rest of what the port calls.
    apple-sdk_26
  ];
  # A wrapper would stand between macOS and the app it gave permissions to.
  dontWrapQtApps = true;

  cmakeBuildType = "RelWithDebInfo";
  cmakeFlags = [
    (lib.cmakeFeature "DISTRIBUTOR" "dotfiles")
    (lib.cmakeFeature "GIT_REVISION" (src.rev or "unknown"))
    (lib.cmakeFeature "INSTALL_QML_PREFIX" qt6.qtbase.qtQmlPrefix)
  ];

  # What a wrapper would have set: where Qt's plugins are, and the QML
  # modules, Quickshell's own among them. Whatever starts the app sets these.
  passthru.environment = {
    QT_PLUGIN_PATH = lib.makeSearchPath qt6.qtbase.qtPluginPrefix qt;
    QML_IMPORT_PATH = lib.makeSearchPath qt6.qtbase.qtQmlPrefix ([ self.finalPackage ] ++ qt);
  };

  meta = {
    description = "Quickshell with macOS support";
    license = lib.licenses.lgpl3Only;
    platforms = lib.platforms.darwin;
  };
})
