# Hack Nerd Font: the font for the VS Code terminal (see
# terminal.integrated.fontFamily in ../../vscode/). Shared with the team;
# changing this file changes it for everyone. The setting is in the shared
# layer, so the font has to be too, otherwise colleagues fall back to some
# other font. The Nerd Font build carries icon glyphs, so prompt icons don't
# turn into boxes.
{
  homeModules.base = { pkgs, ... }: {
    home.packages = [ pkgs.nerd-fonts.hack ];

    # On Linux, makes the fonts home-manager installs visible to programs. On
    # Mac home-manager puts fonts into ~/Library/Fonts itself and doesn't need
    # this.
    fonts.fontconfig.enable = true;
  };
}
