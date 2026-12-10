# The complete system config for the real NixOS machine (formerly at
# 192.168.145.3). From this config on, the machine has no /etc/nixos of its
# own: the system is built from this repository on GitHub, and a fresh
# install or reinstall is one command (see the "Bootstrap" section in the
# repo README):
#
#   nixos-install  --flake 'github:myklst/nix-config#thinkpad-t14s-gen7'   # fresh install (partition labels first, see below)
#   nixos-rebuild switch --flake 'github:myklst/nix-config#thinkpad-t14s-gen7'   # config changes on an installed machine
#
# The repo address lives in githubRepo below (and in the README); if the
# repository ever moves, change both.
#
# Layout, three blocks from the top down:
#   Hardware  UEFI + systemd-boot. Filesystems are located by partition label
#             (not UUID: one reinstall regenerates UUIDs, while labels, if
#             set during install per the README commands, always match).
#   System    A minimal usable system: networking, sshd, the niri session
#             registration, greetd login, pipewire sound. Deliberately lean —
#             tools live in the user layer (home-manager), not the system.
#   User      home-manager mounted as a NixOS module (no longer standalone),
#             picking up the team's shared base layer and the niri desktop
#             layer — the same set as the VM's (../kvm-ubuntu/).
{ config, inputs, ... }:

let
  # The hms alias on the machine pulls from here.
  githubRepo = "github:myklst/nix-config";
