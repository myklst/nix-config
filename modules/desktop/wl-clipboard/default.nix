# wl-clipboard: read and write the Wayland clipboard from the command line
# (wl-copy / wl-paste).
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.wl-clipboard ];
  };
}
