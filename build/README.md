# Build pipeline
Planned stages: verified source acquisition, pinned toolchain, kernel, userspace, root filesystem, UEFI image, installable ISO. No host tools or source versions are selected by this scaffold. Reproducibility must be verified by independent clean builds.

The default systemd-boot entry is editable and routes verbose kernel, initramfs,
and systemd output to both the display and COM1 at 115200 baud. Before release
publication, `build/validate-qemu-boot.sh` boots the ISO with OVMF and requires
the `PERSONALOS_BOOT_OK` marker from the system root. Its serial transcript is
saved as `build/output/qemu-boot.log`.
