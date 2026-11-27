#!/usr/bin/env bash
# Build a verified, explicitly selected upstream kernel archive on a Linux build host.
set -euo pipefail
[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]] || { echo "Requires x86_64 Linux build host" >&2; exit 1; }
: "${KERNEL_ARCHIVE:?Set path to upstream tar.xz archive}"
: "${KERNEL_SHA256:?Set independently verified SHA-256}"
: "${KERNEL_CONFIG:?Set path to version-controlled kernel config}"
[[ "$KERNEL_SHA256" =~ ^[a-f0-9]{64}$ ]] || exit 1
actual="$(sha256sum "$KERNEL_ARCHIVE" | awk '{print $1}')"
[[ "$actual" == "$KERNEL_SHA256" ]] || { echo "Kernel hash mismatch" >&2; exit 1; }
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/src" "$work/obj" "$root/build/output"
tar -xJf "$KERNEL_ARCHIVE" --strip-components=1 -C "$work/src"
cp "$KERNEL_CONFIG" "$work/obj/.config"
export KBUILD_BUILD_USER=personalos KBUILD_BUILD_HOST=builder KBUILD_BUILD_VERSION=1
: "${SOURCE_DATE_EPOCH:?Set pinned source timestamp}"
export KBUILD_BUILD_TIMESTAMP="$(date -u -d "@$SOURCE_DATE_EPOCH" '+%a %b %d %T UTC %Y')"
make -C "$work/src" O="$work/obj" ARCH=x86_64 olddefconfig
make -C "$work/src" O="$work/obj" ARCH=x86_64 -j"${JOBS:-2}" bzImage
install -m 0644 "$work/obj/arch/x86/boot/bzImage" "$root/build/output/bzImage"
cp "$work/obj/.config" "$root/build/output/kernel.config"
