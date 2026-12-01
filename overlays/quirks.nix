# Drop-in workarounds for upstream bugs. Toggle by (un)commenting an
# entry; delete it once upstream catches up. Guards keep each entry inert
# where its target package does not exist (e.g. x86_64-only re-exports).
{ inputs }:
final: prev:
with inputs.nixpkgs.lib;
foldl' mergeAttrs { } [
  # ------------------------------------------------------------- ov-cli
  # zstd-sys fails: system libzstd not found - add it to buildInputs.
  # Verified 2026-12-01: still needed (upstream openviking-nix unfixed).
  # Remove once openviking-nix has buildInputs = [ zstd ].
  (optionalAttrs (prev ? ov-cli) {
    ov-cli = prev.ov-cli.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [ final.zstd ];
    });
  })

  # ----------------------------------------------------------------- rio
  # Shadows `rio` with unreleased PR #2101 (mouse selection → PRIMARY
  # on release, refs raphamorim/rio#1620) from the `rio-pr2101` input.
  # Swapped wholesale, not overrideAttrs: a src change means new
  # cargoDeps hashes only that branch's flake knows. Keeps the
  # oniguruma fix from the old v0.5.32 quirk (upstream pkgRio.nix
  # omission, unrelated to the PR).
  # Delete once PR #2101 merges and the main `rio` input moves past it.
  (optionalAttrs (prev ? rio) {
    rio = (inputs.rio-pr2101.packages.${prev.stdenv.hostPlatform.system}.rio).overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [ final.oniguruma ];
      nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ final.pkg-config ];
      doCheck = false;
    });
  })

  # ----------------------------------------------------------- teleport
  # strcase v0.0.5 panics under Go >= 1.27; pins teleport_18 to
  # buildGo126Module where needed (currently disabled).
  # Remove once teleport_18 drops the removed buildGo12xModule or adopts
  # strcase v0.0.6.
  # (optionalAttrs (prev ? teleport) {
  #   teleport = prev.teleport.override {
  #     teleport_18 = prev.teleport_18.override {
  #       buildGoModule = prev.buildGo126Module;
  #     };
  #   };
  # })
]
