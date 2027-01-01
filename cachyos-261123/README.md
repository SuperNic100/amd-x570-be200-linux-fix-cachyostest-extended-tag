# BE200 Bridge V2 — CachyOS Desktop 261123 remaster kit

**Status (2027-01-01):** experimental live desktop test succeeded on one reported X570 system. This repository contains the build recipe, not a compiled ISO. Installation and repeated stability testing remain pending.

The previously successful 7.3.8 V2 diagnostic kernel exposed the Intel BE200
(8086:272b), loaded iwlwifi firmware, created wlan0, and scanned nearby networks.
The same V2 source changes have now been applied with zero fuzz to authentic
CachyOS 7.3.5-2 release source. The full desktop kernel package, linux-cachyos-be200 7.3.5-2.1, compiled
successfully on Arch WSL2 on January 1, 2027. The first remaster stopped at
local package installation; the corrected remaster completed and the resulting
live USB booted on the reported X570 system. The BE200 associated with a Wi-Fi
network, transferred Internet traffic, and Bluetooth devices connected.
See the [test matrix](../diagnostics/observations.md) for the measured results
and remaining validation.

## Use your original Windows download

Original: `cachyos-desktop-linux-261123.iso`

Expected SHA-256:
`bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec`

You do not need to mount the ISO in Windows. The script reads the ISO file directly.

Use a **disposable Arch Linux x86-64 WSL2 distro or Arch/CachyOS Linux VM** that
has internet, root access, private bind mounts, at least 70 GiB free in its Linux
filesystem and enough physical disk space (recommend at least 100 GiB free on
the Windows drive hosting the VM or WSL virtual disk). 8 build jobs by default.
Full ThinLTO/Rust/BTF kernel compilation can take substantial time and disk
space; do not shut down the build VM. No WSL1 support.

### Windows / WSL2

In PowerShell check:

    wsl --list --verbose
    wsl --list --online

If WSL2 isn't installed, install the official Arch Linux WSL distro by using the
exact Arch distribution name shown by the second command, e.g.:

    wsl --install -d archlinux

A reboot may be requested by Windows. Do not enable or change motherboard BIOS
options just for this task; use a Linux VM if WSL2 cannot run on current settings.
Do not use an existing production Linux installation for the build.

Extract the repository into your Windows Downloads folder.
Open Arch WSL as root (replace archlinux with the displayed distro name):

    wsl -d archlinux -u root

Then, **inside the Arch shell**:

    downloads="/mnt/c/Users/YOUR_WINDOWS_USERNAME/Downloads"
    bash "$downloads/amd-x570-be200-linux-fix-cachyostest-extended-tag/cachyos-261123/build.sh" \
      "$downloads/cachyos-desktop-linux-261123.iso" "$downloads"

The script verifies the exact ISO, tests mount capabilities, asks you to type
BUILD, updates the disposable Arch environment, installs prerequisites, builds
a distinct unprivileged kernel package, then adds it to a copy of the original
desktop ISO. No original ISO overwrite, EFI partition modification, USB flash,
BIOS modification, or physical disk write beyond ordinary output files.

If using a native Linux VM instead, copy the ISO and repository into a writable Linux folder, enter the repository’s `cachyos-261123/` directory, and run:

    sudo bash ./build.sh /path/to/original.iso /path/to/output-directory

You may select build parallelism with BE200_JOBS, e.g. 8 (default). 
Keep all intermediate Linux build files on the Linux-native filesystem rather
than a Windows-mounted directory.

## Outputs

- cachyos-desktop-linux-261123-BE200-V2.iso
- cachyos-desktop-linux-261123-BE200-V2.iso.sha256
- linux-cachyos-be200-7.3.5-2.1-x86_64.pkg.tar.zst (or the package archive extension
  configured by makepkg)

The package is retained separately to allow re-running the remaster without a
second full kernel compile:

    sudo bash ./remaster.sh /path/to/original.iso /path/to/patched.pkg.tar.zst /path/to/new.iso

### Retry after the initial remaster failure

If the package compiled successfully but remastering reports that
`/tmp/be200.pkg.tar.zst` cannot be found or read, use the corrected
`remaster.sh` included here instead of recompiling. The original script
passed temporary files through the chroot's `/tmp`, which arch-chroot can
cover with a temporary mount. The correction uses a unique directory inside
the extracted root filesystem's `/var/tmp` for both the local package and the
generated initramfs, deleting those files before recompressing the filesystem.
The new remaster starts from the original ISO and accepts the existing package.
The corrected script passed syntax/path regression checks and subsequently
completed the end-to-end remaster on the reported Arch WSL2 environment.
The resulting image successfully booted on the physical X570 system.

