# Sanitized hardware test record

Snapshot: 2027-01-01. This is a structured summary of owner-reported
observations and screenshots, not a complete machine-generated log.

No private MAC addresses, network names, hostnames, IP addresses, paths or
drive serials have been retained.

## Test platform

| Component | Reported hardware |
| --- | --- |
| Board/chipset | ASUS ROG Crosshair VIII Dark Hero / AMD X570 |
| CPU | AMD Ryzen 7 5800X |
| RAM | 64 GB DDR4 |
| GPU | AMD Radeon RX 7900 XT |
| Wireless module | Intel BE200 in board's original M.2 wireless housing |
| Previous module | Intel AX210 |
| Wi-Fi PCI ID | 8086:272b |
| Bluetooth USB ID | 8087:0036 |
| CPU root port ID | 1022:1483 |
| Chipset downstream port ID | 1022:57a3 |
| Chipset upstream port ID | 1022:57ad |
| BIOS revision | 5601 observed in earlier diagnostic snapshot; exact V2 boot revision not independently captured |

## Previous troubleshooting

| Test | Observation | Interpretation limits |
| --- | --- | --- |
| Original Pop!_OS (6.12.10-76061203-generic), other Pop live image | Boot failure when adapter present/enabled; both wireless functions disabled permitted boot | Failure before successful Wi-Fi init; exact fault not established |
| Windows 11, BE200 | Wi-Fi works; Bluetooth sometimes power-error state after failed Linux boot until AC loss | Warm-reset state persists; no direct voltage measurement |
| Force SB Link generations 1–4 | Boot failure persisted; Bluetooth recovered in Windows after warm reboot in these manual settings | Not a fix; not a controlled electrical test |
| CachyOS 7.3.5-2 and LTS 6.18.64-1 | Live desktop boots; USB Bluetooth appears, Wi-Fi PCI endpoint absent; nmcli loopback only | Not a missing NetworkManager profile |
| Stock kernel port PM disabled | Bridge changed D3hot to D0; PCI endpoint remained absent | D-state alone insufficient |
| Removing external USB peripherals | Wi-Fi still absent | External peripherals not enough to explain symptoms |
| Late PCI rescan | xHCI controllers stop responding, USB input lost; AHCI controller unavailable and SATA link errors | Unsafe to repeat; no data-loss conclusion made |

## Minimal diagnostic kernels

The minimal environments booted from media; they were not full desktop
distributions. The V1 and V2 code was derived from CachyOS 7.3.8-1.

| Experiment | EARLY fixups | Observed result |
| --- | --- | --- |
| V1 | 1022:1483 | With BE200 installed, diagnostic booted, device not found |
| V2 | 1022:1483, 1022:57a3 | PCI endpoint appeared at 05:00.0; driver loaded; WLAN interface exposed |

### Selected V2 observations from screenshots

- Kernel release shown: 7.3.8-be200-bridge-v2.
- Early fixup messages for root ports and downstream port 03:06.0.
- PCI device present at 05:00.0 with ID 8086:272b.
- Intel BE200 driver in use: iwlwifi.
- Firmware loaded: gl-c0-fm-c0-c107.ucode (version 107.1b444747.0).
- Wireless interface created: wlan0.
- USB Bluetooth function 8087:0036 detected.
- Bluetooth firmware logs indicated already-loaded firmware and Fseq success
  on the V2 boot; actual pairing/connectivity not tested in this record.
- The owner brought wlan0 up and wireless scanning returned nearby networks.
  Network names and hardware addresses intentionally omitted.
- No manual PCI rescan was performed by the diagnostic report.

This demonstrates detection and scanning in one reported V2 physical test.
It **does not prove** association, sustained traffic, complete desktop
stability, every boot working, or a universal AMD X570 fix.

## Full desktop rebuild

The intended full image uses exact stock ISO 261123, source release
cachyos-7.3.5-2 and V2. Patch application with zero fuzz, checksum validation,
ISO layout replay and GRUB menu smoke-testing were verified in the build
workspace. The QEMU smoke test used stock kernel/initramfs payloads, not a
built V2 desktop kernel. Physical system results are tracked separately.

| Check | Initial status |
| --- | --- |
| Source tarball and ISO checksums | Verified |
| V2 patch applied with zero fuzz to 7.3.5-2 | Verified |
| Extracted stock ISO kernel configuration | Verified |
| BIOS/UEFI layout and GRUB menu smoke test | Verified, stock payload |
| Full kernel/package compilation | Successful: linux-cachyos-be200 7.3.5-2.1, owner-reported Arch WSL2 log, 2027-01-01 |
| Full ISO remaster and validation | Initial attempt verified ISO/SquashFS digests and extracted rootfs; failed at local chroot package installation; corrected script awaits retry |
| Native patched desktop boot | Pending |
| Wi-Fi association + traffic on X570 | Pending |
| Cold/warm boot reproducibility | Pending |
| USB/SATA/NVMe stability + performance | Pending |
| Persistent installed kernel (CachyOS or Pop!_OS) | Not attempted |

The initial remaster log ended with `error: '/tmp/be200.pkg.tar.zst': could
not find or read package`. This occurred after the kernel package was created
successfully and after the original root filesystem was unpacked. The probable
cause is arch-chroot mounting a separate temporary filesystem over /tmp,
obscuring the staged package. The script now uses persistent /var/tmp staging
for both the package and the initramfs. The actual corrected remaster is not
yet verified. The earlier modules_install warning involving /doesnt/exist
reflects the packaging recipe's deferred depmod, not a failed compilation.

Update these results only after each actual test. A successful build is
not a successful hardware test.
