{
  description = "jfi nixpkgs overlay — packages and overrides shaped for nixpkgs PRs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

    rio = {
      url = "github:raphamorim/rio/v0.5.32";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Testing unreleased raphamorim/rio PR #2101 (mouse selection →
    # PRIMARY on release, refs raphamorim/rio#1620). Used by the quirk in
    # overlays/quirks.nix to shadow `rio` wholesale — a src change means
    # different cargoDeps, so overrideAttrs on v0.5.32 won't do.
    # Remove this input when the PR merges and `rio` above moves past it.
    rio-pr2101 = {
      url = "github:jficz/rio/ee1a7f4f7f4652199e3efee76a16d4e1a36606b6";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Fixed commit to prevent unnecessary rebuilds
    helix-editor.url = "github:helix-editor/helix/ffcec2edeb996a0169ca50e5d3e707cf1a1fb4b4";

    jiratui.url = "github:whyisdifficult/jiratui/v1.21.0";

    openviking = {
      url = "github:Daaboulex/openviking-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ironbar = {
      url = "github:JakeStanger/ironbar/v0.19.1";
    };

    hex = {
      url = "github:anomalyco/hex";
    };
  };

  outputs =
    inputs@{ self, nixpkgs, nixpkgs-stable, ... }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);
    in
    {
      overlays.default = import ./overlays/default.nix { inherit inputs; };

      legacyPackages = forAllSystems (
        system:
        import nixpkgs {
          inherit system;
          overlays = [ self.overlays.default ];
          config.allowUnfree = true;
        }
      );

      nixosModules = {
        initrd-bluetooth = import ./nixos/modules/system/boot/systemd/initrd-bluetooth.nix;
      };

      # Home-manager modules owned here (zen-browser) plus thin re-exports
      # of bundled flakes' HM modules under stable names.
      homeModules = {
        zen-browser = import ./modules/homeManager/zen-browser.nix;
        ironbar = inputs.ironbar.homeManagerModules.default;
        hex = inputs.hex.homeManagerModules.hex;
      };

      packages = forAllSystems (
        system:
        let
          pkgs = self.legacyPackages.${system};

          candidates = [
            "jiratui"
            "urh-ng"
            "puppet-editor-services"
            "rio"
            "helix-editor"
            "ov-cli"
            "zen-browser"
            "ironbar"
            "hex"
          ];
          present = nixpkgs.lib.filter (n: pkgs ? ${n}) candidates;
          derivations = nixpkgs.lib.filter (n: nixpkgs.lib.isDerivation pkgs.${n}) present;
        in
        nixpkgs.lib.genAttrs derivations (n: pkgs.${n})
      );

      checks = forAllSystems (
        system:
        let
          pkgs = import nixpkgs-stable {
            inherit system;
            overlays = [ self.overlays.default ];
          };
        in
        {
          eval-stable = pkgs.runCommand "eval-stable"
            {
              overlayProbeEnv = nixpkgs.lib.concatStringsSep ","
                (map (n: pkgs.${n}.name) (nixpkgs.lib.filter (n: pkgs ? ${n}) [
                  "jiratui"
                  "urh-ng"
                  "puppet-editor-services"
                  "rio"
                  "helix-editor"
                  "ov-cli"
                ]));
            }
            "touch $out";

          eval-nixos-modules = import ./nixos/checks.nix {
            inherit (inputs) nixpkgs;
            inherit system;
            modules = self.nixosModules;
          };
        }
      );
    };
}
