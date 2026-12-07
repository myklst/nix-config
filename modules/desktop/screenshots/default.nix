# Screenshots on the command line: grim (capture) + slurp (pick a region).
# These use the wlroots screencopy protocol, which niri implements directly —
# no xdg-desktop-portal involved, works over SSH and in scripts:
#
#   grim                        # whole screen, to file
#   grim -g "$(slurp)" out.png  # pick a region interactively
#   grim - | wl-copy            # whole screen to clipboard
#
# Why not Flameshot (../../shared/flameshot/): on Wayland it depends on the
# portal, and the portal depends on niri's org.gnome.Shell.Screenshot D-Bus
# API — which niri 26.04 never replies to (it takes the screenshot, saves it,
# and leaves the caller hanging forever). grim's path has no such dependency.
# Interactive screenshots are niri's own UI, on the Print key
# (../niri/niri.kdl).
#
# niri's UI saves into ~/Pictures/Screenshots (screenshot-path in niri.kdl)
# but does not create the directory — on a fresh install every screenshot
# silently fails. The .keep below makes home-manager create it.
{ pkgs, ... }:

{
  homeModules.desktop = {
    home.packages = [ pkgs.grim pkgs.slurp ];
    home.file."Pictures/Screenshots/.keep".text = "";
  };
}
