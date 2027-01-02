# Changelog

This changelog describes the initial investigation and repository snapshot.
It does not imply an upstream release.

## Unreleased — planned security, performance and regression validation (2027-01-01)

- Explicitly mark cybersecurity, privacy and comparative performance impact
  as unknown; no formal audit or controlled benchmark has been completed.
- Add a staged validation plan covering actual tag control state, effective
  isolation, firmware/boot-state edge cases, network performance, GPU and
  storage regressions, controller reliability, and kernel update safety.
- Distinguish the successful native live session from planned tests and
  define matched comparison, sanitized reporting and stop criteria.
- Document the limitations of the cached-capability mask and the potential
  effects on unrelated matching ports. No kernel, firmware, patch, build
  script or package changes; no new hardware results claimed.

## Unreleased — successful native live desktop test (2027-01-01)

- Corrected remaster completed on Arch WSL2, producing a full bootable desktop
  ISO with kernel release `7.3.5-2.1-cachyos-be200`.
- The physical ASUS X570 system booted the patched live desktop, detected the
  BE200 at `05:00.0`, bound iwlwifi, and connected to a Wi-Fi 7 network.
- Reported MLO links at 5240 and 6055 MHz, 320 MHz TX channel width,
  2305.6 Mbit/s PHY rate and -40 dBm signal.
- Internet ICMP test returned 10/10 responses (0% loss); interface counters
  showed 2.85 GB RX and 0.98 GB TX.
- Bluetooth initialization and device connections succeeded (owner report).
- Early fixups logged for seven matching ports, including `03:06.0`; prior
  xHCI/AHCI failure signatures not shown in the filtered log.
- Update documented status, preserving the experimental classification.
  Cold/warm repeatability, cross-OS recovery, regression testing and persistent
  installation have not yet been verified. No binary release is claimed.

## Initial repository snapshot (2027-01-01)

- Preserve the tested V2 kernel source patch and its original provenance.
- Add the exact CachyOS 261123 kernel configuration and checksum-pinned
  recipe, plus separate full ISO build/remaster scripts.
- Include sanitized hardware observations, a live validation procedure,
  source/layout verification records and local automated checks.
- Root-only vs root-plus-downstream behavior on one X570 board is documented.
- Full patched kernel package 7.3.5-2.1 compiled successfully on Arch WSL2.
- First ISO remaster extracted and verified the original root filesystem, then
  failed when the local package could not be read within the chroot.
- Correct the remaster script to pass package and initramfs through persistent
  /var/tmp staging paths instead of /tmp. Validate Bash syntax and simulated
  chroot file handoff. Corrected remaster and physical desktop validation
  were still pending at that initial snapshot (see the newer entry above).

## Diagnostic V2 (2027-01-01)

- Extend V1 EARLY PCI fixup to AMD device ID 1022:57a3.
- Minimal diagnostic kernel boots and reports Intel BE200 8086:272b;
  iwlwifi loads firmware, wlan0 appears and wireless scanning returns
  nearby networks on the reported X570 system.
- Root and downstream bridge Device Control Extended Tag state reported
  disabled; upstream switch left unchanged.
- Full networking, cold/warm repeatability and performance untested.

## Diagnostic V1 (2026-12-29)

- Reproduce Bjorn Helgaas' experimental AMD root-port 1022:1483 workaround
  against CachyOS 7.3.8-1.
- Minimal diagnostic image boots on reported X570; BE200 not detected.
