{
  # Three purposes: one, the team's shared home-manager config (exports
  # homeModules.default, imported by colleagues in their own flakes, see
  # README.md); two, this repo's own VM config (homeConfigurations.kvm-ubuntu);
  # three, the complete system config for the real NixOS machine
  # (nixosConfigurations.thinkpad-t14s-gen7, pulled straight from GitHub, see README.md).
  description = "Shared home-manager config for the team, plus configs for one Ubuntu VM and one real NixOS machine";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.05";

    # The channel the real NixOS machine's system (modules/local/thinkpad-t14s-gen7/) is
    # built from. Don't reuse the nixos-25.05 pin above: that one pairs with
    # home-manager, and building the system from it would downgrade a fresh
    # install. Update this line at every major release.
    nixpkgs-nixos.url = "github:NixOS/nixpkgs/nixos-26.11";

    # The rolling channel, for desktop software that moves fast (niri and
    # friends) where we want the latest stable release.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # flake-parts: write the config as small composable modules.
    flake-parts.url = "github:hercules-ci/flake-parts";

    # import-tree: auto-loads every .nix file under modules/, so adding things
    # means dropping a file into that directory, no edits needed here.
    import-tree.url = "github:denful/import-tree";

    # Noctalia Shell: the official repo, pinned to the latest stable tag
    # v5.0.1.
    noctalia = {
      url = "github:noctalia-dev/noctalia-shell/v5.0.1";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    home-manager = {
      url = "github:nix-community/home-manager/release-25.05";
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
