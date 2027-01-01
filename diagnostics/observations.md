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
# Sanitized hardware test record

Snapshot: 2027-01-01 (updated after full native desktop test). This is a structured summary of owner-reported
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

The tested full image uses exact stock ISO 261123, source release
cachyos-7.3.5-2 and V2. Patch application with zero fuzz, checksum validation,
ISO layout replay and GRUB menu smoke-testing were verified in the build
workspace. The QEMU smoke test used stock kernel/initramfs payloads, not a
built V2 desktop kernel. Physical system results are tracked separately.

| Check | Status as of 2027-01-01 |
| --- | --- |
| Source tarball and ISO checksums | Verified |
| V2 patch applied with zero fuzz to 7.3.5-2 | Verified |
| Extracted stock ISO kernel configuration | Verified |
| BIOS/UEFI layout and GRUB menu smoke test | Verified, stock payload |
| Full kernel/package compilation | Successful: linux-cachyos-be200 7.3.5-2.1, owner-reported Arch WSL2 log, 2027-01-01 |
| Full ISO remaster and validation | Successful on retry with persistent staging correction; owner-reported final completion and kernel release |
| Native patched desktop boot | Successful: 7.3.5-2.1-cachyos-be200 |
| Wi-Fi association + traffic on X570 | Successful in the documented session, including 10/10 Internet ICMP replies and cumulative interface traffic |
| Bluetooth device connectivity | Successful, owner reported initialization and connections |
| Cold/warm boot reproducibility | Pending |
| USB/SATA/NVMe/GPU regression testing and sustained performance | Pending; prior failure strings absent in one filtered live kernel log |
| Persistent installed kernel (CachyOS or Pop!_OS) | Not attempted |

The initial remaster log ended with `error: '/tmp/be200.pkg.tar.zst': could
not find or read package`. This occurred after the kernel package was created
successfully and after the original root filesystem was unpacked. The probable
cause is arch-chroot mounting a separate temporary filesystem over /tmp,
obscuring the staged package. The script now uses persistent /var/tmp staging
for both the package and the initramfs. The corrected script completed on the
owner's Arch WSL2 environment, reporting the new ISO and kernel release
`7.3.5-2.1-cachyos-be200` after its built-in verification steps. The earlier
modules_install warning involving /doesnt/exist reflects the packaging
recipe's deferred depmod, not a failed compilation. The output ISO's SHA-256
value was not supplied in this record; no binary is distributed here.

## Native CachyOS desktop live test — 2027-01-01

The owner flashed the remastered ISO and booted the experimental entry. The
desktop UI listed wireless networks, connected to a network, and screenshots
showed the following command output. This is a summarized, sanitized
transcription of user-provided photographs and reports.

| Check | Observation |
| --- | --- |
| `uname -r` | `7.3.5-2.1-cachyos-be200` |
| `lspci -nnk -d 8086:272b` | `05:00.0`, `8086:272b`, subsystem `8086:00f4`, iwlwifi in use |
| `iw dev` | wlan0; channel 21, 6055 MHz, width 320 MHz, center 6105 MHz; reported TX power 22 dBm |
| `iw dev wlan0 link` | MLD listing Link 0 at 5240 MHz and Link 1 at 6055 MHz |
| Reported PHY rate and modulation | TX 2305.6 Mbit/s, 320 MHz, EHT-MCS 5, EHT-NSS 2, EHT-GI 0 |
| Reported signal | -40 dBm |
| Cumulative MLD counters | RX 2,854,178,478 bytes (2,071,862 packets); TX 981,125,072 bytes (367,046 packets) |
| Public Internet ICMP test | 10 transmitted, 10 received, 0% loss; min/avg/max/mdev RTT 13.322/16.101/19.031/1.869 ms |
| Bluetooth | Owner reports proper initialization and connection to Bluetooth devices |
| Early PCI fixup log | Seven messages, for 00:01.1, 00:01.2, 00:03.1, 00:03.2, 00:03.3, 03:01.0 and 03:06.0 |
| Filtered controller error check | No prior xHCI “not responding” / “HC died” or AHCI controller-unavailable strings shown; two informational AER enable messages |

The screenshot shows a Wi-Fi 7 association listing both 5 GHz and 6 GHz links.
It does not prove that both links carried traffic simultaneously. The reported
PHY rate is not measured Internet throughput. Cumulative packet counts are
not a timed benchmark. A 10-packet ping test is not a long-term reliability
measurement. The filtered log is not a complete kernel log, and does not
establish the absence of all controller or other issues.

### Remaining validation

- Repeat cold and warm boots with unchanged firmware settings.
- Check Windows Bluetooth after warm reboot without removing AC power.
- Confirm SATA/NVMe controller visibility, USB and GPU stability without
  invasive probing or writes to important disks.
- Measure comparable sustained throughput/latency on the local network and
  assess any performance cost of the broad bridge quirk.
- Validate a separately packaged persistent kernel and safe update/bootloader
  workflow before recommending installation.
- Obtain additional independent hardware reports and upstream review.

Update these results only after each actual test. A successful build is
not a successful hardware test.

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
tempted |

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
