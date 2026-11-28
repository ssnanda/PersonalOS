#!/usr/bin/env bash
# Assemble a UEFI-only live ISO from independently built, verified inputs.
set -euo pipefail
: "${KERNEL_IMAGE:?Path to built EFI-stub Linux kernel}"
: "${INITRD_IMAGE:?Path to live initramfs}"
: "${ROOTFS_IMAGE:?Path to PersonalOS squashfs root filesystem}"
: "${SYSTEMD_BOOT_EFI:?Path to built systemd-boot x64 EFI binary}"
: "${SOURCE_DATE_EPOCH:?Pinned build epoch}"
for f in "$KERNEL_IMAGE" "$INITRD_IMAGE" "$ROOTFS_IMAGE" "$SYSTEMD_BOOT_EFI"; do
  [[ -s "$f" ]] || { echo "Missing input: $f" >&2; exit 1; }
done
for cmd in xorriso mkfs.vfat mmd mcopy sha256sum; do command -v "$cmd" >/dev/null; done
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/iso" "$root/build/output"
cp "$ROOTFS_IMAGE" "$work/iso/rootfs.squashfs"
esp="$work/iso/efiboot.img"
# Leave room for the kernel, initrd, EFI binary and FAT metadata.
bytes=$(( $(wc -c < "$KERNEL_IMAGE") + $(wc -c < "$INITRD_IMAGE") + $(wc -c < "$SYSTEMD_BOOT_EFI") ))
mib=$(( (bytes + 1048575) / 1048576 + 32 ))
truncate -s "${mib}M" "$esp"
mkfs.vfat -n PERSONALOS -i 504f5331 "$esp"
mmd -i "$esp" ::/EFI ::/EFI/BOOT ::/loader ::/loader/entries
mcopy -i "$esp" "$SYSTEMD_BOOT_EFI" ::/EFI/BOOT/BOOTX64.EFI
mcopy -i "$esp" "$KERNEL_IMAGE" ::/vmlinuz
mcopy -i "$esp" "$INITRD_IMAGE" ::/initrd.img
printf 'default personalos.conf\ntimeout 5\neditor yes\n' > "$work/loader.conf"
printf '%s\n' \
  'title PersonalOS Live' \
  'linux /vmlinuz' \
  'initrd /initrd.img' \
  'options personalos.live=1 personalos.debug=1 loglevel=7 ignore_loglevel earlycon=uart8250,io,0x3f8,115200n8 console=tty0 console=ttyS0,115200n8 systemd.log_target=console systemd.log_level=debug systemd.show_status=yes' \
  > "$work/personalos.conf"
mcopy -i "$esp" "$work/loader.conf" ::/loader/loader.conf
mcopy -i "$esp" "$work/personalos.conf" ::/loader/entries/personalos.conf
output="$root/build/output/PersonalOS-x86_64.iso"
xorriso -as mkisofs -R -V PERSONALOS -e efiboot.img -no-emul-boot -o "$output.tmp" "$work/iso"
mv "$output.tmp" "$output"
(cd "$(dirname "$output")" && sha256sum "$(basename "$output")" > "$(basename "$output").sha256")
echo "ISO assembled; boot and installation still require validation."
