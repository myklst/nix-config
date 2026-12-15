# Screenshots: grim (capture) + slurp (pick a region) + satty (annotate).
# These use the wlroots screencopy protocol, which niri implements directly —
# no xdg-desktop-portal involved, works over SSH and in scripts:
#
#   grim                          # whole screen, to file
#   grim -g "$(slurp)" out.png    # pick a region interactively
#   grim - | wl-copy              # whole screen to clipboard
#
# The annotated flow is on a keybind (Mod+Print, see ../niri/niri.kdl):
#
#   grim -g "$(slurp)" | satty -f -
#
# satty: boxes, arrows, text, pixelate/blur for redaction; save or copy on
# exit. The copy button uses wl-copy (../wl-clipboard/).
#
# Why not Flameshot (it was in the shared layer once, removed): on Wayland
# it depends on the portal, and the portal depends on niri's
# org.gnome.Shell.Screenshot D-Bus API — which niri 26.04 never replies to
# (it takes the screenshot, saves it, and leaves the caller hanging forever).
# grim's path has no such dependency.
# Interactive screenshots are niri's own UI, on the Print key
# (../niri/niri.kdl).
#
# niri's UI saves into ~/Pictures/Screenshots (screenshot-path in niri.kdl)
# but does not create the directory — on a fresh install every screenshot
# silently fails. The .keep below makes home-manager create it.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.grim pkgs.slurp pkgs.satty ];
    home.file."Pictures/Screenshots/.keep".text = "";

    # satty: Enter copies the annotated image to the clipboard and exits
    # immediately — no save dialog, no extra confirmation; the annotated
    # region goes straight to the clipboard. No desktop notification on
    # copy/save — the editor window closing (early-exit) is feedback
    # enough, and the toast over the notification center is just noise on
    # every annotated screenshot.
    # copy-command: GTK's clipboard selection dies with the app on
    # Wayland, so the copy has to go through wl-copy, which forks into the
    # background and keeps serving the selection after satty exits.
    # Everything else stays at satty's defaults.
    xdg.configFile."satty/config.toml".text = ''
      [general]
      disable-notifications = true
      copy-command = "wl-copy"
      actions-on-enter = ["save-to-clipboard", "exit"]
    '';
  };
}
