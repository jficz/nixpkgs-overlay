{
  description = "jfi nixpkgs overlay — packages and overrides shaped for nixpkgs PRs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

    rio = {
      url = "github:raphamorim/rio/v0.5.32";
      # Built against our nixpkgs so the binary matches the system's
      # glibc/mesa (see consumer flake history for rationale).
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

    # Fixed commit to prevent unnecessary rebuilds; toolchain comes from
    # helix's own rust-overlay pin.
    helix-editor.url = "github:helix-editor/helix/ffcec2edeb996a0169ca50e5d3e707cf1a1fb4b4";

    openviking = {
      url = "github:Daaboulex/openviking-nix";
      inputs.nixpkgs.follows = "nixpkgs";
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
        # File mirrors its upstream nixpkgs path
        # (nixos/modules/system/boot/systemd/initrd-bluetooth.nix);
        # a PR against nixpkgs is a copy + one module-list.nix line.
        initrd-bluetooth = import ./nixos/modules/system/boot/systemd/initrd-bluetooth.nix;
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
          # Forces every overlay attr through stable nixpkgs evaluation
          # without building anything (names only, no outPaths). Attrs
          # missing on a system (ov-cli on aarch64) are skipped.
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

          # Evals every nixosModule against unstable nixpkgs with a
          # minimal config exercising the module's config surface.
          # Names/values only — nothing gets built.
          eval-nixos-modules = import ./nixos/checks.nix {
            inherit (inputs) nixpkgs;
            inherit system;
            modules = self.nixosModules;
          };
        }
      );
    };
}
