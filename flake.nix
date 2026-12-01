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
      registry = import ./registry.nix;
      # Every name the overlay can expose, one list for all consumers.
      exposedNames = builtins.attrNames registry;
      lib = nixpkgs.lib;
    in
    {
      overlays.default = import ./overlays/default.nix { inherit inputs registry; };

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

      # Home-manager modules: owned ones (by-name packages with a module
      # file under modules/homeManager/) plus re-exports of bundled
      # flakes' HM modules, both driven by registry.nix.
      homeModules =
        let
          owned = lib.filterAttrs (
            name: def: def.by-name or false && builtins.pathExists (./modules/homeManager/${name}.nix)
          ) registry;
          reexported = lib.filterAttrs (name: def: def ? homeModule) registry;
        in
        (builtins.mapAttrs (name: _: import ./modules/homeManager/${name}.nix) owned)
        // (builtins.mapAttrs (name: def: inputs.${def.flake}.homeManagerModules.${def.homeModule}) reexported);

      packages = forAllSystems (
        system:
        let
          pkgs = self.legacyPackages.${system};
          present = lib.filter (n: pkgs ? ${n}) exposedNames;
          derivations = lib.filter (n: lib.isDerivation pkgs.${n}) present;
        in
        lib.genAttrs derivations (n: pkgs.${n})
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
              overlayProbeEnv = lib.concatStringsSep ","
                (map (n: pkgs.${n}.name) (lib.filter (n: pkgs ? ${n}) exposedNames));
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
