# nm-applet: network (and VPN) control from the system tray — Noctalia's bar
# has a tray. Talks to NetworkManager over D-Bus, so it only does something on
# machines where NetworkManager runs at the system level (the NixOS machine
# enables it; the Ubuntu VM uses systemd-networkd and just shows nothing).
# It is spawned at login on machines that want it — see the spawn-at-startup
# in each machine's niri local.kdl, not in the shared niri.kdl.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.networkmanagerapplet ];
  };
}
