# Chromium: browser. The open source edition of Chrome, same engine, without
# Google's proprietary parts.
#
# From nixpkgs-unstable, which tracks it most closely, so this is the current
# stable release.
#
# Its sandbox needs user namespaces to start, and Ubuntu 24.04 denies them for
# regular users by default, so a system-level switch has to be flipped too;
# that part lives in ../../../../vagrant-provision/desktop.sh.
{ inputs, ... }:

{
  homeModules.desktop = { pkgs, ... }:
    let
      unstable = inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      home.packages = [ unstable.chromium ];
    };
}
