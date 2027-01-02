# AMD X570 + Intel BE200 — experimental PCIe Extended Tags workaround

A documented hardware compatibility investigation and reproducible kernel-build recipe for an Intel BE200 Wi-Fi 7 adapter that fails PCIe enumeration under Linux on an ASUS ROG Crosshair VIII Dark Hero (AMD X570).

> [!IMPORTANT]
> **Experimental, not an official AMD, Intel, ASUS, CachyOS or Linux kernel fix.**
> **Live desktop milestone (2027-01-01):** a full remastered CachyOS 261123
> USB image booted on the reported physical X570 system using
> `7.3.5-2.1-cachyos-be200`. Wi-Fi enumeration, network association, Internet
> traffic, and Bluetooth device connectivity succeeded in the documented session.
> Repeated cold/warm boots, cross-OS recovery, storage/GPU regression testing,
> installed-system integration and long-term stability remain unverified.
> **Security, privacy and performance impact: unknown.** No formal security
> review, isolation validation or controlled comparative performance
> benchmarking has been completed. The successful live session does not
> establish that the workaround is safe or performance-neutral.
> See the [planned validation and risk assessment](docs/VALIDATION-PLAN.md).
> This is a live-test recipe, not an installation recommendation.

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
| V2: full CachyOS 261123 desktop | **Present** | Corrected remaster completed; native desktop, iwlwifi and wlan0 confirmed |
| V2 desktop Wi-Fi association and Internet traffic | **Passed** | Two MLO links listed (5 and 6 GHz); 320 MHz; 10/10 public ICMP replies |
| V2 desktop Bluetooth | **Passed** | Owner reports device initialization and successful Bluetooth connections |
| Cold/warm repeatability, storage/GPU regressions, sustained performance and installed-system support | Pending | Not established by the documented session |

These are observations on one machine, not a controlled characterization of
every AMD board. Read [the test record](diagnostics/observations.md) for the
scope and limitations.

### Native desktop network evidence (2027-01-01)

| Observation | Result |
| --- | --- |
| Kernel release | `7.3.5-2.1-cachyos-be200` |
| PCI endpoint | `05:00.0` / `8086:272b` |
| Driver / interface | `iwlwifi` / `wlan0` |
| MLO link frequencies | 5240 MHz and 6055 MHz |
| Reported TX PHY rate | 2305.6 Mbit/s, 320 MHz, EHT, 2 spatial streams |
| Reported signal | -40 dBm |
| Internet ICMP test | 10/10 replies, 0% loss, 16.101 ms average RTT |
| Interface counters | 2.85 GB RX / 0.98 GB TX (cumulative, not a throughput benchmark) |

Seven early Extended Tags fixup messages were observed, including downstream
bridge `03:06.0`. The filtered kernel log did not show the previous xHCI/AHCI
failure signatures. The wireless statistics establish connectivity and listed
MLO links, not simultaneous traffic on both links or a measured application
throughput. No private network identifiers or raw screenshots are included.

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

## Planned security, performance and regression validation

The current V2 workaround matches multiple AMD PCIe ports, so validation
must extend beyond Wi-Fi. The following are **planned tests**, not results.

| Area | Planned validation | Status |
| --- | --- | --- |
| Security / privacy | Source review, effective IOMMU/DMA isolation and ACS configuration, kernel mitigations, Wi-Fi security and kernel/package integrity | Not assessed |
| PCIe correctness | Actual Extended Tag control state at boot and after resume, firmware-initialized tags, error handling and a narrower quirk | Pending |
| Wi-Fi performance | Repeated LAN throughput, latency, jitter, loss, reconnect and Wi-Fi/Bluetooth coexistence tests | Pending |
| GPU and storage | Matched graphics workloads, PCIe link negotiation, read-only NVMe/SATA performance and data-integrity checks | Pending |
| Reliability | Repeated cold/warm boots, idle/load, suspend/resume where safe, USB/BT and Windows warm-reboot behavior | Pending |
| Maintenance | Separate kernel package, matching modules/initramfs, boot fallback, rebuilds and security updates | Pending |
| Independent review | Additional boards, upstream Linux PCI review and documented limitations | Pending |

Extended Tags are PCIe transaction identifiers, not a security or privacy
control. Reducing requester tag capacity may reduce concurrency on some
workloads, even if the link still negotiates the same speed and width. The
patch does not intentionally alter IOMMU, ACS, encryption or authentication,
but actual runtime security and cross-device effects have not been assessed.
Neither the observed 2305.6 Mbit/s PHY rate nor the short ping test is a
comparative performance benchmark.

We intend to compare closely matched stock and patched builds where that is
safe and feasible. The stock BE200 Wi-Fi function did not enumerate on the
reported system, so stock Wi-Fi throughput on this hardware is unavailable
as a baseline. See the [validation plan](docs/VALIDATION-PLAN.md) for
comparison criteria, non-destructive procedures and reporting requirements.

## Reproduce the CachyOS test

The complete experimental remaster recipe is in
[`cachyos-261123/`](cachyos-261123/README.md). It takes the original verified
CachyOS Desktop 261123 ISO, builds the exact 7.3.5-2 source release with the V2
patch, creates a distinct kernel package, and adds a new boot entry with its
own matching modules and initramfs. Both stock kernel choices remain
available. The corrected remaster script completed successfully in the
reported build; the resulting image passed the documented native live test.
An online installation may fetch a stock kernel, so this does not yet
provide a validated installed-system workflow.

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
- [Planned security, performance and regression validation](docs/VALIDATION-PLAN.md)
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
