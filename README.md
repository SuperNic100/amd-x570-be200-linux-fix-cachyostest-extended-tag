# AMD X570 + Intel BE200 — experimental PCIe Extended Tags workaround

A documented hardware compatibility investigation and reproducible kernel-build recipe for an Intel BE200 Wi-Fi 7 adapter that fails PCIe enumeration under Linux on an ASUS ROG Crosshair VIII Dark Hero (AMD X570).

> [!IMPORTANT]
> **Experimental, not an official AMD, Intel, ASUS, CachyOS or Linux kernel fix.**
> The minimal patched 7.3.8 diagnostic environment found the adapter, initialized
> its driver, and scanned wireless networks on one physical X570 system.
> The full patched CachyOS kernel package compiled successfully. The first ISO
> remaster failed at the chroot package-install step; a script correction is
> included here. The corrected remaster, desktop boot and stability tests
> are still pending.
> Do not install this on a production system or replace a working kernel.

## Why this exists

With the BE200 installed, earlier Pop!_OS kernels crashed during boot. Standard
CachyOS and CachyOS LTS later booted, but the Wi-Fi PCIe device was missing
from `lspci`, although the USB Bluetooth function was present. The Intel
wireless driver and firmware could not fix a device that never enumerated.

A December 2026 Linux PCI mailing-list report described comparable symptoms on
AMD B450. Bjorn Helgaas proposed an early kernel PCI fixup for AMD device ID
`1022:1483`. The root-port-only implementation was insufficient in the
reported X570 diagnostic test. Adding device ID `1022:57a3` to the same
workaround restored enumeration and made wireless scanning possible.

| Experiment | Wi-Fi PCIe device | Result |
| --- | --- | --- |
| Previous AX210 adapter | Present | Linux worked, owner reported |
| Stock Pop!_OS 6.12.10 | Not established | Boot failure with BE200 |
| Stock CachyOS 7.3.5-2 | Not listed | Desktop booted; Wi-Fi unavailable |
| Stock CachyOS LTS 6.18.64-1 | Not listed | Desktop booted; Wi-Fi unavailable |
| V1: 7.3.8 diagnostic, 1483 only | Not found | Diagnostic booted |
| V2: 7.3.8 diagnostic, 1483 + 57a3 | **Present** | iwlwifi bound; wlan0 created; scan returned networks |
| V2: full CachyOS 261123 desktop | Pending | Kernel package built; corrected ISO remaster and desktop test pending |
| Association, traffic, sustained performance, cold/warm stability | Pending | Not yet demonstrated on this X570 system |

These are observations on one machine, not a controlled characterization of
every AMD board. Read [the test record](diagnostics/observations.md) for the
scope and limitations.

## The patch

The active source patch is
[BE200-AMD1483-57A3-ExtendedTags.patch](cachyos-261123/kernel/BE200-AMD1483-57A3-ExtendedTags.patch).

It adds an early PCI fixup for AMD IDs `1022:1483` and `1022:57a3` that masks
the Extended Tag capability in the kernel's cached device capability state.
The PCI configuration routine is also changed to honor that cached state
instead of re-reading the unmodified hardware capability register.

It is intended to prevent Linux from enabling Extended Tags on those
functions during initial enumeration. It does not change PCIe generation,
lane width, voltage, Wi-Fi regulatory limits, or adapter firmware. It is not
a general routine to clear an already-enabled control bit on running hardware.
The workaround matches **all instances of both AMD IDs**, not only the affected
wireless branch; it may affect request concurrency/performance and should be
refined and reviewed before any broad deployment.

The exact underlying hardware defect is not known. The standard does not
require a switch port's own requester tag setting to change forwarding of
other functions' TLPs, so no specific tag corruption mechanism is asserted.

See [technical notes](docs/TECHNICAL.md) and [the V1 reference patch](patches/BE200-AMD-1483-ExtendedTags.v1.patch).

## Reproduce the CachyOS test

The complete experimental remaster recipe is in
[`cachyos-261123/`](cachyos-261123/README.md). It takes the original verified
CachyOS Desktop 261123 ISO, builds the exact 7.3.5-2 source release with the V2
patch, creates a distinct kernel package, and attempts to add a new boot
entry with its own matching modules and initramfs. Both stock kernel choices
remain available.

Prerequisites: a **disposable** x86-64 Arch Linux WSL2 distribution or Linux VM,
a compatible compiler/toolchain, internet access, private bind mounts, minimum
70 GiB free in its Linux filesystem, and preferably at least 100 GiB physical
host storage. Read the complete build guide before running the scripts. The
full build may take hours.

```bash
cd cachyos-261123
sudo bash build.sh /path/to/cachyos-desktop-linux-261123.iso /path/to/output-directory
```

The supplied build script updates the disposable Arch build environment and
calls privileged tools only after explicit consent. It does not flash USB
media or edit the host's BIOS/bootloader, and generates a separate output file.
It does not install the patched kernel onto the running host.

**Do not run this on your production Arch installation.** Do not publish or
flash a partial `.iso.part` image. Do not trigger PCI bus rescans or bridge
resets: prior tests on the affected system caused USB and SATA controller loss.

| Source inputs | Verification |
| --- | --- |
| ISO `cachyos-desktop-linux-261123.iso` | SHA-256 `bb9d4c4091ef6445e78f1a67052d9d3f22bdff2608f3b2e226bac99bb0b708ec` |
| Kernel release tarball | CachyOS `cachyos-7.3.5-2`, BLAKE2b pinned in PKGBUILD |
| Configuration | Extracted from actual verified ISO; BLAKE2b pinned in PKGBUILD |
| Patch | Exact V2 patch; BLAKE2b pinned in PKGBUILD |

The 7.3.5-2 source patch applied with zero fuzz. The ISO boot layout was
replayed successfully on a test image and the new menu entry was reached under
QEMU/OVMF. That smoke test used stock kernel/initramfs bytes; it was **not a
patched desktop boot**.

See [source verification](cachyos-261123/verification/source-check.txt),
[boot layout](cachyos-261123/verification/smoke-test-layout.txt), and
[QEMU menu evidence](cachyos-261123/verification/qemu-grub.txt).

## Contribute a test result

See [testing protocol](docs/TESTING.md) before trying a live image.
Report the board/chipset, BIOS version, kernel version, PCI topology and
the results of actual cold/warm boot and network tests.

Do not share MAC addresses, SSIDs, public/private IPs, serial numbers or
personal paths. Do not run invasive hardware tests on a system with important
data. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Project files

- [Technical explanation and topology](docs/TECHNICAL.md)
- [Sanitized observations and test matrix](diagnostics/observations.md)
- [Read-only validation protocol](docs/TESTING.md)
- [CachyOS build and remaster recipe](cachyos-261123/README.md)
- [Source attribution and license notices](NOTICE.md)
- [Changelog](CHANGELOG.md)
- [Local checks](tests/test_repository.py): `python3 -m unittest discover -s tests -v` (Linux, Python 3, Bash)

## Credits

The original B450 report is by Davide Antonica. The root-port workaround was
proposed by Bjorn Helgaas on the Linux PCI mailing list on 2026-12-11.
This project documents the independent X570 hardware testing and downstream
bridge extension. The diagnostic development, investigation, scripts and
documentation were created with assistance from ChatGPT/Codex; physical
tests were performed by the system owner.

See [NOTICE.md](NOTICE.md) for linked upstream references. No claim of
endorsement or upstream acceptance is made.

New project contributions are offered under GPL-2.0-only, subject to the
original upstream kernel file licenses. No kernel binaries, ISO images,
firmware blobs or private diagnostic logs are distributed here.
