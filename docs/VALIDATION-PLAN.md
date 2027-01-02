# Planned security, performance and regression validation

**Status: experimental; security, privacy and performance impact unknown.**
Plan added 2027-01-01. All proposed tests below remain pending unless
explicitly documented as observed in the [hardware record](../diagnostics/observations.md).
No formal security audit, controlled comparative benchmark, or production
qualification has been completed. The intent is to investigate, not assume,
the absence of regressions.

## 1. What is established

On the reported ASUS ROG Crosshair VIII Dark Hero / Ryzen 7 5800X / Intel
BE200 system, the V2 patch (AMD IDs 1022:1483 and 1022:57a3) restored Wi-Fi
PCIe enumeration in a minimal diagnostic boot and a full CachyOS live
desktop. Kernel `7.3.5-2.1-cachyos-be200` bound iwlwifi, connected to Wi-Fi
and returned 10/10 Internet ping replies. Bluetooth connectivity was
reported working. The link reported a 2305.6 Mbit/s TX PHY rate at 320 MHz;
this is a negotiated rate, not measured application throughput. A short
ping test, cumulative counters and one filtered log cannot establish
long-term reliability or performance neutrality.

The exact underlying hardware interoperability defect remains unconfirmed.

## 2. Open questions and hypotheses

| Question | Current assessment |
| --- | --- |
| Could fewer tags limit PCIe throughput? | Plausible on affected requesters or workloads; unmeasured. Conventional 5-bit and 8-bit tag spaces provide 32 and 256 identifier values, respectively; actual concurrency depends on hardware and path. |
| Does the quirk affect unrelated devices? | All matching AMD ports are in scope, not only the Wi-Fi bridge. GPU, NVMe, SATA and USB regressions and their actual PCI paths need examination. |
| Is security or privacy affected? | Unknown. Extended Tags are not themselves a security mechanism, but the change to early PCI configuration and interactions with isolation, errors and firmware state are not audited. |
| Is the control bit always disabled? | Not guaranteed by the cached mask: the configuration routine can return before touching Device Control, including before the stock host-wide disable branch. |
| Is this a universal X570 fix? | Unknown; evidence is from one physical board, with upstream B450 work as context. |

See [technical notes](TECHNICAL.md) and the [actual V2 source patch](../cachyos-261123/kernel/BE200-AMD1483-57A3-ExtendedTags.patch).

## 3. Safety and comparison design

- Use a non-production live/test system, verified backups and an independent
  known-working boot fallback. Do not mount or write important filesystems.
- **Do not** rescan PCI buses, write PCI configuration registers, reset
  bridges, unbind USB/SATA controllers, force link retraining, or repeat the
  earlier controller-loss experiment. Do not disable IOMMU, ACS, mitigations,
  Secure Boot, encryption or other protections to make a test pass.
- Stop at controller disappearance, PCIe error storms, I/O errors, freezes,
  unexplained resets, failed integrity checks or thermal issues. Record
  failures; avoid additional I/O and shut down safely if possible. Do not
  deliberately boot an already-known unsafe configuration on data-bearing hardware.
- Ideally compare two builds from identical source release, compiler,
  configuration, firmware and modules, with the quirk as the only intended
  difference. Keep identical BIOS, power, AP, GPU and storage settings;
  record deviations, link topology and temperature.
- Stock BE200 Wi-Fi did not enumerate on this specific system. Report
  stock Wi-Fi throughput as unavailable, not zero or a percentage speedup.
  A known-safe stock/AX210 or separately tested compatible system may be
  an additional comparison; disclose the differing adapter or platform.
  If a safe same-hardware baseline is impossible, report patched-only
  measurements and mark relative performance unknown. Do not invent results.
- Target at least three cold boots and three warm boots; repeat comparable
  performance tests at least three times where practical. Record workload,
  duration, conditions, all results, median and variability (p95 latency
  where enough samples exist). Use consistent test conditions and note
  measurement limits, rather than assuming a universal acceptable regression.

## 4. Test matrix

The criteria below are goals and reporting requirements, not pass results.
A failure, skipped test or inconclusive comparison is a valid report.

