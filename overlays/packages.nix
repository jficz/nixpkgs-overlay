# Packages maintained here, exposed via callPackage from pkgs/by-name/.
# The exposed set derives from registry.nix; add a by-name entry there
# and it lands here automatically.
{ registry }:
final: prev:
let
  inherit (prev) lib;
  byName = lib.filterAttrs (name: def: def.by-name or false) registry;
in
builtins.mapAttrs (name: _: prev.callPackage (./../pkgs/by-name/${lib.strings.substring 0 2 name}/${name}/package.nix) { }) byName
