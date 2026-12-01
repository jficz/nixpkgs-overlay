{
  stdenv,
  lib,
  callPackage,
}:
let
  sources = lib.importJSON ./sources.json;
in
callPackage ./zen-browser.nix {
  zen-browser-unwrapped = callPackage ./zen-browser-unwrapped.nix {
    inherit (sources) version firefoxVersion;
    inherit (sources.${stdenv.hostPlatform.system}) url hash;
  };
}
