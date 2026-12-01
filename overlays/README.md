# Packages: additions and overrides for nixpkgs.

Each file is one overlay layer taking `final: prev:`. By-name packages
under pkgs/by-name/ use nixpkgs' callPackage conventions so they can be
lifted into nixpkgs PRs verbatim.
