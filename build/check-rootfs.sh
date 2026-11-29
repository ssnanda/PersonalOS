#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:?Staging root required}")"
[[ "$root" != / ]]
for f in usr/lib/systemd/systemd usr/bin/systemctl usr/bin/sh usr/bin/getty usr/bin/login usr/bin/grep usr/bin/modprobe usr/bin/personalos-autologin usr/bin/personalos-boot-validate usr/lib/libc.so.6 usr/lib/ld-linux-x86-64.so.2 usr/lib/systemd/system/systemd-networkd.service usr/lib/systemd/system/systemd-resolved.service etc/systemd/system/serial-getty@.service.d/personalos.conf etc/systemd/system/getty@.service.d/personalos.conf etc/systemd/system/personalos-boot-validation.service etc/systemd/system/personalos-boot-validation.timer etc/systemd/system/timers.target.wants/personalos-boot-validation.timer etc/tmpfiles.d/personalos.conf etc/os-release; do
  [[ -e "$root/$f" ]] || { echo "Missing rootfs component: $f" >&2; exit 1; }
done
grep -Fq 'personalos:x:1000:1000:' "$root/etc/passwd" || { echo "Missing PersonalOS live user" >&2; exit 1; }
grep -Fq 'personalos:!:' "$root/etc/shadow" || { echo "PersonalOS password authentication must remain locked" >&2; exit 1; }
for unit in systemd-vconsole-setup.service systemd-logind.service systemd-logind-varlink.socket; do
  [[ -L "$root/etc/systemd/system/$unit" && "$(readlink "$root/etc/systemd/system/$unit")" == /dev/null ]] || {
    echo "Unsupported live service is not masked: $unit" >&2
    exit 1
  }
done
for f in usr/lib/systemd/systemd usr/lib/libc.so.6; do
  readelf -h "$root/$f" | grep -q 'Advanced Micro Devices X86-64' || { echo "Unexpected target architecture: $f" >&2; exit 1; }
done
# This is a structural check only; dependency closure and boot tests are still required.
echo "Root filesystem structure passed."