A failed build is not a usable ISO. A partial ISO ends with .part; do not flash
it. Temporary staging directories, their printed locations and build logs are
retained for troubleshooting. Do not remove them until testing succeeds; after
success you may delete the individual staging directories you no longer need.

## What changed, exactly

- The kernel source is the **official** CachyOS 7.3.5-2 release tarball, BLAKE2b
  pinned to the upstream packaging recipe. The running configuration was
  extracted from the actual ISO's vmlinuz (not inferred from a newer release).
- The V2 patch prevents Linux enabling PCIe Extended Tags on AMD PCI devices
  1022:1483 and 1022:57a3, including the X570 bridge that precedes the BE200.
  This affects all matching bridges and is an experimental workaround; there
  may be a performance tradeoff, and it does not prove a voltage fault.
- Build with Clang ThinLTO, Rust, BTF and all in-tree configured modules. The
  toolchain version may differ from the original Clang 23.1.5 and Rust 1.100.0.
  Distributor AutoFDO/Propeller use is disabled because the original profiling
  files are not in the ISO. Other Kconfig differences may result from the
  current toolchain; required graphics/network/storage/initrd features are
  checked, and the final config is saved in the package.
- The distinct kernel release is suffixed cachyos-be200, so its kernel modules
  cannot be silently borrowed from either original kernel. The package is
  added to the unmodified original package database. Original 7.3.5-2 and LTS
  boot choices remain. Patched-kernel proprietary NVIDIA and external ZFS
  modules are not built, as the tested target has a Radeon RX 7900 XT; stock kernels
  retain those modules. Do not choose the patched kernel for ZFS/NVIDIA systems.
- The original archiso mkinitcpio config is used inside the extracted rootfs.
  The script creates a matching initramfs, recompresses the desktop filesystem,
  updates SHA-512 and preserves the original GRUB/SYSLINUX/UEFI boot structure.
- Original and patched ISO use the same ISO label/UUID to satisfy original
  bootloader search logic. Do not boot with both images attached simultaneously.
- No source code or proprietary binary from Windows is touched.

## Test on your physical machine

After the full build finishes and SHA-256 is generated, first verify the image
in a VM or use it as a live USB. Keep Secure Boot in the same state as for the
original CachyOS test. Select **CachyOS BE200 V2 (experimental)** in the boot
menu; original stock kernel options remain for fallback.

Before installing anything, check:

    uname -r
    lspci -nn -d 8086:272b
    lsusb -d 8087:0036
    nmcli device status
    sudo dmesg | grep -Ei 'Disabling Extended Tags|iwlwifi|Bluetooth|xhci|AHCI'
    sudo lspci -s 03:06.0 -vv

Expect a kernel name ending in cachyos-be200, the BE200 under bus 05 as on the
reported V2 diagnostic test (PCI bus numbers may vary), the normal iwlwifi driver, and Bluetooth visible.
Connect and test Wi-Fi, verify USB/SATA/NVMe stability, and test cold/warm boots.

**Do not run bus rescans, reset a PCI bridge, or install to an internal drive
yet.** The network installer may install a stock kernel; permanent installed
kernel packaging and update management are a separate follow-up.

## Evidence and source

- Original ISO: https://iso.cachyos.org/desktop/261123/cachyos-desktop-linux-261123.iso
- Official source recipe: https://github.com/CachyOS/linux-cachyos/blob/6c4d2ba46a5ed60c88c7d49c77b0fd1c500c2df5/linux-cachyos/PKGBUILD
- Kernel source: https://github.com/CachyOS/linux/releases/tag/cachyos-7.3.5-2
- Original V1 proposal: https://lore.kernel.org/linux-pci/20261211214652.GA2058815@bhelgaas/
- V2 patch in kernel/ is the same patch tested previously, with its original
  attribution and GPL-compatible source changes.
- The source tarball checksum and ISO checksum were verified; the V2 patch was
  applied to actual 7.3.5-2 source with --fuzz=0. Boot menu rewriting and
  xorriso replay were tested on a throwaway copy, preserving BIOS/UEFI and
  ISO UUID. The smoke-test image also reached the new GRUB menu entry under
  QEMU/OVMF, and GRUB attempted to boot it. That smoke test deliberately used stock kernel/initramfs bytes,
  not a compiled patched kernel. It is not the deliverable and is not suitable
  for BE200 use. Separately, the full package compiled on the reported Arch
  WSL2 environment; the corrected remaster completed, and the actual patched
  desktop boot, Wi-Fi association and Internet traffic, and Bluetooth
  connectivity were demonstrated on the physical test machine. Repeatability,
  storage/GPU regression tests, installed-system support and long-term
  stability remain pending.
