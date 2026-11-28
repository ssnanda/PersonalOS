#!/usr/bin/env bash
# Statically verify that the kernel and initramfs satisfy the live boot contract.
set -euo pipefail
: "${KERNEL_IMAGE:?Path to built x86_64 bzImage}"
: "${KERNEL_CONFIG:?Path to final kernel .config}"
: "${INITRD_IMAGE:?Path to live initramfs}"

for file in "$KERNEL_IMAGE" "$KERNEL_CONFIG" "$INITRD_IMAGE"; do
  [[ -s "$file" ]] || { echo "Missing boot input: $file" >&2; exit 1; }
done
for command in gzip cpio grep; do
  command -v "$command" >/dev/null || { echo "Missing verification tool: $command" >&2; exit 1; }
done

required_kernel_options=(
  CONFIG_EFI CONFIG_EFI_STUB CONFIG_BLK_DEV_INITRD CONFIG_RD_GZIP
  CONFIG_DEVTMPFS CONFIG_DEVTMPFS_MOUNT CONFIG_ISO9660_FS CONFIG_SQUASHFS
  CONFIG_OVERLAY_FS CONFIG_BLK_DEV_LOOP CONFIG_SCSI CONFIG_BLK_DEV_SR
  CONFIG_ATA CONFIG_SATA_AHCI CONFIG_SERIAL_8250 CONFIG_SERIAL_8250_CONSOLE
  CONFIG_SERIAL_EARLYCON CONFIG_PRINTK CONFIG_VT CONFIG_VT_CONSOLE
  CONFIG_FRAMEBUFFER_CONSOLE CONFIG_DRM_SIMPLEDRM CONFIG_DRM_FBDEV_EMULATION
  CONFIG_SYSFB_SIMPLEFB
)
for option in "${required_kernel_options[@]}"; do
  grep -Fxq "$option=y" "$KERNEL_CONFIG" || {
    echo "Kernel boot requirement not built in: $option=y" >&2
    exit 1
  }
done

archive_listing="$(gzip -dc "$INITRD_IMAGE" | cpio -it 2>/dev/null | sed 's#^\./##')"
for entry in init bin/busybox bin/sh bin/mount bin/switch_root; do
  grep -Fxq "$entry" <<<"$archive_listing" || {
    echo "Initramfs boot requirement missing: $entry" >&2
    exit 1
  }
done

echo "Kernel configuration and initramfs structure passed static validation."
