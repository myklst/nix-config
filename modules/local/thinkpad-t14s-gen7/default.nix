# The complete system config for the real NixOS machine.
# From this config on, the machine has no /etc/nixos of its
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
{ config, inputs, withSystem, ... }:

let
  # The hms alias on the machine pulls from here.
  githubRepo = "github:myklst/nix-config";

  # AliHBase (hbaseue-shell): Alibaba's prebuilt HBase distribution for the
  # internal HBase cluster, wrapped as the `hbase` command (`hbase shell`
  # opens the interactive shell). The tarball is fetched as-is — its
  # conf/hbase-site.xml (zookeeper quorum + credentials) is a read-only
  # default in the store; edits go in a per-user copy, seeded on first run
  # into ~/.config/alihbase/conf/ and picked up via HBASE_CONF_DIR (the
  # wrapper does this for you — see $out/bin/hbase). It depends on Java:
  # the bundled conf/hbase-env.sh still sets -XX:+UseConcMarkSweepGC, which
  # only exists on Java 8-13, so jdk11 from nixpkgs (verified to run), not
  # the default pkgs.jdk.
  alihbase = withSystem "x86_64-linux" ({ pkgs, ... }:
    pkgs.stdenv.mkDerivation rec {
      pname = "hbaseue-shell";
      version = "2.0.22";
      src = pkgs.fetchurl {
        url = "https://hbaseuepublic.oss-cn-beijing.aliyuncs.com/hbaseue-shell.tar.gz?spm=5176.connect.0.0.3769424dVfue42&file=hbaseue-shell.tar.gz";
        hash = "sha256-Lv/tPewIGc91MGyNr2Zix333blzISYjxGAVyjm6v5V4=";
      };
      dontBuild = true;
      unpackPhase = "tar xzf $src && cd alihbase-${version}";
      installPhase = ''
        mkdir -p $out/share $out/bin $out/lib
        cp -r . $out/share/alihbase
        # jnr-posix (inside the bundled jruby) dlopens "libcrypt.so.1" to get
        # its libc handle — a historical quirk. NixOS glibc ships no libcrypt
        # at all and nixpkgs' libxcrypt only provides libcrypt.so.2, so without
        # this compat symlink the whole native POSIX backend fails to load,
        # jruby falls back to pure-Java POSIX, and `hbase shell` dies on the
        # first fstat ("NotImplementedError: fstat unimplemented"). The symlink
        # target pulls in glibc (via libxcrypt's dependency), and dlsym through
        # the handle resolves fstat/stat/etc. from there — verified working.
        ln -s ${pkgs.libxcrypt}/lib/libcrypt.so.2 $out/lib/libcrypt.so.1
        chmod -R u=rwX,go=rX $out/share/alihbase
        chmod +x $out/share/alihbase/bin/hbase
        cat > $out/bin/hbase <<'ALIHBASE_WRAPPER_EOF'
#!/bin/sh
# Wrapper around AliHBase's bin/hbase. Points JAVA_HOME at the Nix-provided
# JDK and HBASE_LOG_DIR/HBASE_CONF_DIR at writable directories (the store
# itself is read-only). HBASE_CONF_DIR defaults to ~/.config/alihbase/conf:
# on first run the distribution's own conf is seeded into it, so hbase-site.xml
# (the internal cluster config) can be edited there without touching the flake.
export JAVA_HOME="${pkgs.jdk11}"
# Resolve symlinks in $0: home-manager installs bin/hbase as a profile
# symlink, so $0 may be a symlink into the store's actual package file.
_source="$0"
while [ -h "$_source" ]; do
  _dir=$(cd -- "$(dirname -- "$_source")" && pwd)
  _source=$(readlink -- "$_source")
  case "$_source" in
    /*) ;;
    *) _source="$_dir/$_source" ;;
  esac
done
export ALIHBASE_HOME="$(cd -- "$(dirname -- "$_source")/../share/alihbase" && pwd)"
# Make the libcrypt.so.1 compat symlink (see installPhase) findable by the
# JVM's dlopen — this is what keeps jnr-posix on its native backend.
_pkgdir="$(cd -- "$(dirname -- "$_source")/.." && pwd)"
if [ -n "$LD_LIBRARY_PATH" ]; then
  export LD_LIBRARY_PATH="$_pkgdir/lib:$LD_LIBRARY_PATH"
else
  export LD_LIBRARY_PATH="$_pkgdir/lib"
fi
if [ -z "$HBASE_LOG_DIR" ]; then
  HBASE_LOG_DIR="$HOME/.local/state/alihbase/logs"
fi
export HBASE_LOG_DIR
mkdir -p "$HBASE_LOG_DIR"
if [ -z "$HBASE_CONF_DIR" ]; then
  HBASE_CONF_DIR="$HOME/.config/alihbase/conf"
fi
export HBASE_CONF_DIR
if [ ! -f "$HBASE_CONF_DIR/hbase-site.xml" ]; then
  mkdir -p "$HBASE_CONF_DIR"
  # --no-preserve=mode: store files are mode 444 (nix forces read-only on
  # everything in the store); plain cp -r would seed them read-only too and
  # hbase-site.xml could then not be edited without a manual chmod.
  cp -r --no-preserve=mode "$ALIHBASE_HOME/conf/." "$HBASE_CONF_DIR/"
  chmod -R u+rwX "$HBASE_CONF_DIR"
fi
exec "$ALIHBASE_HOME/bin/hbase" "$@"
ALIHBASE_WRAPPER_EOF
        chmod +x $out/bin/hbase
      '';
      meta = {
        description = "AliHBase (hbaseue-shell) CLI for the internal HBase cluster";
        license = "asl20";
        platforms = [ "x86_64-linux" ];
      };
    });
in
{
  flake.nixosConfigurations.thinkpad-t14s-gen7 =
    inputs.nixpkgs-nixos.lib.nixosSystem {
      modules = [
        # ↓↓↓ Hardware: UEFI boot + filesystem mounts ↓↓↓
        # Inlined here rather than a separate file: this whole file is one
        # flake-parts module, and a standalone plain-NixOS-module file under
        # modules/ would be picked up by import-tree, which chokes on that
        # shape. Regenerated output (nixos-generate-config) may also belong
        # here if the machine ever grows a non-standard piece; the
        # label-based fileSystems below are the load-bearing part and stay
        # hand-written.
        ({ pkgs, ... }: {
          nixpkgs.hostPlatform = "x86_64-linux";

          boot.loader.systemd-boot.enable = true;
          boot.loader.efi.canTouchEfiVariables = true;

          # Cap the boot menu at the newest 10 generations. Entries live on the
          # 1GB ESP, and while generations sharing a kernel share its copy too,
          # the menu itself gets unwieldy fast without a limit (24 entries after
          # a few months of switching). Older entries are pruned on every switch;
          # the generations themselves are nix.gc's job (see the System layer
          # below).
          boot.loader.systemd-boot.configurationLimit = 10;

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
          #              kernels live here too;
          #   p2  45GB   swap — hibernation target (1.5x the 30GB RAM,
          #              headroom for the image even with swap partly in
          #              use); also the general memory backstop;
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

          # Without this, the next nixos-rebuild --flake stops working.
          nix.settings.experimental-features = [ "nix-command" "flakes" ];

          # Old generations never go away on their own: every switch adds one,
          # and each keeps its full closure (multi-GB). Keep the last two
          # weeks, garbage-collect the rest weekly. This covers the system
          # profile and the home-manager user profile mounted under it
          # (useUserPackages puts it in /nix/var/nix/profiles/per-user/).
          # Rollbacks older than that are gone; current and running ones stay.
          nix.gc = {
            automatic = true;
            dates = "weekly";
            options = "--delete-older-than 14d";
          };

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
            # The iOS Rex app speaks only hmac-sha2-256 (not the etm variants),
            # so offer that alongside the ETM MACs it disagrees with.
            settings.Macs = [
              "hmac-sha2-256"
              "hmac-sha2-512-etm@openssh.com"
              "hmac-sha2-256-etm@openssh.com"
              "umac-128-etm@openssh.com"
            ];
          };

          # git is the one tool in the system layer: everything else lives in
          # the user layer, and git is kept here for conveniently cloning and
          # patching things directly on the machine. The C compiler is here
          # too: mise compiles tools from source (e.g. node and python) on
          # machines without the Xcode CLT, and the user layer has no system
          # compiler either — without one, `mise install` dies with
          #   configure: error: no acceptable C compiler found in $PATH
          environment.systemPackages = [ pkgs.git pkgs.usbutils pkgs.gcc ];

          # nix-ld: mise installs prebuilt binaries (node, python, ...) that
          # expect a generic-Linux dynamic linker at /lib64/ld-linux-*.so.2,
          # which NixOS doesn't have. nix-ld provides one, with a default
          # library set (libstdc++, zlib, openssl, ...) that covers those
          # binaries. Without it, mise falls back to compiling every tool
          # from source, which needs dev headers pyenv can't find on NixOS
          # (python's make install dies in ensurepip) and node's configure
          # dies for lack of a python binary. The mise side (all_compile =
          # false, see ../../shared/mise/) opts into the prebuilt path.
          programs.nix-ld.enable = true;

          # Registers the niri session (greetd can start it; polkit, portals
          # and other system-side wiring). The user's niri config
          # (~/.config/niri/config.kdl) is written by home-manager below.
          programs.niri.enable = true;

          # Xwayland: the official DingTalk .deb ships only the Qt xcb
          # platform plugin, not the Wayland one. Nixpkgs' xwayland
          # package plus this flag gives the session an X display that
          # Qt xcb apps can find via $DISPLAY.
          programs.xwayland.enable = true;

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

          # GVfs: the userspace filesystem behind Nautilus's Trash (trash://)
          # and its "places" (network shares, MTP phones). Installing the gvfs
          # package — the home layer does, ../../desktop/nautilus/ — is not
          # enough: its GIO modules only load when GIO_EXTRA_MODULES points at
          # them, and gio refuses to touch trash:// without them, so Nautilus
          # reports "trash locations are not supported". This module sets the
          # variable (composing with the dconf/glib-networking entries the
          # session already has) and registers the daemons with D-Bus/systemd.
          services.gvfs.enable = true;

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
          # home-manager manages ~/.ssh/config now (ssh settings), which
          # conflicts with the hand-written file. Let home-manager back it
          # up automatically instead of refusing to link it.
          home-manager.backupFileExtension = "bak";

          home-manager.users.nixos = { ... }: {
            imports = [
              config.homeModules.base       # the team's shared part
              config.homeModules.desktop    # the niri desktop set
              inputs.rex.homeManagerModules.default  # Rex personal server
            ];

            home.username = "nixos";
            home.homeDirectory = "/home/nixos";

            # Config format version. Set to the home-manager version at
            # first install, never changed afterwards - the channel has
            # since moved on to 26.11, stateVersion stays where it was.
            home.stateVersion = "25.05";

            # AliHBase (hbaseue-shell), the internal HBase shell tool: see
            # the derivation in the file's top-level `let`.
            home.packages = [ alihbase ];

            # Machine-specific niri settings, include'd at the end of the
            # shared config.kdl (see modules/desktop/niri/niri.kdl). Network
            # is managed through Settings, nmtui and nmcli here — the
            # networkmanagerapplet module is deliberately not used on this
            # machine.

            xdg.configFile."niri/local.kdl".text = "";

            # Git identity. A per-person thing, never in the shared layer;
            # placeholders for now — remember to replace with your own.
            programs.git.settings.user.name = "nixos";
            programs.git.settings.user.email = "nixos@example.com";

            # Rex personal server: machine-local, one account. Built with
            # Nix's own package (no system service), so programs.ssh must
            # be on for the ssh fallback to be written to ~/.ssh/config.
            programs.rex.enable = true;
            services.rex.enable = true;
            programs.ssh.enable = true;
            # home-manager 26.11 renamed matchBlocks to settings (with real
            # ssh_config directive names, not the module's old lowercase
            # aliases), and its built-in default block is being removed.
            # The defaults it writes are all stock OpenSSH defaults
            # (ForwardAgent no, Compression no, ...), so turning the block
            # off changes nothing.
            programs.ssh.enableDefaultConfig = false;
            # Preserve the hand-written host entry in the home-manager-owned
            # ~/.ssh/config file.
            programs.ssh.settings."lek-ws.sige.la" = {
              HostName = "lek-ws.sige.la";
              User = "ubuntu";
            };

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
