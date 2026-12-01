{
  bundlerApp,
  bundlerUpdateScript,
  lib,
}:

bundlerApp {
  pname = "puppet-editor-services";
  gemdir = ./.;
  exes = [
    "puppet-languageserver"
    "puppet-languageserve-sidecar"
    "puppet-debugserver"
    "puppet-lint"
  ];

  passthru = {
    updateScript = bundlerUpdateScript "puppet-editor-services";
  };

  meta = {
    description = "Provides LSP, debugserver and lint for the Puppet language";
    homepage = "https://github.com/puppetlabs/puppet-editor-services";
    changelog = "https://github.com/puppetlabs/puppet-editor-services/blob/main/CHANGELOG.md";
    license = lib.licenses.mit;
    mainProgram = "puppet-languageserver";
    maintainers = with lib.maintainers; [ jficz ];
  };
}
