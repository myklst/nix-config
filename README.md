# Shared team development environment config

This is a [home-manager](https://github.com/nix-community/home-manager) config.
It manages **things in your own home directory**: shell, command-line tools,
editor and terminal settings. Installing it doesn't touch the system itself and
doesn't need root.

Works on both Linux and macOS. **You don't need Vagrant, and it has nothing to
do with the machines in `modules/local/`**: those are the repo author's own
machines (an Ubuntu VM and a real NixOS box). As a team member you only use
the `modules/shared/` layer.

## What you get

Everything under `modules/shared/`, one directory per tool. The comment at the
top of each `default.nix` says what it is and any platform caveats. Tools
installed through mise, with their versions, are in the table in
`modules/shared/mise/default.nix`.

The desktop (the niri and Noctalia stack) lives in `modules/desktop/`. It's a
separate layer that only works on Linux. If you want it, add
`homeModules.desktop` to your own config; if not, ignore it.

**Not included**: your username, home directory, git name and email, and the
part that boots that VM into the desktop. You write these yourself (the example
below shows how); the shared config doesn't touch them.

> A heads-up: `pull.rebase = true` changes how your `git pull` behaves (it no
> longer creates merge commits). If you don't want that, override it in your own
> config: `programs.git.extraConfig.pull.rebase = false;`

> VS Code settings work the same way: the team's part is in `modules/shared/vscode/`,
> yours goes in `programs.vscode.profiles.default.userSettings` in your own config.
> The two are merged into one `settings.json`, and for the same setting yours wins.
> The generated file is read-only, so you can't change it from the VS Code settings UI.

## Bootstrap a brand-new NixOS machine

`modules/local/thinkpad-t14s-gen7/` is a complete NixOS system config, meant to be applied
straight from GitHub.

**1. Partition with the labels the flake expects** (labels, not UUIDs:
reinstalling regenerates UUIDs, labels survive). The layout is:

| # | size | fs | mountpoint | label |
|---|------|----|------------|-------|
| 1 | 1GB | FAT32 (ESP) | /boot | `ESP` |
| 2 | 45GB | swap | swap | `swap` |
| 3 | 350GB | XFS | /home | `home` |
| 4 | rest | XFS | / | `root` |

The whole thing is scripted — `scripts/install-fresh.sh` partitions, formats,
mounts and installs in one go:

```bash
curl -LO https://raw.githubusercontent.com/myklst/nix-config/feature/first-implementation/scripts/install-fresh.sh
DISK=/dev/nvme0n1 bash install-fresh.sh   # asks for YES to confirm the wipe
```

Or manually:

```bash
parted /dev/nvme0n1 -- mklabel gpt
parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 1025MiB
parted /dev/nvme0n1 -- set 1 esp on
parted /dev/nvme0n1 -- mkpart primary linux-swap 1025MiB 47105MiB   # 45GiB
parted /dev/nvme0n1 -- mkpart primary xfs 47105MiB 405505MiB   # 350GiB
parted /dev/nvme0n1 -- mkpart primary xfs 405505MiB 100%
mkfs.fat -F 32 -n ESP        /dev/nvme0n1p1
mkswap       -L swap    /dev/nvme0n1p2
mkfs.xfs -f -L home    /dev/nvme0n1p3
mkfs.xfs -f -L root    /dev/nvme0n1p4
mount /dev/disk/by-label/root /mnt
mkdir -p /mnt/boot /mnt/home
mount /dev/disk/by-label/ESP        /mnt/boot
mount /dev/disk/by-label/home /mnt/home
```

**2. Install from the flake**:

```bash
nixos-install --flake 'github:myklst/nix-config#thinkpad-t14s-gen7'
```

### Renaming the labels on an already-installed machine

XFS cannot relabel a mounted filesystem, so the rename has to happen from a
live USB, sequenced so no boot lands between the two states:

```bash
hms                                    # 1. new fstab (labels root/home) is now default
sudo reboot                            # 2. boot the install USB instead (F12)
# in the live environment:
xfs_admin -L home /dev/nvme0n1p2      # 3. relabel while unmounted
xfs_admin -L root  /dev/nvme0n1p3
reboot                                # 4. boots the new generation, mounts by new labels
```

Between steps 1 and 4 a disk boot would drop to an emergency shell (fstab
expects the new labels, partitions still carry the old ones) — do the whole
sequence in one sitting. If xfs_admin is missing in the live ISO:
`nix shell nixpkgs#xfsprogs`.

Already installed with a different layout? Easiest is to re-run the script
above (it wipes the disk); relabeling a different partition scheme to match
(`xfs_admin -L`, `fatlabel`) is possible but fiddly. Then:

```bash
sudo nixos-rebuild switch --flake 'github:myklst/nix-config#thinkpad-t14s-gen7'
```

After that, updating the machine is `hms` (an alias defined in the config),
which is the same `nixos-rebuild switch` from GitHub. Home directory stuff
(home-manager) is applied by the same command — it rides along as a NixOS
module.

**Two gotchas on the very first apply:**

- A fresh minimal install has flakes **disabled** in `/etc/nix/nix.conf`, so
  the first `nixos-rebuild --flake` fails with "experimental Nix feature
  'flakes' is disabled". The config enables them system-wide, but that only
  helps after the first successful apply. For that one time:

  ```bash
  NIX_CONFIG='experimental-features = nix-command flakes' sudo -E nixos-rebuild switch --flake 'github:myklst/nix-config#thinkpad-t14s-gen7'
  ```

- `nixos-install` only prompts for a **root** password; the `nixos` user gets
  none, and both greetd login and sudo need one. On first boot, log in as root
  on the console and run `passwd nixos`. (SSH already works before that — the
  key is seeded and password login is disabled by design.)

Also expect the first apply to **compile Noctalia from source** (it's not on
cache.nixos.org) — several minutes of building is normal, it's not stuck.

## First-time setup

**1. Install Nix** (skip if already installed)

```bash
curl -fsSL https://nixos.org/nix/install | sh -s -- --daemon --yes
```

Open a new terminal after installing, then enable flakes:

```bash
mkdir -p ~/.config/nix
echo 'experimental-features = nix-command flakes' >> ~/.config/nix/nix.conf
```

**2. Create your own config directory**, e.g. `~/.config/home-manager/`, and put a `flake.nix` in it:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    teamcfg.url = "github:myklst/nix-config";
  };

  outputs = { nixpkgs, home-manager, teamcfg, ... }:
    {
      homeConfigurations.alice = home-manager.lib.homeManagerConfiguration {
        # Apple silicon Macs use aarch64-darwin, Intel Macs use x86_64-darwin,
        # Linux uses x86_64-linux.
        pkgs = nixpkgs.legacyPackages.aarch64-darwin;

        modules = [
          teamcfg.homeModules.default      # ← the shared team part

          {
            # Everything below is yours; the shared config doesn't have it
            home.username = "alice";
            home.homeDirectory = "/Users/alice";   # on Linux it's /home/alice
            home.stateVersion = "26.11";           # set this on first install, never change it afterwards
            programs.home-manager.enable = true;   # keeps the home-manager command available

            programs.git.settings.user.name = "Alice";
            programs.git.settings.user.email = "alice@example.com";

            # Want to add something of your own? Write it right here, e.g.:
            # home.packages = [ nixpkgs.legacyPackages.aarch64-darwin.wget ];
          }
        ];
      };
    };
}
```

**3. Apply**

```bash
cd ~/.config/home-manager
nix run home-manager/release-26.11 -- switch -b backup --flake .#alice
```

`-b backup` means: if you already have files like `.zshrc`, they get renamed
to `.zshrc.backup` and kept, not lost.

After installing, make zsh your login shell (macOS already defaults to zsh,
but the system one):

```bash
echo ~/.nix-profile/bin/zsh | sudo tee -a /etc/shells
chsh -s ~/.nix-profile/bin/zsh
```

From then on, after editing your own `flake.nix`, just run the `switch` command above again.

## When the shared team part changes

It doesn't update automatically. Whenever you want to update, run this in your own directory:

```bash
nix flake update teamcfg
nix run home-manager/release-26.11 -- switch -b backup --flake .#alice
```

Versions are recorded in your own `flake.lock`, so your environment won't
change on its own until you update it yourself.

## Adding a tool for the whole team

Create a directory named after the tool under `modules/shared/`, write a
`default.nix` in it (copy `ripgrep/default.nix`), and open a PR. Two rules:

1. **Only add packages that exist on both Linux and macOS.** Anything available
   on only one of them goes in your own config, not the shared layer.
2. **Don't put per-person things in the shared layer**: username, home
   directory, git name and email, aliases tied to one machine. Name and email
   especially: putting them here silently overwrites every colleague's git
   identity, and they often only notice after committing.

Remember to commit `flake.lock` along with your change (if `nix flake update` touched it).

## Troubleshooting

- **`error: attribute 'xxx' missing`**: usually a misspelled package name, or
  the package doesn't exist on your platform. Search for it:
  <https://search.nixos.org/packages>
- **Changed the config but it didn't take effect**: open a new terminal after
  `switch`; zsh only reads its settings once at login.
- **Want to undo everything**: `home-manager generations` lists the history;
  run the `activate` of the one you want to roll back to. To remove it
  completely, `nix run home-manager -- uninstall`; the `.zshrc.backup` saved
  earlier is still there.
