#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "$0")/.." && pwd)"
: "${SOURCE_DATE_EPOCH:?Pinned build epoch required}"
[[ "$(uname -s)" == Linux && "$(uname -m)" == x86_64 ]]
export LC_ALL=C TZ=UTC
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
if [[ -n "${KERNEL_SOURCE:-}" ]]; then
  src="$(realpath "$KERNEL_SOURCE")"
  [[ -f "$src/Makefile" ]] || { echo "Invalid KERNEL_SOURCE: $src" >&2; exit 1; }
else
  python3 - "$repo/build/source-lock.json" "$work/kernel-lock.json" <<'PY'
import json, sys
data=json.load(open(sys.argv[1]))
entries=[s for s in data["sources"] if s["name"]=="linux"]
assert len(entries)==1
json.dump({"sources":entries},open(sys.argv[2],"w"))
PY
  python3 "$repo/build/acquire-sources.py" "$work/kernel-lock.json" "$work/sources"
  src="$work/sources/linux"
fi
obj="$work/obj"
mkdir "$obj"
make -C "$src" O="$obj" ARCH=x86_64 x86_64_defconfig
bash "$src/scripts/kconfig/merge_config.sh" -m -O "$obj" "$obj/.config" "$repo/build/kernel-live.config.fragment"
make -C "$src" O="$obj" ARCH=x86_64 olddefconfig
while IFS= read -r option; do
  [[ "$option" == CONFIG_*=y ]] || continue
  grep -Fxq "$option" "$obj/.config" || { echo "Required option unavailable: $option" >&2; exit 1; }
done < "$repo/build/kernel-live.config.fragment"
export KBUILD_BUILD_USER=personalos KBUILD_BUILD_HOST=builder KBUILD_BUILD_VERSION=1
export KBUILD_BUILD_TIMESTAMP="$(date -u -d "@$SOURCE_DATE_EPOCH" '+%a %b %d %T UTC %Y')"
make -C "$src" O="$obj" ARCH=x86_64 -j"${JOBS:-2}" bzImage
out="$repo/build/output"
mkdir -p "$out"
install -m 0644 "$obj/arch/x86/boot/bzImage" "$out/bzImage"
install -m 0644 "$obj/.config" "$out/kernel.config"
(cd "$out" && sha256sum bzImage kernel.config > kernel.sha256)
