# jfi nixpkgs overlay

Personal packages and overrides for nixpkgs, structured to mirror upstream
(`pkgs/by-name/<xx>/<name>/package.nix`, RFC 140) so package expressions
can be lifted into nixpkgs PRs with minimal edits.

## Layout

- `pkgs/by-name/<xx>/<name>/` — packages, plain `callPackage` functions
  taking only nixpkgs-provided arguments (PR-ready).
- `overlays/packages.nix` — exposes by-name packages on the overlaid pkgs.
- `overlays/upstream-reexports.nix` — third-party flake packages
  re-exported under neutral attr names.
- `overlays/quirks.nix` — workarounds for upstream bugs; delete entries
  once upstream catches up.
- `nixos/modules/...` — NixOS modules at their upstream nixpkgs paths
  (PR-ready: a lift is `cp` + the corresponding `nixos/modules/
  module-list.nix` line). Exposed as `nixosModules.<name>`.

## Usage

Add as a flake input and apply `overlays.default`:

```nix
inputs.jfi-overlay.url = "github:jfi/nixpkgs-overlay";
# ...
pkgs = import nixpkgs { overlays = [ inputs.jfi-overlay.overlays.default ]; };
```

Works against stable and unstable nixpkgs, x86_64-linux and aarch64-linux
(x86_64-only re-exports are skipped rather than error on aarch64).

`nix flake check` evaluates every overlay attr against stable nixpkgs for
every supported system; `nix build .#<attr>` builds any exposed package.

## Extending

`registry.nix` is the single source of truth: one entry per exposed
name (by-name dir or flake re-export, optional HM module). Adding an
input to `flake.nix` plus a registry line is all it takes - packages,
`packages` output, stable-eval probe and `homeModules` all follow.

Full auto-discovery (derive everything from the flake inputs, no
registry) exists as an experiment on the `autodiscovery` branch.
