#!/usr/bin/env bash
# Boot the assembled UEFI ISO and require the system-root success marker.
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
iso="${1:-$repo/build/output/PersonalOS-x86_64.iso}"
log="${QEMU_BOOT_LOG:-$repo/build/output/qemu-boot.log}"
timeout_seconds="${QEMU_BOOT_TIMEOUT:-120}"

[[ -s "$iso" ]] || { echo "Missing ISO: $iso" >&2; exit 1; }
for command in qemu-system-x86_64 timeout; do
  command -v "$command" >/dev/null || { echo "Missing QEMU validation tool: $command" >&2; exit 1; }
done

if [[ -n "${OVMF_CODE:-}" ]]; then
  firmware="$OVMF_CODE"
else
  for candidate in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/edk2/ovmf/OVMF_CODE.fd; do
    if [[ -s "$candidate" ]]; then firmware="$candidate"; break; fi
  done
fi
[[ -n "${firmware:-}" && -s "$firmware" ]] || {
  echo "OVMF firmware not found; set OVMF_CODE to its path" >&2
  exit 1
}

mkdir -p "$(dirname "$log")"
: > "$log"
set +e
timeout --signal=TERM "$timeout_seconds" qemu-system-x86_64 \
  -machine q35,accel=tcg -cpu max -m 1024 -smp 2 \
  -drive "if=pflash,format=raw,readonly=on,file=$firmware" \
  -drive "media=cdrom,format=raw,readonly=on,file=$iso" \
  -boot order=d -display none -serial "file:$log" -monitor none \
  -no-reboot -no-shutdown &
qemu_pid=$!
while kill -0 "$qemu_pid" 2>/dev/null; do
  grep -Fq 'PERSONALOS_BOOT_OK' "$log" && break
  sleep 1
done
if kill -0 "$qemu_pid" 2>/dev/null; then kill "$qemu_pid" 2>/dev/null; fi
wait "$qemu_pid"
qemu_status=$?
set -e

if grep -Fq 'PERSONALOS_BOOT_OK' "$log"; then
  echo "QEMU live boot validation passed; serial log: $log"
  exit 0
fi
echo "QEMU live boot validation failed (QEMU status $qemu_status); serial log: $log" >&2
tail -n 80 "$log" >&2
exit 1
