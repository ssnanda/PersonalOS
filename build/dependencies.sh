#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:?root}")"; src="$(realpath "${2:?sources}")"; tool="$(realpath "${3:?toolchain}")"
[[ "$root" != / && -d "$root/usr/include" ]]
: "${TARGET:=x86_64-linux-gnu}"
: "${JOBS:=2}"
export PATH="$tool/bin:$PATH"
export CC="$TARGET-gcc --sysroot=$root" AR="$TARGET-ar" RANLIB="$TARGET-ranlib"
export PKG_CONFIG_SYSROOT_DIR="$root" PKG_CONFIG_LIBDIR="$root/usr/lib/pkgconfig:$root/usr/share/pkgconfig"
work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
# Minimal source-built libraries. Additional requirements are version-dependent.
autobuild() (
  name="$1"; shift
  mkdir "$work/$name"; cd "$work/$name"
  "$src/$name/configure" --host="$TARGET" --build="$(gcc -dumpmachine)" --prefix=/usr --libdir=/usr/lib "$@"
  make -j"$JOBS"
  make DESTDIR="$root" install
)
# Keep upstream warnings enabled, but tolerate the known newer libc strchr qualifier diagnostic.
CFLAGS="${CFLAGS:--g -O2} -Wno-error=discarded-qualifiers" autobuild libxcrypt --disable-static --disable-obsolete-api
test -f "$root/usr/include/crypt.h"
autobuild libcap-ng --without-python
autobuild util-linux --disable-all-programs --enable-libblkid --enable-libmount --enable-libuuid --disable-nls
cp -a "$src/libcap" "$work/libcap"
make -C "$work/libcap" -j"$JOBS" CC="$CC" AR="$AR" RANLIB="$RANLIB" BUILD_CC=gcc PAM_CAP=no GOLANG=no lib=lib prefix=/usr
make -C "$work/libcap" DESTDIR="$root" prefix=/usr lib=lib PAM_CAP=no GOLANG=no install
# Static console utilities; no host distribution binaries copied.
cp -a "$src/busybox" "$work/busybox"
make -C "$work/busybox" defconfig
# The legacy tc applet uses CBQ definitions absent from current Linux UAPI.
sed -i 's/^CONFIG_TC=y$/# CONFIG_TC is not set/' "$work/busybox/.config"
grep -Fxq '# CONFIG_TC is not set' "$work/busybox/.config"
sed -i 's/^# CONFIG_STATIC is not set$/CONFIG_STATIC=y/' "$work/busybox/.config"
make -C "$work/busybox" -j"$JOBS" CROSS_COMPILE="$TARGET-" EXTRA_CFLAGS="--sysroot=$root" EXTRA_LDFLAGS="--sysroot=$root" busybox
install -m 0755 "$work/busybox/busybox" "$root/usr/bin/busybox"
for app in sh ls cat cp mv mkdir rm mount umount login getty grep modprobe; do
  ln -sfn busybox "$root/usr/bin/$app"
done
