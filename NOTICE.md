# Attribution and source notices

This project is an independent, experimental X570/BE200 investigation.
It is not an official Linux kernel, AMD, Intel, ASUS or CachyOS project.

## Upstream investigation

- **Davide Antonica** — initial B450 report, targeted Extended Tags
  investigation and testing:
  [Intel BE200 not enumerated behind AMD 400 series chipset when Extended Tags are enabled](https://lore-kernel.gnuweeb.org/linux-wireless/CAHhTD-K3_DABnPULRH4dM_EvGRDdgTCpG1BHQeStkpHr3UQOFA%40mail.gmail.com/),
  2026-12-11.
- **Bjorn Helgaas** — original experimental root-port (1022:1483)
  kernel quirk proposed in the [Linux PCI mailing-list reply](https://lore.kernel.org/linux-pci/20261211214652.GA2058815@bhelgaas/),
  2026-12-11. The original reproduction is preserved under
  [patches/](patches/).
- [Follow-up report](https://lore-kernel.gnuweeb.org/linux-wireless/CAHhTD-K05BDxrRD6OdRY0wyXU3rgTX9-0uQbv1A4hBN0us1GPA%40mail.gmail.com/)
  documents the B450 test where the root-port-only workaround was sufficient.
- **X570 project maintainer/system owner** — real physical hardware
  testing and reporting, including the V1 and V2 boot and scan experiments.
  No name/email, sign-off or Tested-by trailer is assigned on their behalf.
- **ChatGPT/Codex** — assisted with log/driver analysis, research, the
  57a3 extension, build automation, diagnostic image preparation and
  documentation. The physical tests were not carried out by the AI.

## Build inputs

- [Original CachyOS 261123 Desktop ISO](https://iso.cachyos.org/desktop/261123/cachyos-desktop-linux-261123.iso)
- [CachyOS Linux release cachyos-7.3.5-2](https://github.com/CachyOS/linux/releases/tag/cachyos-7.3.5-2)
- [Pinned upstream packaging recipe](https://github.com/CachyOS/linux-cachyos/blob/6c4d2ba46a5ed60c88c7d49c77b0fd1c500c2df5/linux-cachyos/PKGBUILD)
  — source tarball digest provenance. The full upstream packaging file
  is not redistributed in this repo.
- [CachyOS Linux source repository](https://github.com/CachyOS/linux)
- [Linux kernel licensing rules](https://www.kernel.org/doc/html/latest/process/license-rules.html)

The `iso.config` is the configuration extracted from the verified original
ISO's shipped kernel. The V2 patch's original provenance header and checksums
are preserved. Source files modified by the patch retain their original
licensing; the Linux kernel as a whole is under GPL-2.0-only with its
applicable syscall exception.

The repository's new project-authored scripts, documentation and patch
contributions are offered under GPL-2.0-only; see [LICENSE](LICENSE).
Other upstream materials retain their original notices and terms.
No upstream firmware or precompiled kernel or ISO binaries are published.
Before redistributing any built binary image, separately review and meet
the applicable source and redistribution obligations for the entire image.
