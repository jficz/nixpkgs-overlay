{
  lib,
  wrapFirefox,
  zen-browser-unwrapped,
  policies ? { },
  ...
}:
let
  # wrapFirefox selects the FFmpeg ABI from browser.version. Zen's package
  # version is independent from the underlying Firefox version, so present the
  # Firefox base version to the wrapper while retaining Zen's version on the
  # resulting package.
  unwrapped' =
    (zen-browser-unwrapped.override { inherit policies; }).overrideAttrs
      (old: {
        meta =
          (old.meta or { })
          // {
            mainProgram = "zen";
            description = "Privacy-focused browser based on Firefox";
            homepage = "https://zen-browser.app";
            license = lib.licenses.mpl20;
            platforms = lib.platforms.linux;
          };
      });
  browserForWrapper = unwrapped' // {
    version = unwrapped'.firefoxVersion;
  };
in
wrapFirefox browserForWrapper {
  pname = "zen-browser";
  version = unwrapped'.version;
}
