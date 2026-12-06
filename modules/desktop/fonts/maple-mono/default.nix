# Maple Mono: font for the status bar and terminals.
# Upstream: https://github.com/subframe7536/maple-font
#
# This installs the NF-CN build, one font file that covers three jobs:
#   - NF = Nerd Font, carries a pile of icon glyphs. Noctalia's status bar and
#     icons depend on it; without an icon font the bar is all boxes.
#   - CN = includes Chinese glyphs, so Chinese doesn't fall back to some ugly
#     substitute.
#   - It's monospaced, so terminals and editors can use it directly.
#
# Terminals and the status bar use it by name (see ../../ghostty/). System
# default fonts are set in ../noto-cjk/: body text uses Noto, this is only the
# default monospace font — reading body text set in monospace is tiring.
#
# To add another font, create another directory under ../ with just the
# package.
{
  homeModules.desktop = { pkgs, ... }: {
    home.packages = [ pkgs.maple-mono.NF-CN ];

    # Makes fonts installed by home-manager visible to programs. Without this,
    # programs can't find Maple Mono by name and the status bar is boxes
    # again.
    fonts.fontconfig.enable = true;
  };
}
