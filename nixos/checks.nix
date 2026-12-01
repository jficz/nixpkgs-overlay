# Eval-only checks for nixosModules: each module is evaluated against
# unstable nixpkgs with a minimal config exercising its config surface.
# A misbehaving module aborts evaluation, so the derivation only builds
# when every assertion holds. Nothing is compiled.
{ nixpkgs, system, modules }:
let
  lib = nixpkgs.lib;
  inherit (nixpkgs) outPath;

  evalConfig = import (outPath + "/nixos/lib/eval-config.nix");

  cfgOf =
    name: module:
    (evalConfig {
      inherit system;
      modules = [
        {
          _module.args = {
            # keep the eval hermetic: no flake-level pkgs overrides here
          };
          nixpkgs.system = system;
        }
        module
        {
          # minimal config exercising each module's config surface;
          # extend when adding modules
          boot.initrd.bluetooth = {
            enable = true;
            devices = [ "E7:2C:CB:F0:B5:DB" ];
          };
          fileSystems."/" = {
            device = "/dev/vda";
            fsType = "ext4";
          };
          boot.loader.grub.device = "/dev/vda";
        }
      ];
    }).config;

  # one probe per module; true/false per property
  probes = lib.mapAttrsToList (
    name: module:
    let
      cfg = cfgOf name module;
      props = {
        serviceDefined = cfg.boot.initrd.systemd.services ? bluetoothd;
        btusbLoaded = builtins.elem "btusb" cfg.boot.initrd.kernelModules;
        secretSrc = (cfg.boot.initrd.secrets."/var/lib/bluetooth" or null) == "/var/lib/initrd-bluetooth";
        deviceSelected = builtins.elem "E7:2C:CB:F0:B5:DB" cfg.boot.initrd.bluetooth.devices;
      };
      failed = lib.filterAttrs (_: v: !v) props;
    in
    "${name}:${
      if failed == { } then
        "OK"
      else
        "FAIL " + (lib.concatStringsSep "," (builtins.attrNames failed))
    }"
  ) modules;

  probeValue = lib.concatStringsSep ";" probes;
in
(import nixpkgs { inherit system; }).runCommand "eval-nixos-modules"
  { probeValue = probeValue; }
  ''
    echo "$probeValue"
    if echo "$probeValue" | grep -q FAIL; then
      echo "nixosModule eval check FAILED" >&2
      exit 1
    fi
    touch $out
  ''
