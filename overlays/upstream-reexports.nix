# Third-party flake packages re-exported under neutral, tool-agnostic
# attribute names so consumers never poke at `inputs.<flake>.packages`
# directly. Attrs are added only when the input flake publishes a package
# for the current system (some inputs are x86_64-only).
{ inputs }:
final: prev:
let
  lib = inputs.nixpkgs.lib;
  # name: attribute to expose; flake: input id; attr: package within it.
  flakePkg =
    name: flake: attr:
    let
      sysPkgs = inputs.${flake}.packages.${prev.stdenv.hostPlatform.system} or { };
    in
    lib.optionalAttrs (sysPkgs ? ${attr}) { ${name} = sysPkgs.${attr}; };
in
lib.foldl' lib.mergeAttrs { } [
  (flakePkg "jiratui" "jiratui" "default")
  (flakePkg "rio" "rio" "rio")
  (flakePkg "helix-editor" "helix-editor" "default")
  (flakePkg "ov-cli" "openviking" "ov-cli")
  (flakePkg "ironbar" "ironbar" "ironbar")
  (flakePkg "hex" "hex" "hex")
]
