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
#
# NOTE niri 26.04: broken there. The portal chain ends in niri's
# org.gnome.Shell.Screenshot D-Bus API, which takes the screenshot, saves
# it, and never sends the reply — Flameshot hangs forever. On niri machines
# use niri's own screenshot UI (Print key) or grim + slurp
# (../../desktop/screenshots/). Still fine on GNOME/KDE and macOS.
{ inputs, ... }:

{
  homeModules.base = { pkgs, ... }: {
    home.packages = [ inputs.nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.flameshot ];
  };
}
