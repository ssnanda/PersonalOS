#!/usr/bin/env bash
# Launch the project-root PersonalOS ISO on Intel macOS with QEMU/HVF.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
iso="$repo/PersonalOS-x86_64.iso"
serial_log="${PERSONALOS_SERIAL_LOG:-$repo/build/output/qemu-live.log}"

[[ "$(uname -s)" == Darwin && "$(uname -m)" == x86_64 ]] || {
  echo "ERROR: this launcher requires Intel macOS." >&2
  exit 1
}
command -v qemu-system-x86_64 >/dev/null || {
  echo "ERROR: qemu-system-x86_64 is not available." >&2
  exit 1
}
[[ -s "$iso" ]] || { echo "ERROR: ISO not found: $iso" >&2; exit 1; }
mkdir -p "$(dirname "$serial_log")"
: > "$serial_log"

if [[ -n "${PERSONALOS_UEFI:-}" ]]; then
  firmware="$PERSONALOS_UEFI"
else
  for candidate in /usr/local/share/qemu/edk2-x86_64-code.fd /opt/homebrew/share/qemu/edk2-x86_64-code.fd; do
    if [[ -s "$candidate" ]]; then firmware="$candidate"; break; fi
  done
fi
[[ -n "${firmware:-}" && -s "$firmware" ]] || {
  echo "ERROR: QEMU UEFI firmware not found; set PERSONALOS_UEFI." >&2
  exit 1
}

old_pids=()
while read -r pid; do
  [[ -n "$pid" ]] || continue
  command_line="$(ps -p "$pid" -o command= 2>/dev/null || true)"
  if [[ "$command_line" == *"$iso"* ]]; then old_pids+=("$pid"); fi
done < <(pgrep -f qemu-system-x86_64 2>/dev/null || true)

if [[ "${#old_pids[@]}" -gt 0 ]]; then
  echo "Stopping previous PersonalOS QEMU process(es): ${old_pids[*]}"
  kill "${old_pids[@]}" 2>/dev/null || true
  for _ in 1 2 3 4 5; do
    remaining=()
    for pid in "${old_pids[@]}"; do
      kill -0 "$pid" 2>/dev/null && remaining+=("$pid")
    done
    [[ "${#remaining[@]}" -eq 0 ]] && break
    sleep 1
  done
  if [[ "${#remaining[@]}" -gt 0 ]]; then
    echo "Force-stopping unresponsive PersonalOS QEMU process(es): ${remaining[*]}"
    kill -KILL "${remaining[@]}" 2>/dev/null || true
  fi
fi

echo "Launching $iso"
echo "Live serial log: $serial_log"
exec qemu-system-x86_64 \
  -accel hvf \
  -machine q35 \
  -cpu host \
  -smp 2 \
  -m 2048 \
  -drive "if=pflash,format=raw,readonly=on,file=$firmware" \
  -drive "media=cdrom,format=raw,readonly=on,file=$iso" \
  -boot order=d \
  -nic user,model=virtio-net-pci \
  -display cocoa \
  -chardev "stdio,id=serial0,logfile=$serial_log,signal=off" \
  -serial chardev:serial0
