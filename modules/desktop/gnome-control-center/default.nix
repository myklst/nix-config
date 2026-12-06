# gnome-control-center: GNOME's settings app, installed standalone — without
# GNOME. About half the panels work under niri, the rest are dead weight that
# only makes sense when gnome-shell is running:
#
#   works:  Network, Users, Date & Time, Region, About, Sound, Bluetooth
#           (once bluez is enabled at the system level)
#   dead:   Displays (needs mutter's DisplayConfig D-Bus interface, which
#           niri doesn't implement — configure outputs in niri's config.kdl
#           instead), Appearance/Background and Mouse/Keyboard/Shortcuts
#           (write gsettings nothing under niri reads — Noctalia's settings
#           and niri's config are the equivalents), Online Accounts, Search,
#           Notifications (need gnome-shell).
#
# Kept anyway: the working panels (network, users, datetime) are genuinely
# useful, and it costs one package. Talk to pipewire/NetworkManager through
# D-Bus, so it works on any machine with the matching system services.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.gnome-control-center ];
  };
}
