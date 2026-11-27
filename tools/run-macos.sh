#!/usr/bin/env bash
set -euo pipefail
[[ "$(uname -s)" == Darwin && "$(uname -m)" == x86_64 ]] || { echo "Requires Intel macOS" >&2; exit 1; }
command -v qemu-system-x86_64 >/dev/null
command -v qemu-img >/dev/null
: "${PERSONALOS_UEFI:?Set PERSONALOS_UEFI to a compatible QEMU UEFI firmware file}"
[[ -r "$PERSONALOS_UEFI" ]]
state="${PERSONALOS_STATE:-$HOME/.personalos}"
mkdir -p "$state"
disk="$state/system.qcow2"
if [[ ! -f "$disk" ]]; then qemu-img create -f qcow2 "$disk" 32G; fi
args=(-accel hvf -machine q35 -cpu host -smp 2 -m 2048 -bios "$PERSONALOS_UEFI" -drive "file=$disk,format=qcow2,if=virtio" -nic user,model=virtio-net-pci)
if [[ "${1:-}" == install ]]; then
  : "${2:?Provide an explicit GitHub release tag}"
  tag="$2"
  [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([.-][a-zA-Z0-9.-]+)?$ ]] || exit 1
  tmp="$(mktemp -d "$state/download.XXXXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  base="https://github.com/ssnanda/PersonalOS/releases/download/$tag"
  curl --fail --location --proto '=https' "$base/PersonalOS-x86_64.iso" -o "$tmp/PersonalOS-x86_64.iso"
  curl --fail --location --proto '=https' "$base/PersonalOS-x86_64.iso.sha256" -o "$tmp/PersonalOS-x86_64.iso.sha256"
  expected="$(awk 'NR==1{print $1}' "$tmp/PersonalOS-x86_64.iso.sha256")"
  actual="$(shasum -a 256 "$tmp/PersonalOS-x86_64.iso" | awk '{print $1}')"
  [[ "$expected" =~ ^[a-fA-F0-9]{64}$ && "$expected" == "$actual" ]] || { echo "ISO checksum mismatch" >&2; exit 1; }
  mv "$tmp/PersonalOS-x86_64.iso" "$state/PersonalOS-x86_64.iso"
  args+=(-cdrom "$state/PersonalOS-x86_64.iso" -boot once=d)
elif [[ $# -ne 0 ]]; then
  echo "Usage: bash tools/run-macos.sh [install vX.Y.Z]" >&2; exit 1
fi
exec qemu-system-x86_64 "${args[@]}"
