with (import <nixpkgs> {});
let
  env = bundlerEnv {
    name = "puppet-editor-services-bundler-env";
    inherit ruby;
    gemfile  = ./Gemfile;
    lockfile = ./Gemfile.lock;
    gemset   = ./gemset.nix;
  };
in stdenv.mkDerivation {
  name = "puppet-editor-services";
  buildInputs = [ env ];
}
