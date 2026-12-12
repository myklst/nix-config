# FiraCode Nerd Font, and makes it the system default font.
#
# Anything that doesn't specify a font (GTK apps, web page bodies, all kinds
# of dialogs) picks according to fontconfig defaults. A Nerd Font carries
# the icon glyphs the status bar and prompts use, so sansSerif and
# monospace default to it. Serif keeps the Source Han Serif build, which
# is the serif-native CJK option and works for body text.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.nerd-fonts.fira-code pkgs.noto-fonts-cjk-serif ];

    # Makes home-manager-installed fonts visible to programs. Nothing else
    # under fonts/ remains; all config keys live here.
    fonts.fontconfig.enable = true;

    fonts.fontconfig.defaultFonts = {
      sansSerif = [ "FiraCode Nerd Font" ];
      serif     = [ "Noto Serif CJK SC" ];
      monospace = [ "FiraCode Nerd Font" ];
    };
  };
}
