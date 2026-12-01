{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.zen-browser;
in
{
  options.programs.zen-browser = {
    enable = lib.mkEnableOption "Zen Browser";

    package = lib.mkPackageOption pkgs "zen-browser" { };

    policies = lib.mkOption {
      type = lib.types.attrsOf lib.types.anything;
      default = { };
      description = "Firefox enterprise policies to bake into the wrapped browser";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      (cfg.package.override { inherit (cfg) policies; })
    ];
  };
}
