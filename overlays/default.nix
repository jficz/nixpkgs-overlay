{ inputs, registry }:
let
  lib = inputs.nixpkgs.lib;
in
(lib.composeManyExtensions [
  (import ./packages.nix { inherit registry; })
  (import ./upstream-reexports.nix { inherit inputs registry; })
  (import ./quirks.nix { inherit inputs; })
])
