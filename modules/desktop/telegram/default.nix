# Telegram Desktop, from unstable to track the current release. Free (GPL),
# needs no special config on niri — Wayland native, notifications go through
# the portal. (Renamed from tdesktop to telegram-desktop in nixpkgs.)
{ inputs, ... }:

{
  homeModules.desktop = { pkgs, ... }:
    let
      unstable = import inputs.nixpkgs-unstable {
        inherit (pkgs.stdenv.hostPlatform) system;
      };
    in
    {
      home.packages = [ unstable.telegram-desktop ];
    };
}
