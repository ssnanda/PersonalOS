#!/usr/bin/env bash
# Build and publish an assembled PersonalOS ISO from verified inputs.
set -Eeuo pipefail
cd "$(dirname "$0")/.."
publish=true
case "${1:-}" in
  --local) publish=false ;;
  --help|-h) echo 'Usage: bash bin/build.sh [--local]'; exit 0 ;;
  '') ;;
  *) echo 'ERROR: unknown option.' >&2; exit 2 ;;
esac
version="$(tr -d '[:space:]' < VERSION)"
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || exit 1
if [[ "$(uname -s)" != Linux ]]; then
  echo 'ERROR: ISO assembly requires Linux. Use a Linux VM or runner.' >&2
  exit 1
fi
if [[ "$publish" == true ]]; then
  command -v gh >/dev/null
  gh auth status
  [[ -z "$(git status --porcelain)" ]] || { echo 'ERROR: commit changes first.' >&2; exit 1; }
fi
bash build/assemble-iso.sh
iso=build/output/PersonalOS-x86_64.iso
(cd build/output && sha256sum -c PersonalOS-x86_64.iso.sha256)
if [[ "$publish" == true ]]; then
  gh release create "v$version" "$iso" "$iso.sha256" --repo ssnanda/PersonalOS --target "$(git rev-parse HEAD)" --title "PersonalOS $version" --notes 'Experimental live ISO; boot and installation not yet validated.' --prerelease
fi
echo "PersonalOS $version | $iso"
