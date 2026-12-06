# htop: process viewer with CPU and memory usage. Shared with the team;
# changing this file changes it for everyone. Only packages that exist on both
# Linux and macOS go here; some colleagues use Macs.
{
  homeModules.base = { pkgs, ... }: {
    home.packages = [ pkgs.htop ];
  };
}
