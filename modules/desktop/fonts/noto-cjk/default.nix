# Noto Sans/Serif CJK (Source Han), and makes them the system default fonts.
#
# Anything that doesn't specify a font (GTK apps, web page bodies, all kinds
# of dialogs) picks according to fontconfig defaults. Ubuntu's default DejaVu
# has no Chinese glyphs, so Chinese falls back to whatever has them — the
# monospaced Noto Sans Mono CJK, which reads badly in body text. Noto carries
# Latin itself, so one font serves both Chinese and English, no ordering
# needed.
#
# Monospace default is Noto Sans Mono CJK SC (not Source Han SC, which is
# proportional), which ships in the same package as the body fonts. That
# keeps terminals and editors consistent with the rest of the system.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.noto-fonts-cjk-sans pkgs.noto-fonts-cjk-serif ];

    # Makes home-manager-installed fonts visible to programs. Without this,
    # programs can't find Noto by name. All config keys live in this module
    # now; nothing else under fonts/ remains.
    fonts.fontconfig.enable = true;

    fonts.fontconfig.defaultFonts = {
      sansSerif = [ "Noto Sans CJK SC" ];
      serif     = [ "Noto Serif CJK SC" ];
      monospace = [ "Noto Sans Mono CJK SC" ];
    };
  };
}
