#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
: "${TOOLCHAIN:?Set pinned toolchain directory}"
: "${SOURCE_DATE_EPOCH:?Set pinned source epoch}"
: "${JOBS:=2}"
export TOOLCHAIN SOURCE_DATE_EPOCH JOBS
export LC_ALL=C TZ=UTC
bash "$repo/build/preflight.sh"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export SOURCES="$work/sources"
python3 "$repo/build/acquire-sources.py" "$repo/build/source-lock.json" "$SOURCES"
# Build a live kernel from the verified source tree.
mkdir "$work/kernel"
make -C "$SOURCES/linux" O="$work/kernel" ARCH=x86_64 x86_64_defconfig
"$SOURCES/linux/scripts/kconfig/merge_config.sh" -m -O "$work/kernel" "$work/kernel/.config" "$repo/build/kernel-live.config.fragment"
make -C "$SOURCES/linux" O="$work/kernel" ARCH=x86_64 olddefconfig
while IFS= read -r option; do
 [[ "$option" == CONFIG_*=y ]] || continue
 grep -Fxq "$option" "$work/kernel/.config" || { echo "Required kernel option unavailable: $option" >&2; exit 1; }
done < "$repo/build/kernel-live.config.fragment"
export KBUILD_BUILD_USER=personalos KBUILD_BUILD_HOST=builder KBUILD_BUILD_VERSION=1
export KBUILD_BUILD_TIMESTAMP="$(date -u -d "@$SOURCE_DATE_EPOCH" '+%a %b %d %T UTC %Y')"
make -C "$SOURCES/linux" O="$work/kernel" ARCH=x86_64 -j"$JOBS" bzImage
mkdir -p "$repo/build/output"
install -m 0644 "$work/kernel/arch/x86/boot/bzImage" "$repo/build/output/bzImage"
install -m 0644 "$work/kernel/.config" "$repo/build/output/kernel.config"
bash "$repo/build/userspace.sh"
echo "Kernel and root filesystem stages finished. ISO assembly and boot validation are separate gates."
