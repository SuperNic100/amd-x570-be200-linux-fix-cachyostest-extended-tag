# Changelog

This changelog describes the initial investigation and repository snapshot.
It does not imply an upstream release.

## Unreleased — initial public-ready snapshot (2027-01-01)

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
  chroot file handoff. Real corrected remaster and physical desktop validation
  remain pending; no binary distribution or installed kernel claimed.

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
