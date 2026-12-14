{
  # Three purposes: one, the team's shared home-manager config (exports
  # homeModules.default, imported by colleagues in their own flakes, see
  # README.md); two, this repo's own VM config (homeConfigurations.kvm-ubuntu);
  # three, the complete system config for the real NixOS machine
  # (nixosConfigurations.thinkpad-t14s-gen7, pulled straight from GitHub, see README.md).
  description = "Shared home-manager config for the team, plus configs for one Ubuntu VM and one real NixOS machine";

  inputs = {
    # The single nixpkgs pin, 26.11: shared by the team's home-manager layer
    # (homeModules), the VM's home config and — via the nixpkgs-nixos alias
    # below — the real NixOS machine's system. Update this line at every
    # major release. Desktop software that moves fast (niri, ghostty, mise,
    # ...) still comes from nixpkgs-unstable, see those modules.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # The channel the real NixOS machine's system (modules/local/thinkpad-t14s-gen7/)
    # is built from. It used to carry its own pin (newer than the home
    # channel, so a fresh install wouldn't be downgraded); both are 26.11
    # now, so it is just an alias — one revision for system and home,
    # updated together.
    nixpkgs-nixos.follows = "nixpkgs";

    # The rolling channel, for desktop software that moves fast (niri and
    # friends) where we want the latest stable release.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # flake-parts: write the config as small composable modules.
    flake-parts.url = "github:hercules-ci/flake-parts";

    # import-tree: auto-loads every .nix file under modules/, so adding things
    # means dropping a file into that directory, no edits needed here.
    import-tree.url = "github:denful/import-tree";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Rex server (personal mode): https://pkgs.superlogical.com/rex/nix/stable.tar.gz
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; }
      (inputs.import-tree ./modules);
}
