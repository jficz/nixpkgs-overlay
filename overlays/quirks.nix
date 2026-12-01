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
  # Rebuilt against our nixpkgs it needs oniguruma as a build input
  # (upstream pkgRio.nix forgot it); doCheck off due to upstream test bug.
  # Verified 2026-12-01: still needed (upstream rio unfixed).
  # Remove once rio's pkgRio.nix lists oniguruma.
  (optionalAttrs (prev ? rio) {
    rio = prev.rio.overrideAttrs (old: {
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
