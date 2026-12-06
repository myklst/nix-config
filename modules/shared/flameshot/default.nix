# Flameshot: screenshots with built-in annotation (boxes, arrows, pixelate).
# Shared with the team; changing this file changes it for everyone.
# Available on both Linux and macOS.
#
# Taken from nixos-unstable: it's a Qt program and loads mesa, so it has to
# come from the same channel as mesa (see ../../desktop/ghostty/).
#
# On Wayland desktops it can only take screenshots through xdg-desktop-portal
# (the grim path was removed in 14.0). GNOME and KDE ship their own portal;
# the portal for this niri setup lives in ../../desktop/xdg-portal/.
{ inputs, ... }:

{
  homeModules.base = { pkgs, ... }: {
    home.packages = [ inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.flameshot ];
  };
}