in
{
  flake.nixosConfigurations.thinkpad-t14s-gen7 =
    inputs.nixpkgs-nixos.lib.nixosSystem {
      modules = [
        # ↓↓↓ Hardware: UEFI boot + filesystem mounts ↓↓↓
        ({ pkgs, ... }: {
          nixpkgs.hostPlatform = "x86_64-linux";

          boot.loader.systemd-boot.enable = true;
          boot.loader.efi.canTouchEfiVariables = true;

          # Latest kernel, not the channel's LTS (6.18): this is a ThinkPad
          # T14s Gen 7 (Krackan Point) — its onboard audio is an ACP 7.x DSP
          # with SoundWire codecs, and 6.18's snd_pci_ps scans for the
          # SoundWire managers at the wrong ACPI address, finds nothing and
          # silently creates no card (only the Radeon HDMI audio shows up,
          # sinks list a lone Dummy Output). 7.x kernels know this platform.
          boot.kernelPackages = pkgs.linuxPackages_latest;

          # Partition layout (four partitions; labels are applied during
          # install by scripts/install-fresh.sh or the commands in the
          # README):
          #   p1  1GB    ESP (FAT32), mounted at /boot; systemd-boot's
          #               kernels live here too;
          #   p2  45GB   swap — hibernation target (1.5x the 30GB RAM,
          #               headroom for the image even with swap partly in
          #               use); also the general memory backstop;
          #   p3  350GB  XFS, mounted at /home;
          #   p4  rest   XFS, mounted at /.
          # Located by label (not UUID: one reinstall regenerates UUIDs;
          # re-applying a label once keeps them matching forever). The ESP
          # label is at most 11 characters (a FAT limitation), hence "ESP".
          fileSystems."/" = {
            device = "/dev/disk/by-label/root";
            fsType = "xfs";
            neededForBoot = true;
          };
          fileSystems."/home" = {
            device = "/dev/disk/by-label/home";
            fsType = "xfs";
          };
          fileSystems."/boot" = {
            device = "/dev/disk/by-label/ESP";
            fsType = "vfat";
            neededForBoot = true;
          };

          # Swap, and the hibernation target: resumeDevice makes the kernel
          # write the memory image here on `systemctl hibernate` and restore
          # it at boot. Plain suspend-to-RAM is broken on this platform
          # (s2idle wake failures) — use hibernate instead.
          swapDevices = [ { device = "/dev/disk/by-label/swap"; } ];
          boot.resumeDevice = "/dev/disk/by-label/swap";

          # Firmware for GPUs, wireless cards and the like. mesa comes in
          # through hardware.graphics below.
          hardware.enableRedistributableFirmware = true;
          hardware.graphics.enable = true;
        })

        # ↓↓↓ System layer: minimal usable ↓↓↓
        ({ pkgs, ... }: {
          networking.hostName = "thinkpad-t14s-gen7";
          time.timeZone = "Asia/Shanghai";
          i18n.defaultLocale = "en_US.UTF-8";

          # Network management through NetworkManager; this also provides
          # nmtui, the text UI to configure connections from a console
          # (useful exactly when the network is broken and there is no
          # desktop yet). DHCP is left to NetworkManager.
          networking.networkmanager.enable = true;
          networking.useDHCP = false;

          # OpenVPN support for NetworkManager. After this, VPN profiles can
          # be imported with:
          #   nmcli connection import type openvpn file some.ovpn
          # and then brought up with `nmcli connection up <name>` (nmtui
          # doesn't do VPNs). Credentials, if the .ovpn expects them, go in
          #   nmcli connection modify <name> +vpn.data password=...
          networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];

          # Set on first install, never change after.
          system.stateVersion = "26.11";

          # nixpkgs 26.11 marks gtk2 as broken (it gets removed in 27.05),
          # while home-manager 25.05's input method module (fcitx5)
          # unconditionally generates gtk2's immodule cache. This is the
          # official escape hatch; allow it for now, and upgrade home-manager
          # before moving to a version where gtk2 no longer exists.
          nixpkgs.config.problems.handlers = {
            "gtk+".broken = "ignore";
          };

          # Without this, the next nixos-rebuild --flake stops working.
          nix.settings.experimental-features = [ "nix-command" "flakes" ];

          users.users.nixos = {
            isNormalUser = true;
            # networkmanager: manage NetworkManager connections (import VPN
            # profiles, edit system connections) without polkit password
            # prompts. wheel alone would still ask.
            extraGroups = [ "wheel" "networkmanager" ];
            shell = pkgs.zsh;
            # The password is not in the config: it was set once during
            # install/nixos-install, and switch never touches it. This seeds
            # the workstation's (Lek-PC's) public key so the first SSH login
            # after install works.
            openssh.authorizedKeys.keys = [
              "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQC/R6AQ2HAuOX64kqDWf8OUdANbQSJNRzH2Po/f1XMR7cbvoheKvYr+rwhpZYu7FIuikbIvM5YJRR6JJDcActJ72RL3+xVK1CKiYxKOKRDx5eMKKpOCclhDSIfsNPj06RZFXq3LoypOshB+EvrkdmjIl+TYwHWAxZPhC4eyWxgmklZx4tAvqamaXRrjFPeJPLqw5r4aCv4WfHaq8nTITNDoavzPiSUApN0UdQ91BLxEtznAXC+UnuYTkmnYfge3UndSAK/KNiIfmC6U3lmCz2XLTGtKoaQstruj9nZ4Fh87T/Q9YEI0u1RoAR/lvwGus8/5BWoDX0msrRyIzISitDHB hello@HELLO-WORLD"
            ];
          };
          programs.zsh.enable = true;

          services.openssh = {
            enable = true;
            openFirewall = true;
            # The public key is seeded, so password login stays off (the
            # console still accepts one).
            settings.PasswordAuthentication = false;
          };

          # git is the one tool in the system layer: everything else lives in
          # the user layer, and git is kept here for conveniently cloning and
          # patching things directly on the machine.
          environment.systemPackages = [ pkgs.git ];

          # Registers the niri session (greetd can start it; polkit, portals
          # and other system-side wiring). The user's niri config
          # (~/.config/niri/config.kdl) is written by home-manager below.
          programs.niri.enable = true;

          # Sound: pipewire, pulse-compatible.
          security.rtkit.enable = true;
          services.pipewire = {
            enable = true;
            alsa.enable = true;
            alsa.support32Bit = true;
            pulse.enable = true;
          };

          # Removable storage: udisks2 mounts USB sticks, SD cards and the
          # like on demand when clicked in Nautilus (niri manages windows and
          # input only — USB device handling is this system service's job).
          # usbutils adds lsusb for troubleshooting.
          services.udisks2.enable = true;
          environment.systemPackages = [ pkgs.usbutils ];

          # UPower: battery data over D-Bus. Noctalia's battery widget reads
          # it and hides itself entirely when the service is missing — on a
          # fresh install the bar showed no battery at all until this.
          # Policy is percentage-based with hibernate as the last-resort
          # action: UPower's default critical action is HybridSleep, which
          # suspends — broken on this platform (s2idle wake failures).
          services.upower = {
            enable = true;
            usePercentageForPolicy = true;
            percentageLow = 20;
            percentageCritical = 10;
            percentageAction = 5;
            criticalPowerAction = "Hibernate";
          };

          # Power profiles (power-saver / balanced / performance, amd-pstate
          # EPP underneath): what Noctalia's power-profile widget and the
          # control center toggle talk to.
          services.power-profiles-daemon.enable = true;

          # Lid switch: hibernate when on battery (carrying the machine —
          # suspend-to-RAM is off the table, see above). When plugged in or
          # docked to an external monitor, closing the lid just turns the
          # built-in panel off and keeps the session running.
          services.logind.settings.Login = {
            HandleLidSwitch = "hibernate";
            HandleLidSwitchExternalPower = "ignore";
            HandleLidSwitchDocked = "ignore";
          };

          # Bluetooth: bluez, exposing the D-Bus API that the Settings
          # Bluetooth panel talks to. Without this the toggle in Settings
          # does nothing at all (bluetooth.service doesn't even exist).
          # Headset audio (A2DP/HFP) rides on pipewire's bluez5 support,
          # which is enabled by default when bluez is present.
          hardware.bluetooth = {
            enable = true;
            powerOnBoot = true;
          };

          # Blueman: the "Bluetooth Manager" GUI — pairing dialogs for new
          # devices, acting as the agent bluez asks for confirmations. niri
          # ships no agent of its own (that's a shell's job, and this desktop
          # has none for bluetooth), so without this, pairing anything new
          # requires bluetoothctl in a terminal. No resident daemon:
          # blueman-manager only runs while its window is open. Pairings made
          # once reconnect automatically and never need it again.
          services.blueman.enable = true;

          # Login screen: Noctalia Greeter, matching the desktop's look.
          # Ships with nixpkgs 26.11; the module wires greetd (it runs on top
          # of it), polkit and accounts-daemon itself, and lists sessions
          # through the standard NixOS session mechanism — the niri session
          # below shows up automatically. For booting straight into the
          # desktop without a password, set services.greetd.settings
          # .initial_session (command "niri-session", user "nixos").
          services.displayManager.noctalia-greeter = {
            enable = true;
            settings.session.default = "niri";
          };
        })

        # ↓↓↓ User layer: home-manager mounted as a NixOS module ↓↓↓
        # Unlike the VM (standalone there), one switch manages the system and
        # the home directory together. useGlobalPkgs is on: the home layer
        # uses the system's nixpkgs (26.11) directly — mounted as a NixOS
        # module it can only see the system's package set anyway, and sharing
        # one nixpkgs config beats keeping two (the system layer's
        # nixpkgs.config above applies to the home layer too). useUserPackages
        # is on: home packages install into /etc/profiles/per-user/nixos, and
        # NixOS puts that on PATH (and into XDG_DATA_DIRS) through PAM and the
        # systemd user manager — which is what makes everything findable in
        # sessions started by the greeter, where no shell profile ever runs.
        # (The VM instead uses ~/.nix-profile plus a PATH tweak in .zprofile,
        # which only works because its niri is launched from a login shell.)
        inputs.home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.nixos = { ... }: {
            imports = [
              config.homeModules.base       # the team's shared part
              config.homeModules.desktop    # the niri desktop set
            ];

            home.username = "nixos";
            home.homeDirectory = "/home/nixos";

            # Aligned with the home-manager channel in the flake
            # (release-25.05).
            home.stateVersion = "25.05";

            # home-manager 25.05 by default checks that its nixpkgs is also
            # 25.05; here system and home both deliberately use 26.11, so
            # turn the check off.
            home.enableNixpkgsReleaseCheck = false;

            # Machine-specific niri settings, include'd at the end of the
            # shared config.kdl (see modules/desktop/niri/niri.kdl). Network
            # is managed through Settings, nmtui and nmcli here — the
            # networkmanagerapplet module is deliberately not used on this
            # machine.

            xdg.configFile."niri/local.kdl".text = "";

            # Git identity. A per-person thing, never in the shared layer;
            # placeholders for now — remember to replace with your own.
            programs.git.userName = "nixos";
            programs.git.userEmail = "nixos@example.com";

            # The entry point for future config changes: after pushing to
            # GitHub, one command on the machine applies them. --refresh
            # bypasses nix's tarball cache (default TTL one hour) — without
            # it, a switch right after a push can silently apply the previous
            # commit. With no local copy on the machine, it always pulls the
            # latest from GitHub.
            programs.zsh.shellAliases.hms =
              "sudo nixos-rebuild switch --refresh --flake '${githubRepo}#thinkpad-t14s-gen7'";
          };
        }
      ];
    };
}
