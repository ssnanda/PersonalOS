#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]] || { echo "Requires x86_64 Linux builder" >&2; exit 1; }
: "${TOOLCHAIN:?Set absolute path to the target toolchain}"
: "${TARGET:=x86_64-linux-gnu}"
: "${SOURCE_DATE_EPOCH:?Set pinned build timestamp}"
[[ "$SOURCE_DATE_EPOCH" =~ ^[0-9]+$ ]]
export PATH="$TOOLCHAIN/bin:$PATH"
for cmd in gcc make python3 meson ninja pkg-config bison flex readelf sha256sum mksquashfs cpio gzip xorriso mkfs.vfat mmd mcopy; do
 command -v "$cmd" >/dev/null || { echo "Missing build prerequisite: $cmd" >&2; exit 1; }
done
for cmd in gcc g++ ar ranlib strip; do
 [[ -x "$TOOLCHAIN/bin/$TARGET-$cmd" ]] || { echo "Missing target tool: $cmd" >&2; exit 1; }
done
[[ "$("$TOOLCHAIN/bin/$TARGET-gcc" -dumpmachine)" == "$TARGET" ]]
python3 -c 'import sys; assert sys.version_info >= (3,12)'
echo "Build prerequisite checks passed (not a reproducibility certification)."
