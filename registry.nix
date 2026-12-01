# Single source of truth for every package name this flake exposes via
# its overlay. Consumers (overlays/*, flake.nix outputs) derive from this;
# add an entry here and it flows everywhere.
#
# Entry shapes:
#   by-name:  attr lives in pkgs/by-name/<xx>/<attr>/package.nix
#   { flake, attr }: re-export of inputs.<flake>.packages.<system>.<attr>
#   { flake, attr, homeModule }: as above, plus the input's HM module is
#                                re-exported via homeModules.<attr>
{
  jiratui = {
    flake = "jiratui";
    attr = "default";
  };
  rio = {
    flake = "rio";
    attr = "rio";
  };
  helix-editor = {
    flake = "helix-editor";
    attr = "default";
  };
  ov-cli = {
    flake = "openviking";
    attr = "ov-cli";
  };
  ironbar = {
    flake = "ironbar";
    attr = "ironbar";
    homeModule = "default";
  };
  hex = {
    flake = "hex";
    attr = "hex";
    homeModule = "hex";
  };
  urh-ng.by-name = true;
  puppet-editor-services.by-name = true;
  zen-browser.by-name = true;
}