| ID | Area | Planned test / expected evidence | Status |
| --- | --- | --- | --- |
| PCI-01 | Enumeration | Repeat cold/warm boot; BE200 appears, driver binds, Wi-Fi usable; record all boot failures. | Pending |
| PCI-02 | Control state | Inspect DevCap and DevCtl ExtTag for each matched port and relevant unmodified upstream bridge; compare after cold/warm boot and safe resume. | Pending |
| PCI-03 | Error handling | Review kernel logs for PCIe/AER, completion, xHCI, AHCI, NVMe and GPU errors before/after normal workloads. | Pending |
| SEC-01 | Code review | Review the early fixup, cached-cap consumers and generic configuration path on matched and non-matched ports; check firmware-enabled tags and `host->no_ext_tags` interactions, reset/resume behavior. | Pending |
| SEC-02 | DMA isolation | Compare effective IOMMU mode, relevant device groups and ACS controls without weakening protection. Investigate differences; group membership alone does not prove isolation. | Pending |
| SEC-03 | Security posture | Compare relevant kernel config, command line, CPU mitigations, LSM/lockdown and Secure Boot/module-signing posture under equivalent conditions. | Pending |
| SEC-04 | Wireless/privacy | Verify expected WPA2/WPA3 policy and ordinary connection behavior on a trusted network; review whether patch or packaging changes authentication, access controls or privacy defaults. Publish no identifying radio/network data. | Pending |
| SEC-05 | Integrity and maintenance | Verify source, patch and build/package checksums, trusted boot/signing strategy, matching modules and security update lifecycle; review trust/provenance, not just hashes. | Pending |
| PERF-01 | Wi-Fi | Sustained LAN TCP throughput in both directions, UDP jitter/loss at a controlled load if appropriate, latency under idle/load, band/channel/MLO state and signal; compare only with a safe, comparable baseline. | Pending |
| PERF-02 | PCIe/GPU | Verify negotiated link generation/width under ordinary load and repeat matched rendering/game benchmarks. Record FPS/frame times and errors; negotiated link alone is not a throughput test. | Pending |
| PERF-03 | Storage | Inventory NVMe/SATA controllers and run repeated read-only workloads on verified expendable media or scratch test data; compare latency, bandwidth and file hashes. No raw-disk writes or benchmarks on important data. | Pending |
| PERF-04 | Power/CPU | Compare idle/load utilization, temperatures and power measurements if reliable tools are available; record methodology and uncertainty. | Pending |
| REL-01 | USB/BT | Test ordinary keyboard/mouse, Bluetooth pairing/audio and coexistence during Wi-Fi traffic. Check controller visibility before/after. | Pending |
| REL-02 | Sustained use | Normal desktop workloads and extended network transfer/idle sessions; record duration, errors, disconnects and recoveries. | Pending |
| REL-03 | Suspend/resume | Only after stable live boots, attempt ordinary suspend/resume on a safe idle test system with a fallback; verify Wi-Fi/BT and all controller visibility. | Pending |
| REL-04 | Cross-OS | Check existing Windows Wi-Fi/BT after a normal warm reboot from the patched live session without removing AC power; do not force an unsafe boot for comparison. | Pending |
| PKG-01 | Kernel lifecycle | Separately test installation on a disposable system, boot fallback, matching modules/initramfs, package upgrades/rollback and updates; retain a working stock kernel. | Pending |
| SCOPE-01 | Narrowing & external review | Review whether a narrower platform/device match or downstream-only quirk would suffice, and seek independent hardware tests and upstream Linux PCI review. Any variants require separate safe validation. | Pending |

## 5. Non-invasive evidence collection

Begin with the [live protocol](TESTING.md). Commands below are intended
for inspection, not modification. They are examples to run only on the
test system, not automated tests. Some tools/files may be unavailable.
Record that as a limitation, never as a pass. Verify PCI addresses and
wireless interface names from the current boot.

```bash
uname -r
cat /proc/cmdline
lspci -nn
lspci -t
lspci -nnk -d 8086:272b
lspci -nn -d 1022:1483
lspci -nn -d 1022:57a3
lsusb
lsblk -o NAME,SIZE,TYPE,MODEL
sudo lspci -s 03:06.0 -vv
sudo journalctl -k -b --no-pager | grep -Ei 'Extended Tags|AER|PCIe Bus Error|IOMMU|AMD-Vi|xhci|AHCI|nvme|amdgpu|iwlwifi|Bluetooth'
iw dev wlan0 link
bluetoothctl show
```

Substitute the actual PCI address and repeat capability inspection for
each matching port. `DevCap: ExtTag+` may remain advertised while
`DevCtl: ExtTag-` indicates disabled hardware control. A log message
alone cannot establish the control state.

For isolation/security comparison (read-only):

```bash
readlink /sys/bus/pci/devices/0000:05:00.0/iommu_group
grep -H . /sys/devices/system/cpu/vulnerabilities/*
cat /sys/kernel/security/lsm
cat /sys/kernel/security/lockdown
mokutil --sb-state
```

Record effective IOMMU domain type/default mode (including translated vs.
passthrough), relevant group membership and ACS state using the boot log,
topology and capability inspection. Compare relevant kernel build options
and effective settings with the stock baseline. A missing file, absence
of logged errors or identical group labels is not a security assessment;
even identical configuration does not prove identical behavior. The
current experimental kernel is not supplied with a Secure Boot-compatible
signature; skip boot combinations that would require weakening established
protections. No DMA attack/exploit or bypass test is part of this plan.

For network benchmarking, use a trusted, permitted LAN server with
sufficient wired/server capacity (for example, iperf3 if available).
Test upload and download independently and record throughput, packet loss,
latency and workload conditions over fixed intervals. Use the same AP,
client location, frequency/width, firmware and server setup where
possible. Internet measurements may be reported separately but should not
be used as a PCIe throughput baseline.

## 6. Reporting, review and maintenance

For every test, record: test ID, date, board/BIOS, kernel source and patch
revision, config and firmware, stock/patched condition, relevant links and
security settings, method, number and duration of trials, results and
limitations. Mark each completed trial pass, fail, inconclusive or blocked;
keep planned tests pending until executed. Redact MAC addresses, BSSIDs,
SSIDs, IPs, hostnames, serial numbers, tokens, passwords and personal paths
before publishing any logs. Do not include raw network captures, or other
people's data.

A successful benchmark or matching security settings are not sufficient
to establish security or production readiness. Seek independent review
of the generic PCI configuration change, scope, firmware-initialized tag
state, and update/signing process. Publish reproducible evidence, negative
results and the remaining limitations; do not announce a security-fixed
or performance-neutral release without supporting evidence.

Reference material:
- [Linux PCI code (upstream; inspect the pinned release for exact behavior)](https://kernel.googlesource.com/pub/scm/linux/kernel/git/torvalds/linux.git/+/refs/heads/master/drivers/pci/probe.c)
- [Linux VFIO and IOMMU group documentation](https://docs.kernel.org/driver-api/vfio.html)
- [Linux kernel parameters](https://docs.kernel.org/admin-guide/kernel-parameters.html)
- [Kernel module signing](https://docs.kernel.org/admin-guide/module-signing.html)
- [Source attribution](../NOTICE.md)
