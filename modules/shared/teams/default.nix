# Microsoft Teams. Shared with the team; changing this file changes it for
# everyone.
#
# Microsoft ships no Linux version, so the two platforms use different
# packages:
#   - Mac: the official teams, Apple silicon only. Intel Macs can't get it and
#     skip it; install from microsoft.com yourself.
#   - Linux: the community teams-for-linux, open source — it wraps the Teams
#     web app, so feature-wise it equals the web version.
#
# The official one isn't open source, so this imports its own copy of unstable
# and allows only the teams package, meaning colleagues' flakes don't need
# allowUnfree (same as ../vscode/). From unstable: teams-for-linux is an
# Electron app and loads mesa, so it has to come from the same channel as mesa
# (see ../../desktop/ghostty/).
#
# Outlook is not here: nixpkgs doesn't have it. Install the official one on
# Mac, use the web at outlook.office.com on Linux.
{ inputs, ... }:

{
  homeModules.base = { pkgs, lib, ... }:
    let
      platform = pkgs.stdenv.hostPlatform;
      unstable = import inputs.nixpkgs-unstable {
        system = platform.system;
        config.allowUnfreePredicate = p: lib.getName p == "teams";
      };
      teams = if platform.isDarwin then unstable.teams else unstable.teams-for-linux;
    in
    {
      home.packages = lib.optional (lib.meta.availableOn platform teams) teams;
    };
}
