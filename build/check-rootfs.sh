#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:?Staging root required}")"
[[ "$root" != / ]]
for f in usr/lib/systemd/systemd usr/bin/sh usr/bin/getty usr/lib/libc.so.6 usr/lib/ld-linux-x86-64.so.2 usr/lib/systemd/system/systemd-networkd.service usr/lib/systemd/system/systemd-resolved.service etc/systemd/system/serial-getty@.service.d/personalos.conf etc/systemd/system/personalos-boot-success.service etc/systemd/system/multi-user.target.wants/personalos-boot-success.service etc/os-release; do
  [[ -e "$root/$f" ]] || { echo "Missing rootfs component: $f" >&2; exit 1; }
done
for f in usr/lib/systemd/systemd usr/lib/libc.so.6; do
  readelf -h "$root/$f" | grep -q 'Advanced Micro Devices X86-64' || { echo "Unexpected target architecture: $f" >&2; exit 1; }
done
# This is a structural check only; dependency closure and boot tests are still required.
echo "Root filesystem structure passed."
