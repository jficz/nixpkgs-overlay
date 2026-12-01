# Third-party flake packages re-exported under neutral, tool-agnostic
# attribute names so consumers never poke at `inputs.<flake>.packages`
# directly. Derives from registry.nix; attrs are added only when the
# input flake publishes a package for the current system (some inputs
# are x86_64-only).
{ inputs, registry }:
final: prev:
let
  lib = inputs.nixpkgs.lib;
  flakeReexports = lib.filterAttrs (name: def: def ? flake) registry;
  expose =
    name: def:
    let
      sysPkgs = inputs.${def.flake}.packages.${prev.stdenv.hostPlatform.system} or { };
    in
    lib.optionalAttrs (sysPkgs ? ${def.attr}) { ${name} = sysPkgs.${def.attr}; };
in
lib.foldl' lib.mergeAttrs { } (lib.mapAttrsToList expose flakeReexports)
