# Live ISO input contract

The assembly scripts accept an EFI-stub kernel, static BusyBox initramfs, independently built glibc/systemd root filesystem in squashfs format, and systemd-boot EFI executable. No existing distribution root image is permitted.

The kernel fragment is a starting point, not a complete validated kernel configuration. Merge it with a pinned x86_64 base configuration, then check effective options.

The root filesystem must include systemd init, a usable console, userspace dependencies, networking, and a development toolchain for the self-hosting milestone. The ISO is live-only until a real installer exists. The build scripts do not yet acquire or compile these inputs. ISO reproducibility, firmware boot compatibility and initramfs behavior remain untested. FAT timestamps and ISO metadata must be normalized before claiming reproducibility.
