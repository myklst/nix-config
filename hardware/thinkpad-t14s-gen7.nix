# Hardware for the ThinkPad T14s Gen 7 — the one place that knows this
# machine's boxes. Loaded explicitly via the `modules =` list in
# modules/local/thinkpad-t14s-gen7/default.nix (NOT by import-tree, which
# would put it through flake-parts and choke on its NixOS-module shape).
#
# Regenerated output (nixos-generate-config) may also live here if the
# machine ever grows a non-standard piece; the label-based fileSystems
# below are the load-bearing part and stay hand-written.
{ pkgs, ... }:

{
  nixpkgs.hostPlatform = "x86_64-linux";

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Cap the boot menu at the newest 10 generations. Entries live on the
  # 1GB ESP, and while generations sharing a kernel share its copy too,
  # the menu itself gets unwieldy fast without a limit (24 entries after
  # a few months of switching). Older entries are pruned on every switch;
  # the generations themselves are nix.gc's job (see
  # ../modules/local/thinkpad-t14s-gen7/).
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
}
