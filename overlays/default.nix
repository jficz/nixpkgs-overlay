{ inputs }:
let
  lib = inputs.nixpkgs.lib;
in
(lib.composeManyExtensions [
  (import ./packages.nix)
  (import ./upstream-reexports.nix { inherit inputs; })
  (import ./quirks.nix { inherit inputs; })
])
