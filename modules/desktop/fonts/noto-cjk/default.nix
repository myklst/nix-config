# FiraCode Nerd Font, and makes it the system default font.
#
# Anything that doesn't specify a font (GTK apps, web page bodies, all kinds
# of dialogs) picks according to fontconfig defaults. A Nerd Font carries
# the icon glyphs the status bar and prompts use, so the default it is for
# everything, not just monospace.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.nerd-fonts.fira-code ];

    # Makes home-manager-installed fonts visible to programs. Nothing else
    # under fonts/ remains; all config keys live here.
    fonts.fontconfig.enable = true;

    fonts.fontconfig.defaultFonts = {
      sansSerif = [ "FiraCode Nerd Font" ];
      serif     = [ "FiraCode Nerd Font" ];
      monospace = [ "FiraCode Nerd Font" ];
    };
  };
}
