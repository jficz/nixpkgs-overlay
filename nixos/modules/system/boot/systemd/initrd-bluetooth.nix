# Bluetooth support in the initrd, allowing paired bluetooth input
# devices (e.g. keyboards) to be used for unlocking encrypted
# filesystems and in the emergency shell.
#
# This mirrors dracut's 62bluetooth module: bluetoothd is started in
# stage 1 and the host's pairing state (/var/lib/bluetooth) is included
# as an initrd secret, so already-paired devices can reconnect.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.boot.initrd.bluetooth;

  kernelModules = [
    "bluetooth"
    "btusb"
    "btintel"
    "btrtl"
    "btbcm"
    "btmtk"
    "hidp"
    "uhid"
    "hid_generic"
  ];

  mainConf = pkgs.writeText "bluetoothd-main.conf" ''
    [General]
    Privacy = off
  '';

  # Pruned copy of the host's bluez state, refreshed on every switch.
  # The initrd secret points here instead of /var/lib/bluetooth so that
  # only selected devices' link keys land in the initrd.
  filteredStateDir = "/var/lib/initrd-bluetooth";

  pruneScript = pkgs.writeShellScript "initrd-bluetooth-prune" ''
    set -euo pipefail
    rm -rf ${filteredStateDir}
    mkdir -p ${filteredStateDir}

    if [ -z "${lib.concatStringsSep "," (map lib.toLower cfg.devices)}" ]; then
      # no selection: keep full state
      if [ -d /var/lib/bluetooth ]; then
        cp -a /var/lib/bluetooth/. ${filteredStateDir}/
      fi
      exit 0
    fi

    # lowercase, comma-separated list of selected devices
    selected="$(printf '%s\n' ${lib.escapeShellArgs (map lib.toLower cfg.devices)} | paste -sd, -)"
    declare -A wanted
    IFS=, read -ra addrs <<< "$selected"
    for a in "''${addrs[@]}"; do
      wanted[$a]=1
    done

    for adapter in /var/lib/bluetooth/*/; do
      [ -f "$adapter/settings" ] || continue
      amac=$(basename "$adapter" | tr '[:upper:]' '[:lower:]')
      mkdir -p "${filteredStateDir}/$(basename "$adapter")"
      cp "$adapter/settings" "${filteredStateDir}/$(basename "$adapter")/"
      for device in "$adapter"*/; do
        [ -d "$device" ] || continue
        dmac=$(basename "$device" | tr '[:upper:]' '[:lower:]')
        if [ "''${wanted[$dmac]+x}" = x ]; then
          cp -a "$device" "${filteredStateDir}/$(basename "$adapter")/"
        fi
      done
    done
  '';
in
{
  options.boot.initrd.bluetooth = {
    enable = lib.mkEnableOption "bluetooth support in the initrd, allowing paired bluetooth devices (such as keyboards) to be used for unlocking credentials required during stage 1 and in the emergency shell";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.bluez;
      defaultText = lib.literalExpression "pkgs.bluez";
      description = ''
        The bluez package providing {command}`bluetoothd` to run in the initrd.
      '';
    };

    devices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "E7:2C:CB:F0:B5:DB" ];
      description = ''
        Bluetooth device addresses whose pairing data (link keys,
        HID record) to include in the initrd. Addresses are matched
        case-insensitively. Leave empty to include the pairing data of
        all devices known to the host.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    boot.initrd.kernelModules = kernelModules;

    system.activationScripts.initrdBluetooth = {
      deps = [ "users" ];
      text = ''
        ${pruneScript}
      '';
    };

    # Pairing state (link keys, device info) so paired devices can
    # reconnect in stage 1. Refreshed into the initrd at every
    # bootloader update; re-pairing a device therefore requires running
    # `nixos-rebuild switch` (which updates the initrd secrets) for the
    # change to reach the initrd.
    boot.initrd.secrets."/var/lib/bluetooth" = filteredStateDir;

    boot.initrd.systemd.services.bluetoothd = {
      description = "Bluetooth service (stage 1)";

      wantedBy = [ "sysinit.target" ];
      # Credentials unlocking (zfs imports, cryptsetup) asks for
      # passwords after sysinit.target wants this service, so the
      # keyboard is connected by the time the prompt appears.
      after = [ "systemd-modules-load.service" ];
      before = [
        "zfs-import.target"
        "cryptsetup.target"
      ];

      unitConfig = {
        ConditionPathExists = [ "-" "/var/lib/bluetooth" ];
      };

      serviceConfig = {
        Type = "simple";
        ExecStart = [
          ""
          "${cfg.package}/libexec/bluetooth/bluetoothd"
          "--nodaemon"
          "--configfile=${mainConf}"
        ];
        # Unprotected in stage 1; encryption credentials are prompted
        # before the root filesystem is mounted anyway.
        Restart = "on-failure";
      };
    };
  };
}
