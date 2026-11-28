#!/usr/bin/env bash
# Stage upstream source builds into a new root, never the host filesystem.
set -euo pipefail
[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]]
: "${SOURCES:?Directory containing verified upstream source trees}"
: "${TOOLCHAIN:?Absolute path to pinned x86_64 Linux cross-toolchain}"
: "${SOURCE_DATE_EPOCH:?Pinned source epoch}"
: "${TARGET:=x86_64-linux-gnu}"
: "${JOBS:=2}"
repo="$(cd "$(dirname "$0")/.." && pwd)"
SOURCES="$(realpath "$SOURCES")"
TOOLCHAIN="$(realpath "$TOOLCHAIN")"
export PATH="$TOOLCHAIN/bin:$PATH" LC_ALL=C TZ=UTC
export TARGET JOBS
export SOURCE_DATE_EPOCH
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
root="$work/root"
mkdir -p "$root/usr/"{bin,sbin,lib,include} "$root/etc" "$root/var" "$root/dev" "$root/proc" "$root/sys" "$root/run" "$root/tmp" "$root/root"
chmod 1777 "$root/tmp"
ln -s usr/bin "$root/bin"
ln -s usr/sbin "$root/sbin"
ln -s usr/lib "$root/lib"
ln -s usr/lib "$root/lib64"
ln -s lib "$root/usr/lib64"
export CC="$TARGET-gcc" CXX="$TARGET-g++" AR="$TARGET-ar" RANLIB="$TARGET-ranlib"
# Install the Linux UAPI headers before libc.
make -C "$SOURCES/linux" O="$work/linux" ARCH=x86 headers_install INSTALL_HDR_PATH="$root/usr"
mkdir "$work/glibc"
(
 cd "$work/glibc"
 "$SOURCES/glibc/configure" --prefix=/usr --libdir=/usr/lib --host="$TARGET" --build="$(gcc -dumpmachine)" --with-headers="$root/usr/include" --disable-werror
 make -j"$JOBS"
 make install install_root="$root"
)
# Subsequent programs must link against the staged target libc.
export CC="$TARGET-gcc --sysroot=$root" CXX="$TARGET-g++ --sysroot=$root"
export PKG_CONFIG_SYSROOT_DIR="$root"
export PKG_CONFIG_LIBDIR="$root/usr/lib/pkgconfig:$root/usr/share/pkgconfig"
# A pinned dependency builder supplies the systemd prerequisites and console tools.
# Its interface is deliberately explicit: no distro binary packages in the target.
bash "$repo/build/dependencies.sh" "$root" "$SOURCES" "$TOOLCHAIN"
# Meson cross file must describe the same compiler/sysroot and prohibit host libraries.
SYSTEMD_CROSS_FILE="$work/systemd.cross"
python3 "$repo/build/meson-cross.py" "$root" "$TARGET" "$SYSTEMD_CROSS_FILE"
# Exclude fuzz executables entirely from this release-only build.
# Upstream v259.10 still defines them when fuzz regression tests are disabled.
cp -a "$SOURCES/systemd" "$work/systemd-source"
python3 - "$work/systemd-source/meson.build" <<'PY'
import pathlib, sys
p = pathlib.Path(sys.argv[1])
s = p.read_text()
old = "        is_fuzz = name.startswith('fuzz-')\n"
new = old + "        if (is_fuzz and not want_fuzz_tests and not fuzzer_build) or (name.startswith('test-') and name != 'test-dlopen')\n                continue\n        endif\n"
alias = "alias_target('fuzzers', fuzzer_exes)"
if s.count(old) != 1 or s.count(alias) != 1:
    raise SystemExit("Unexpected systemd Meson layout; review release-only patch")
p.write_text(s.replace(old, new).replace(alias, "if fuzzer_exes.length() > 0\n        " + alias + "\nendif"))
PY
meson setup "$work/systemd" "$work/systemd-source" --cross-file "$SYSTEMD_CROSS_FILE" --prefix=/usr --libdir=lib -Dmode=release -Dtests=false -Dfuzz-tests=false
meson compile -C "$work/systemd" -j "$JOBS"
DESTDIR="$root" meson install -C "$work/systemd" --no-rebuild
bash "$repo/build/configure-rootfs.sh" "$root"
bash "$repo/build/check-rootfs.sh" "$root"
mkdir -p "$repo/build/output"
env -u SOURCE_DATE_EPOCH mksquashfs "$root" "$work/rootfs.squashfs" -noappend -all-root -all-time "$SOURCE_DATE_EPOCH" -mkfs-time "$SOURCE_DATE_EPOCH" -comp zstd -processors "$JOBS"
install -m 0644 "$work/rootfs.squashfs" "$repo/build/output/rootfs.squashfs"
