#!/usr/bin/env bash
set -euo pipefail
: "${BUSYBOX_STATIC:?Path to verified static x86_64 BusyBox binary}"
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/sbin" "$root/build/output"
install -m 0755 "$BUSYBOX_STATIC" "$work/bin/busybox"
for app in sh mkdir mount umount sleep switch_root; do
  ln -s busybox "$work/bin/$app"
done
install -m 0755 "$root/build/live-init" "$work/init"
: "${SOURCE_DATE_EPOCH:?Pinned build epoch}"
find "$work" -exec touch -h -d "@$SOURCE_DATE_EPOCH" {} +
(cd "$work" && find . -print0 | LC_ALL=C sort -z | cpio --null -o -H newc --reproducible --owner=0:0 | gzip -n) > "$root/build/output/live-initrd.img.tmp"
mv "$root/build/output/live-initrd.img.tmp" "$root/build/output/live-initrd.img"
