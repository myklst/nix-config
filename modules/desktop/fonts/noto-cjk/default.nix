# Noto Sans/Serif CJK (Source Han), and makes them the system default fonts.
#
# Anything that doesn't specify a font (GTK apps, web page bodies, all kinds
# of dialogs) picks according to fontconfig defaults. Ubuntu's default DejaVu
# has no Chinese glyphs, so Chinese used to fall back to whatever had them —
# the monospaced Maple Mono, which read badly in body text. Noto carries
# Latin itself, so one font serves both Chinese and English, no ordering
# needed.
#
# Monospace default is Maple Mono (../maple-mono/), which has Chinese too, so
# anything needing monospace outside terminals stays consistent.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.noto-fonts-cjk-sans pkgs.noto-fonts-cjk-serif ];

    fonts.fontconfig.defaultFonts = {
      sansSerif = [ "Noto Sans CJK SC" ];
      serif     = [ "Noto Serif CJK SC" ];
      monospace = [ "Maple Mono NF CN" ];
    };
  };
}
