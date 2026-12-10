#!/usr/bin/env bash
# Installer for a brand-new NixOS machine; run it in the Minimal ISO's root
# shell.
#
# Partition layout (wipes the whole disk, irreversible):
#   p1  1GB     ESP (FAT32) -> /boot   label: ESP
#   p2  45GB    swap        -> swap    label: swap
#   p3  350GB   XFS         -> /home   label: home
#   p4  rest    XFS         -> /      label: root
# Partitions are located by label, matching the fileSystems in
# modules/local/thinkpad-t14s-gen7/ one to one — if you change a label here, change it
# there too, or the first boot lands in an emergency shell.
#
# Usage (in the ISO environment, network up):
#   curl -LO https://raw.githubusercontent.com/myklst/nix-config/feature/first-implementation/scripts/install-fresh.sh
#   DISK=/dev/nvme0n1 bash install-fresh.sh
#
# Tunables (environment variables):
#   DISK          Required. Target disk, e.g. /dev/nvme0n1 or /dev/sda
#   FLAKE         Defaults to github:myklst/nix-config#thinkpad-t14s-gen7; override to
#                 install from another fork or branch
#   HOME_SIZE_MIB Defaults to 358400 (350GiB). For a decimal 350GB use 333950
#   SWAP_SIZE_MIB Defaults to 46080 (45GiB): 1.5x the 30GB RAM — room
#                 for the hibernation image even with swap partly in use
#   YES=1         Skip the confirmation (for scripted installs)
set -euo pipefail

: "${DISK:?Set the target disk first, e.g.: DISK=/dev/nvme0n1 bash install-fresh.sh}"
FLAKE="${FLAKE:-github:myklst/nix-config#thinkpad-t14s-gen7}"
HOME_SIZE_MIB="${HOME_SIZE_MIB:-358400}"
SWAP_SIZE_MIB="${SWAP_SIZE_MIB:-46080}"
BOOT_SIZE_MIB=1024

# ── Pre-flight checks ─────────────────────────────────────────
[ "$(id -u)" = 0 ] || { echo "Run as root in the ISO (sudo works too)"; exit 1; }
[ -d /sys/firmware/efi/efivars ] || {
  echo "Not booted in UEFI mode (no /sys/firmware/efi)."
  echo "This config uses systemd-boot, UEFI only; switch the BIOS to UEFI and boot the ISO again."
  exit 1
}
[ -b "$DISK" ] || { echo "$DISK is not a block device"; exit 1; }
lsblk -no TYPE "$DISK" | grep -q disk || { echo "$DISK is not a whole disk (don't point it at a partition)"; exit 1; }
ping -c1 -W3 cache.nixos.org >/dev/null 2>&1 || {
  echo "Can't reach cache.nixos.org; set up networking first with nmtui"
  echo "  nmtui   # Activate a connection"
  exit 1
}

# ── Confirmation (type YES by hand)─────────────────────────────
if [ "${YES:-0}" != 1 ]; then
  echo "About to wipe the whole disk $DISK and repartition:"
  echo "  p1 ${BOOT_SIZE_MIB}MiB ESP(/boot)  p2 ${HOME_SIZE_MIB}MiB XFS(/home)  p3 ${SWAP_SIZE_MIB}MiB swap  p4 rest XFS(/)"
  echo -n "Type YES to continue: "
  read -r ans
  [ "$ans" = "YES" ] || { echo "Cancelled"; exit 1; }
fi

# ── Partitioning ───────────────────────────────────────────────
# NVMe partitions are named nvme0n1p1, SATA ones sda1; pick the suffix by
# whether the disk name ends in a digit.
case "$DISK" in
  *[0-9]) PART="${DISK}p" ;;
  *)      PART="${DISK}"  ;;
esac

BOOT_END=$((1 + BOOT_SIZE_MIB))
SWAP_END=$((BOOT_END + SWAP_SIZE_MIB))
HOME_END=$((SWAP_END + HOME_SIZE_MIB))

parted -s "$DISK" -- mklabel gpt
parted -s "$DISK" -- mkpart ESP fat32 1MiB "${BOOT_END}MiB"
parted -s "$DISK" -- set 1 esp on
parted -s "$DISK" -- mkpart primary linux-swap "${BOOT_END}MiB" "${SWAP_END}MiB"
parted -s "$DISK" -- mkpart primary xfs "${SWAP_END}MiB" "${HOME_END}MiB"
parted -s "$DISK" -- mkpart primary xfs "${HOME_END}MiB" 100%

# Wipe stale filesystem signatures off the partitions, or mounts may pick up
# the wrong thing
wipefs -a "${PART}1" "${PART}2" "${PART}3" "${PART}4"

# ── Format + label (labels must match modules/local/thinkpad-t14s-gen7/) ────
mkfs.fat  -F 32 -n ESP         "${PART}1"
mkswap         -L swap  "${PART}2"
mkfs.xfs  -f    -L home  "${PART}3"
mkfs.xfs  -f    -L root  "${PART}4"

# ── Mount + install ────────────────────────────────────────────
# Give udev a moment to create the /dev/disk/by-label symlinks; right after
# mkfs they can lag behind, and the mounts below would fail with
# "special device ... does not exist".
udevadm settle

mount /dev/disk/by-label/root /mnt
mkdir -p /mnt/boot /mnt/home
mount /dev/disk/by-label/ESP        /mnt/boot
mount /dev/disk/by-label/home /mnt/home

# Flakes are usually enabled in the ISO environment; this covers the case
# they're not (after install, the system config enables them itself).
export NIX_CONFIG="experimental-features = nix-command flakes"

# Noctalia isn't on the official cache and compiles from source; this step
# can take a dozen minutes. It's not stuck.
nixos-install --flake "$FLAKE"

echo
echo "Done. Reboot, remove the USB stick, then on first boot:"
echo "  1. Log in as root on the console once and run: passwd nixos"
echo "     (the greeter and sudo need a password; SSH doesn't — the key is seeded in the config)"
echo "  2. Future config changes: ssh in and run hms (= nixos-rebuild switch --flake, pulls from GitHub)"
echo "  3. If something looks wrong: journalctl -u greetd -b (login screen),"
echo "     systemctl --user status (inside the session)"
