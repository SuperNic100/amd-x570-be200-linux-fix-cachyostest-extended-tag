#!/usr/bin/env bash
# Run only inside a disposable Arch Linux/CachyOS VM or WSL2 distro.
set -Eeuo pipefail
if (( $# != 2 )); then echo "Usage: sudo bash build.sh ORIGINAL.iso OUTPUT_DIRECTORY"; exit 2; fi
if (( EUID != 0 )); then echo "Run with sudo inside the disposable Arch build system"; exit 1; fi
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO="$(realpath -e -- "$1")"
OUTDIR="$(realpath -e -- "$2")"
OUT="$OUTDIR/cachyos-desktop-linux-261123-BE200-V2.iso"
[[ -f "$ISO" && -d "$OUTDIR" && ! -e "$OUT" && ! -e "$OUT.part" ]] || { echo "Bad input or output already exists"; exit 1; }
source /etc/os-release
[[ "${ID:-}" == arch || "${ID:-}" == cachyos ]] || { echo "Use a fresh Arch Linux/CachyOS VM or Arch WSL2; current OS is $ID"; exit 1; }
[[ "$(uname -m)" == x86_64 ]] || { echo "x86_64 build host required"; exit 1; }
printf '%s  %s\n' bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec "$ISO" | sha256sum -c -
# Keep all Linux build files on the VM's Linux filesystem, never /mnt/c.
available="$(df -Pk /var/tmp | awk 'NR==2 {print $4}')"
(( available >= 70 * 1024 * 1024 )) || { echo "Need at least 70 GiB free on the Linux filesystem. Expand the VM/WSL2 virtual disk or free space."; exit 1; }
out_available="$(df -Pk "$OUTDIR" | awk 'NR==2 {print $4}')"
(( out_available >= 8 * 1024 * 1024 )) || { echo "Need at least 8 GiB free in output directory."; exit 1; }
# Test the capability before starting the long compile. A VM can be used if
# WSL2 cannot provide a private mount namespace with bind mounts.
unshare --mount --propagation private bash -c 'set -e; d="$(mktemp -d)"; mount --bind "$d" "$d"; umount "$d"; rmdir "$d"' || { echo "Mount test failed. Use a native Linux VM for the remaster."; exit 1; }
echo "This will update ONLY this Arch build environment, install compiler tools,"
echo "create a dedicated unprivileged build user if necessary, compile ALL kernel"
echo "modules, and write a separate ISO in $OUTDIR."
echo "The Windows/host OS, the original ISO, and physical disks are not modified."
echo "Ensure at least 80 GiB actual Windows disk space for the expanding WSL VHDX."
read -r -p "Continue in a disposable build environment? Type BUILD: " consent
[[ "$consent" == BUILD ]] || exit 1
pacman -Syu --needed --noconfirm base-devel clang llvm lld rust rust-src rust-bindgen \
    bc binutils cpio gettext glibc libelf libgcc openssl pahole perl python tar xxhash xz zlib zstd \
    arch-install-scripts xorriso squashfs-tools libarchive util-linux kmod mkinitcpio
export BE200_JOBS="${BE200_JOBS:-8}"
[[ "$BE200_JOBS" =~ ^[1-9][0-9]*$ ]] || { echo "BE200_JOBS must be positive integer"; exit 1; }
BUILDER="${SUDO_USER:-}"
if [[ -z "$BUILDER" || "$BUILDER" == root ]]; then
    BUILDER=be200build
    if ! id "$BUILDER" >/dev/null 2>&1; then useradd -m -s /bin/bash "$BUILDER"; fi
fi
[[ "$(id -u "$BUILDER")" != 0 ]] || { echo "Refusing to run makepkg as root"; exit 1; }
WORK="$(mktemp -d /var/tmp/be200-build.XXXXXXXX)"
chmod 0711 "$WORK"
install -d -o "$BUILDER" -m 0755 "$WORK/kernel"
cp "$KIT/kernel/"{PKGBUILD,iso.config,BE200-AMD1483-57A3-ExtendedTags.patch} "$WORK/kernel/"
chown -R "$BUILDER" "$WORK/kernel"
echo "Build staging (retained for logs/resumption): $WORK"
runuser -u "$BUILDER" -- env BE200_JOBS="$BE200_JOBS" bash -c 'cd "$1"; makepkg --noconfirm' bash "$WORK/kernel" 2>&1 | tee "$WORK/build.log"
mapfile -t packages < <(find "$WORK/kernel" -maxdepth 1 -type f -name 'linux-cachyos-be200-7.3.5-2.1-x86_64.pkg.tar.*' ! -name '*.sig' ! -name '*.part')
[[ ${#packages[@]} == 1 ]] || { echo 'Expected exactly one patched kernel package'; exit 1; }
PKG="${packages[0]}"
# Keep the package as well as the image, so subsequent remaster attempts
# don't require a second kernel compile. Never overwrite a prior package.
if [[ -e "$OUTDIR/$(basename "$PKG")" ]]; then
    cmp "$PKG" "$OUTDIR/$(basename "$PKG")" || { echo 'Package output already exists with different bytes'; exit 1; }
else
    cp -- "$PKG" "$OUTDIR/"
fi
bash "$KIT/remaster.sh" "$ISO" "$PKG" "$OUT" 2>&1 | tee "$WORK/remaster.log"
echo "Build logs: $WORK"
