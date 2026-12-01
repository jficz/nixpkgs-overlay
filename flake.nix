{
  description = "jfi nixpkgs overlay — packages and overrides shaped for nixpkgs PRs";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    nixpkgs-stable.url = "github:NixOS/nixpkgs/nixos-26.05";

    rust-overlay.url = "github:oxalica/rust-overlay/d1e30fd696e1151603aa8adaa8f6b8c604fe3eb0";

    rio = {
      url = "github:raphamorim/rio/v0.5.32";
      # Built against our nixpkgs so the binary matches the system's
      # glibc/mesa (see consumer flake history for rationale).
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.rust-overlay.follows = "rust-overlay";
    };

    # Fixed commit to prevent unnecessary rebuilds.
    helix-editor = {
      url = "github:helix-editor/helix/a714a818a3a4f6dd5aad3b003a78692f90a1703f";
      # Helix pins a rust-overlay rev whose manifests lack the toolchain
      # (1.99.1) its rust-toolchain.toml requires.
      inputs.rust-overlay.follows = "rust-overlay";
    };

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
        }
      );
    };
}
