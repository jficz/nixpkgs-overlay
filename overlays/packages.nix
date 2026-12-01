# Packages maintained here, exposed via callPackage from pkgs/by-name/.
final: prev: {
  urh-ng = prev.callPackage ../pkgs/by-name/ur/urh-ng/package.nix { };
  puppet-editor-services = prev.callPackage ../pkgs/by-name/pe/puppet-editor-services/package.nix { };
  zen-browser = prev.callPackage ../pkgs/by-name/ze/zen-browser/package.nix { };
}
