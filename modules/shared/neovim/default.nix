# neovim: the terminal text editor, configured per person via init.lua.
# Shared with the team; changing this file changes it for everyone. Only
# packages that exist on both Linux and macOS go here.
{
  homeModules.base = { pkgs, ... }: {
    home.packages = [ pkgs.neovim ];
  };
}
