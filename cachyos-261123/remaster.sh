#!/usr/bin/env bash
# Add the distinct patched package to the original ISO rather than replacing
# either original kernel. Run only in a disposable Arch/CachyOS Linux VM/WSL2.
set -Eeuo pipefail
if (( EUID != 0 )); then echo "Run as root inside the build VM/WSL2." >&2; exit 1; fi
if (( $# != 3 )); then echo "Usage: remaster.sh ORIGINAL.iso PATCHED.pkg.tar.zst OUTPUT.iso" >&2; exit 2; fi
KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ISO="$(realpath -e -- "$1")"
PKG="$(realpath -e -- "$2")"
OUT="$(realpath -m -- "$3")"
[[ -f "$ISO" && -f "$PKG" && "$OUT" != "$ISO" && ! -e "$OUT" && ! -e "$OUT.part" ]] || { echo 'Invalid input or output already exists'; exit 2; }
[[ -d "$(dirname "$OUT")" ]] || { echo 'Output directory must exist'; exit 2; }
if [[ "${BE200_MOUNT_NAMESPACE:-}" != 1 ]]; then
    exec unshare --mount --propagation private env BE200_MOUNT_NAMESPACE=1 bash "$0" "$ISO" "$PKG" "$OUT"
fi
for c in xorriso unsquashfs mksquashfs arch-chroot pacman bsdtar sha256sum sha512sum blkid python3 mount umount; do
    command -v "$c" >/dev/null || { echo "Missing tool: $c"; exit 1; }
done
expected=bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec
printf '%s  %s\n' "$expected" "$ISO" | sha256sum -c -
pkginfo="$(bsdtar -xOf "$PKG" .PKGINFO)"
grep -qx 'pkgname = linux-cachyos-be200' <<<"$pkginfo"
grep -qx 'pkgver = 7.3.5-2.1' <<<"$pkginfo"
mapfile -t rels < <(bsdtar -tf "$PKG" | sed -nE 's@^usr/lib/modules/([^/]+)/vmlinuz$@\1@p')
[[ ${#rels[@]} == 1 && "${rels[0]}" == *-cachyos-be200 ]] || { echo 'Unexpected package kernel release'; exit 1; }
rel="${rels[0]}"
WORK="$(mktemp -d /var/tmp/be200-iso.XXXXXXXX)"
echo "Remaster staging: $WORK (retained for inspection)"
ROOT="$WORK/root"
TREE="$WORK/iso"
mkdir -p "$TREE/arch/boot/x86_64" "$TREE/arch/x86_64" "$TREE/boot/grub" "$TREE/boot/syslinux"
mounted=0
cleanup() {
    if (( mounted )); then umount -R -- "$ROOT" || echo "WARNING: unable to unmount $ROOT" >&2; fi
}
trap cleanup EXIT
# Extract only things that will change. xorriso reuses unchanged ISO content
# from the original and replays the verified BIOS + appended UEFI boot layout.
xorriso -osirrox on -indev "$ISO" \
    -extract /arch/x86_64/airootfs.sfs "$WORK/original.sfs" \
    -extract /arch/x86_64/airootfs.sha512 "$WORK/original.sha512" \
    -extract /arch/pkglist.x86_64.txt "$TREE/arch/pkglist.x86_64.txt" \
    -extract /boot/grub/grub.cfg "$TREE/boot/grub/grub.cfg" \
    -extract /boot/grub/loopback.cfg "$TREE/boot/grub/loopback.cfg" \
    -extract /boot/syslinux/archiso_sys-linux.cfg "$TREE/boot/syslinux/archiso_sys-linux.cfg" \
    -extract /boot/syslinux/archiso_sys.cfg "$TREE/boot/syslinux/archiso_sys.cfg"
# xorriso extracted original files as read-only. Give owner write permission
# only on copies in our private staging directory.
chmod u+w "$TREE/arch/pkglist.x86_64.txt" "$TREE/boot/grub/"*.cfg "$TREE/boot/syslinux/"*.cfg
expected_sfs="$(awk '{print $1}' "$WORK/original.sha512")"
printf '%s  %s\n' "$expected_sfs" "$WORK/original.sfs" | sha512sum -c -
unsquashfs -d "$ROOT" -processors "${BE200_JOBS:-8}" "$WORK/original.sfs"
rm -- "$WORK/original.sfs"
# Preserve the original package database and add, not replace, a local pkg.
# arch-chroot must enter a mountpoint. Mounts are in a private namespace.
mount --bind "$ROOT" "$ROOT"
mounted=1
# arch-chroot may mount a temporary filesystem over /tmp on entry.
# Use a persistent path for files shared between separate chroot calls.
mkdir -p "$ROOT/var/tmp"
CHROOT_WORK="$(mktemp -d "$ROOT/var/tmp/be200-remaster.XXXXXXXX")"
chmod 0755 "$CHROOT_WORK"
CHROOT_PATH="${CHROOT_WORK#"$ROOT"}"
install -m644 "$PKG" "$CHROOT_WORK/be200.pkg.tar.zst"
arch-chroot "$ROOT" pacman -U --noconfirm "$CHROOT_PATH/be200.pkg.tar.zst"
rm -f -- "$CHROOT_WORK/be200.pkg.tar.zst"
arch-chroot "$ROOT" depmod -a "$rel"
# Use the ISO's installed mkinitcpio and archiso configuration (not the
# VM's config or modules). Original archiso.conf has no autodetect hook.
arch-chroot "$ROOT" mkinitcpio -k "$rel" -g "$CHROOT_PATH/initramfs-linux-cachyos-be200.img"
install -m644 "$ROOT/usr/lib/modules/$rel/vmlinuz" "$TREE/arch/boot/x86_64/vmlinuz-linux-cachyos-be200"
install -m644 "$CHROOT_WORK/initramfs-linux-cachyos-be200.img" "$TREE/arch/boot/x86_64/initramfs-linux-cachyos-be200.img"
arch-chroot "$ROOT" lsinitcpio "$CHROOT_PATH/initramfs-linux-cachyos-be200.img" > "$WORK/initramfs-files.txt"
grep -F "usr/lib/modules/$rel/" "$WORK/initramfs-files.txt" >/dev/null
grep -F 'hooks/archiso' "$WORK/initramfs-files.txt" >/dev/null
rm -f -- "$CHROOT_WORK/initramfs-linux-cachyos-be200.img"
rmdir -- "$CHROOT_WORK"
arch-chroot "$ROOT" pacman -Q linux-cachyos linux-cachyos-lts linux-cachyos-be200
arch-chroot "$ROOT" pacman -Q > "$TREE/arch/pkglist.x86_64.txt"
umount -R -- "$ROOT"; mounted=0
# Ensure no temporary mount has polluted the rootfs.
if mountpoint -q "$ROOT"; then echo "Rootfs still mounted; aborting"; exit 1; fi
mksquashfs "$ROOT" "$TREE/arch/x86_64/airootfs.sfs" -noappend -comp xz -Xbcj x86 -b 1M -processors "${BE200_JOBS:-8}"
(cd "$TREE/arch/x86_64" && sha512sum airootfs.sfs > airootfs.sha512)
python3 "$KIT/edit-menus.py" "$TREE"
# Original GRUB EFI image uses the original ISO identifier. Preserve it.
# Do not mount original and custom media simultaneously during live boot.
xorriso -indev "$ISO" -outdev "$OUT.part" -overwrite on \
    -map "$TREE/arch/x86_64/airootfs.sfs" /arch/x86_64/airootfs.sfs \
    -map "$TREE/arch/x86_64/airootfs.sha512" /arch/x86_64/airootfs.sha512 \
    -map "$TREE/arch/pkglist.x86_64.txt" /arch/pkglist.x86_64.txt \
    -map "$TREE/arch/boot/x86_64/vmlinuz-linux-cachyos-be200" /arch/boot/x86_64/vmlinuz-linux-cachyos-be200 \
    -map "$TREE/arch/boot/x86_64/initramfs-linux-cachyos-be200.img" /arch/boot/x86_64/initramfs-linux-cachyos-be200.img \
    -map "$TREE/boot/grub/grub.cfg" /boot/grub/grub.cfg \
    -map "$TREE/boot/grub/loopback.cfg" /boot/grub/loopback.cfg \
    -map "$TREE/boot/syslinux/archiso_sys-linux.cfg" /boot/syslinux/archiso_sys-linux.cfg \
    -map "$TREE/boot/syslinux/archiso_sys.cfg" /boot/syslinux/archiso_sys.cfg \
    -boot_image any replay -volume_date uuid 2026112300223400 -commit -end
# Verify UUID, BIOS/UEFI entries and payload bytes before finalizing.
[[ "$(blkid -p -s UUID -o value "$OUT.part")" == '2026-11-23-00-22-34-00' ]]
xorriso -indev "$OUT.part" -report_el_torito plain -report_system_area plain > "$WORK/output-layout.txt" 2>&1
grep -E 'El Torito boot img.*BIOS' "$WORK/output-layout.txt"
grep -E 'El Torito boot img.*UEFI' "$WORK/output-layout.txt"
mkdir "$WORK/verify"
xorriso -osirrox on -indev "$OUT.part" \
    -extract /arch/boot/x86_64/vmlinuz-linux-cachyos-be200 "$WORK/verify/vmlinuz" \
    -extract /arch/boot/x86_64/initramfs-linux-cachyos-be200.img "$WORK/verify/initramfs" \
    -extract /arch/x86_64/airootfs.sha512 "$WORK/verify/airootfs.sha512" \
    -extract /boot/grub/grub.cfg "$WORK/verify/grub.cfg"
cmp "$WORK/verify/vmlinuz" "$TREE/arch/boot/x86_64/vmlinuz-linux-cachyos-be200"
cmp "$WORK/verify/initramfs" "$TREE/arch/boot/x86_64/initramfs-linux-cachyos-be200.img"
cmp "$WORK/verify/airootfs.sha512" "$TREE/arch/x86_64/airootfs.sha512"
cmp "$WORK/verify/grub.cfg" "$TREE/boot/grub/grub.cfg"
# Validate the actual embedded SquashFS in the ISO as well.
xorriso -osirrox on -indev "$OUT.part" -extract /arch/x86_64/airootfs.sfs "$WORK/verify/airootfs.sfs"
(cd "$WORK/verify" && sha512sum -c airootfs.sha512)
rm -f -- "$WORK/verify/airootfs.sfs"
mv -- "$OUT.part" "$OUT"
(cd "$(dirname "$OUT")" && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256")
printf '\nFINISHED: %s\nKernel release: %s\nLive-test only; do not install yet.\n' "$OUT" "$rel"
printf 'Build staging retained at %s\n' "$WORK"
