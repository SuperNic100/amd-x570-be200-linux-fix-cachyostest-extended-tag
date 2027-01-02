# Live validation protocol

This is a **read-only diagnostic and live boot** protocol. Test on a
non-production machine with backups and a known-working boot fallback.
Do not mount or write important internal filesystems during experimental
boot testing. This project does not authorize installing a new operating
system or replacing a working bootloader.

For the expanded planned security, privacy, performance and regression
matrix, see [VALIDATION-PLAN.md](VALIDATION-PLAN.md). No formal audit,
controlled performance comparison or installed-system validation has been
completed. Start with this non-invasive protocol; do not repeat earlier
failure-inducing experiments for the sake of a baseline.

## 1. Before booting

- Verify original ISO SHA-256 and completed output SHA-256.
- Keep a known-working stock boot option and original image.
- Do not flash an incomplete `.part` ISO. Follow the USB flashing tool's
  device-selection warnings; flashing erases the selected USB drive.
- Do not change unrelated BIOS settings between comparison boots.
- Note BIOS version, current wireless/BT status, chosen kernel and whether
  the system booted cold or warm.
- Use the patched experimental entry only after validating the generated
  ISO. The stock and patched images intentionally share the original
  volume UUID; do not attach both during boot.
- The new kernel is not provided with a Secure Boot-compatible signature.
  Do not weaken an existing production security configuration to test it.

## 2. Gather detection evidence

Once at the live shell/desktop, run:

```bash
uname -r
lspci -nn -d 8086:272b
lsusb -d 8087:0036
nmcli device status
sudo dmesg | grep -Ei 'Disabling Extended Tags|iwlwifi|Bluetooth|xhci|AHCI|AER'
```

To inspect the bridge IDs without writing configuration:

```bash
lspci -nn -d 1022:1483
lspci -nn -d 1022:57a3
lspci -t
```

Only after identifying the correct PCI address from the current boot,
inspect its capabilities via `sudo lspci -s 03:06.0 -vv` (substitute the
actual address). The report is read-only. Compare the same devices across
boots and confirm the control-bit state; the advertised capability can
remain visible because the quirk changes kernel-cached capability state.

Avoid public screenshots or raw log dumps until MAC addresses, SSIDs,
hostnames, IPs, serial numbers and personal paths have been removed.

## 3. Test the live desktop

1. Confirm the PCI device is present, iwlwifi is bound, and a wireless
   interface exists.
2. Connect to a permitted Wi-Fi network using the GUI. Check association
   and normal web access. Test sustained transfer and latency to a trusted
   LAN device; no private identifiers in published results.
3. Verify USB input and Bluetooth pairing.
4. Verify SATA/NVMe controllers remain visible without writing to disks.
5. Check GPU negotiated link and rendering stability under ordinary use.
6. Target at least three cold and three warm boots; keep conditions consistent
   and report each trial, including failures or blocked tests.
7. Stop tests immediately if controller timeouts, disconnects, AHCI
   unavailability, resets or filesystem errors occur.

Do not run PCI rescans, unbind host controllers, retrain links, change
config-space registers or reset bridges. The earlier investigation saw
multiple controllers become unavailable after a rescan.

## 4. Report a reproducible result

| Field | Value |
| --- | --- |
| Board/model/chipset | |
| BIOS revision | |
| CPU | |
| Wireless PCI and USB IDs | |
| Kernel/version | |
| Patch revision | |
| Cold/warm boot | |
| Wi-Fi enumerated / driver bound | |
| Bluetooth detected / pairing tested | |
| Association / traffic tested | |
| USB/SATA/NVMe / GPU status | |
| Applicable sanitized errors | |
| Number of successful/failed trials | |
| Baseline kernel/config/firmware, if safe to compare | |
| Actual Extended Tag DevCtl states (not only fixup messages) | |
| Security and integrity observations (not a security certification) | |
| Throughput / latency method, repeated results and limitations | |
| Skipped/blocked tests and reason | |

The installer may install a stock distribution kernel rather than this
experimental kernel. No installation/automatic-update integration is
supported by the current project; full installation needs separate tests.
