#!/usr/bin/env bash
# Dispatch the validated GitHub ISO build, or assemble locally on Linux.
set -Eeuo pipefail
cd "$(dirname "$0")/.."
mode=remote
case "${1:-}" in
  --local) mode=local ;;
  --help|-h)
    echo 'Usage: ./bin/build.sh [--local]'
    echo '  default: dispatch the GitHub Actions ISO build for the current branch'
    echo '  --local: assemble and verify locally on an x86_64 Linux host'
    exit 0
    ;;
  '') ;;
  *) echo 'ERROR: unknown option.' >&2; exit 2 ;;
esac
version="$(tr -d '[:space:]' < VERSION)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 1
if [[ "$mode" == remote ]]; then
  command -v gh >/dev/null || { echo 'ERROR: GitHub CLI (gh) is required.' >&2; exit 1; }
  gh auth status
  if [[ -n "$(git status --porcelain --untracked-files=normal)" ]]; then
    "$PWD/bin/bump.sh" --if-dirty
  fi
  [[ -z "$(git status --porcelain --untracked-files=normal)" ]] || {
    echo 'ERROR: bump completed but the working tree is still dirty.' >&2
    exit 1
  }
  branch="$(git symbolic-ref --quiet --short HEAD)" || { echo 'ERROR: detached HEAD.' >&2; exit 1; }
  upstream="$(git rev-parse --abbrev-ref '@{upstream}' 2>/dev/null)" || {
    echo "ERROR: $branch has no upstream branch; push it first." >&2
    exit 1
  }
  [[ "$(git rev-parse HEAD)" == "$(git rev-parse "$upstream")" ]] || {
    echo "ERROR: local HEAD differs from $upstream; push the commit first." >&2
    exit 1
  }
  gh workflow run iso.yml --ref "$branch"
  echo "Triggered the Development ISO build for $branch."
  echo 'Follow it with: gh run watch'
  exit 0
fi

[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]] || {
  echo 'ERROR: local ISO assembly requires x86_64 Linux.' >&2
  exit 1
}
export KERNEL_CONFIG="${KERNEL_CONFIG:-build/output/kernel.config}"
bash build/verify-boot-inputs.sh
bash build/assemble-iso.sh
iso=build/output/PersonalOS-x86_64.iso
(cd build/output && sha256sum -c PersonalOS-x86_64.iso.sha256)
bash build/validate-qemu-boot.sh "$iso"
echo "PersonalOS $version | $iso"
