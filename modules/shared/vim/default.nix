# vim: the classic terminal editor. Shared with the team; changing this
# file changes it for everyone. Only packages that exist on both Linux
# and macOS go here.
{
  homeModules.base = { pkgs, ... }: {
    home.packages = [ pkgs.vim ];
  };
}
