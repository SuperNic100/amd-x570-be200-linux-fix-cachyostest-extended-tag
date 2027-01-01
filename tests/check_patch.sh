#!/usr/bin/env bash
# Verify the pinned official source archive and dry-run the V2 patch.
# No network, compilation, kernel installation or root needed.
set -Eeuo pipefail
[[ $# == 1 ]] || { echo "Usage: bash tests/check_patch.sh /path/to/cachyos-7.3.5-2.tar.gz" >&2; exit 2; }
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
archive="$(realpath -e -- "$1")"
digest=34499a44a378dd7a330f2fa821ebdef10f477af461e1e40f193a85c188133627c885ddd636693c4ec895c1e22ffe6d0378948ee6c51a6d9a36dca262784f916a
printf '%s  %s\n' "$digest" "$archive" | b2sum -c -
stage="$(mktemp -d)"
trap 'rm -rf -- "$stage"' EXIT
tar -xzf "$archive" -C "$stage" --strip-components=1 \
  cachyos-7.3.5-2/arch/x86/pci/fixup.c cachyos-7.3.5-2/drivers/pci/probe.c
patch --batch --forward --fuzz=0 -p1 --dry-run -d "$stage" \
  < "$repo/cachyos-261123/kernel/BE200-AMD1483-57A3-ExtendedTags.patch"
echo "Pinned source digest and V2 patch dry-run verified."
