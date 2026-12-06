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
#
# Upstream ships the .desktop with OnlyShowIn=GNOME;, so launchers hide it on
# every non-GNOME desktop — including this one. The override below lands in
# ~/.local/share/applications (searched before XDG_DATA_DIRS) with that line
# removed, making "Settings" show up in the launcher again.
#
# The binary itself also refuses to start off-GNOME: it checks
# XDG_CURRENT_DESKTOP and exits with "only supported under GNOME and Unity"
# under niri. The override rewrites Exec to preset the variable for this one
# app — setting it session-wide would make everything believe it runs in
# GNOME, with portal and GTK side effects we don't want.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.gnome-control-center ];

    xdg.dataFile."applications/org.gnome.Settings.desktop".source =
      pkgs.runCommand "org.gnome.Settings.desktop" { } ''
        sed -e '/^OnlyShowIn=/d' \
            -e 's|^Exec=gnome-control-center$|Exec=env XDG_CURRENT_DESKTOP=GNOME gnome-control-center|' \
          ${pkgs.gnome-control-center}/share/applications/org.gnome.Settings.desktop \
          > $out
      '';
  };
}
