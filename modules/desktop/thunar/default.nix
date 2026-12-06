# Thunar: file manager. GTK, runs natively on Wayland, no desktop
# environment needed — fits this stack (niri + Noctalia) better than Nautilus,
# which drags in half of GNOME.
#
# gvfs makes the usual "places" work: trash, USB sticks, MTP phones,
# network shares (smb://, sftp://).
#
# inode/directory is pointed at Thunar so "open containing folder" and
# launcher folder entries land there.
{
  homeModules.desktop = { pkgs, lib, ... }: {
    home.packages = [ pkgs.xfce.thunar pkgs.gvfs ];

    xdg.mimeApps = {
      enable = true;
      defaultApplications."inode/directory" = [ "thunar.desktop" ];
    };
  };
}
