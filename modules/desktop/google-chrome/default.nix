# Google Chrome: browser. Chromium before it, now the real thing — same
# engine, plus the proprietary parts (sync, codecs like AAC/H.264 out of the
# box). From nixpkgs-unstable, whose google-chrome package fetches Google's
# current stable .deb, so rebuilds pick up new versions.
#
# Non-free, hence the custom import with allowUnfree — the plain
# legacyPackages set would refuse it.
#
# Its sandbox needs user namespaces to start, and Ubuntu 24.04 denies them for
# regular users by default, so a system-level switch has to be flipped too;
# that part lives in ../../../../vagrant-provision/desktop.sh.
#
# Profile note: Chrome keeps its data in ~/.config/google-chrome (Chromium's
# old profile in ~/.config/chromium is not picked up) — sign into the Google
# account once and sync restores bookmarks/passwords.
{ inputs, ... }:

{
  homeModules.desktop = { pkgs, ... }:
    let
      unstable = import inputs.nixpkgs-unstable {
        inherit (pkgs.stdenv.hostPlatform) system;
        config.allowUnfree = true;
      };
    in
    {
      home.packages = [ unstable.google-chrome ];
    };
}
