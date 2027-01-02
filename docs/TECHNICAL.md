# Technical explanation

## Scope

On the observed Crosshair VIII Dark Hero + Ryzen 7 5800X + Intel BE200
combination, the missing Wi-Fi function was a PCIe enumeration problem before
driver probe. The diagnostic results support an Extended Tags-related
compatibility workaround, not a proven voltage, firmware, silicon, or
electrical root cause.

## PCI enumeration and tags

During enumeration, system software reads PCI configuration registers to
discover vendor/device identifiers and capabilities. Linux cannot bind
`iwlwifi` to `8086:272b` if the device never appears in its PCI device tree.
Kernels that do not enumerate the PCI endpoint may nevertheless see the
adapter's physically separate USB Bluetooth function `8087:0036`.

PCI Express Transaction Layer Packets (TLPs) use tags to correlate requests
that require completions with their responses. Conventional 5-bit tags permit
32 identifier values; 8-bit Extended Tags permit 256, subject to requester,
completer and path constraints. Enabling tags is a capability/Device Control
configuration choice, independent of PCIe lane count or negotiated speed.
More tags can permit increased outstanding-request concurrency.

The bit affecting a switch port's own requester behavior is not generally
supposed to change forwarding of other devices' transactions. Thus the
relevant erratum/interoperability mechanism is unconfirmed. Disabling the
feature is an empirical workaround rather than a proof that an observed
completion was mis-tagged.

Reference: [PCI Express Base Specification 6.0, Table 2-11 (public academic
copy)](https://courses.cs.washington.edu/courses/cse470/26sp/readings/PCI%20Express%20Base%20Specification%20Revision%206.0.pdf#page=155).
The [original B450 report](https://lore-kernel.gnuweeb.org/linux-wireless/CAHhTD-K3_DABnPULRH4dM_EvGRDdgTCpG1BHQeStkpHr3UQOFA%40mail.gmail.com/)
reported a configuration-space response of `0xffffffff` despite an active
link. That specific response is documented for the B450 report, not claimed
as an independently captured BE200 config read on this X570 board.

## Observed PCI topology

```text
00:01.2  1022:1483  AMD GPP root port            (V1, V2)
  02:00.0  1022:57ad  X570 upstream switch       (unchanged)
    03:06.0  1022:57a3  X570 downstream bridge   (V2)
      05:00.0  8086:272b  Intel BE200 Wi-Fi
    03:08.0  X570 downstream bridge
      AMD xHCI USB controllers
        BE200 USB Bluetooth 8087:0036
    other downstream bridges
      SATA/AHCI and additional chipset devices
```

Addresses are examples from one boot and can change with enabled controllers.
The stable vendor/device IDs, not bus addresses, are used for the fixup.

## Code changes

The patch is derived from Bjorn Helgaas' experimental 1483 fix. It has two
parts:

1. In `arch/x86/pci/fixup.c`, an EARLY PCI fixup clears
   `PCI_EXP_DEVCAP_EXT_TAG` in the cached `pdev->devcap` for matching AMD
   PCI functions. V2 adds a second declaration for 0x57a3.
2. In `drivers/pci/probe.c`, the Extended Tags configuration routine consults
   `dev->devcap` instead of re-reading the original capability directly from
   hardware. This lets the cached capability quirk take effect.

The change prevents enabling Extended Tags on matched functions in this
configuration path. It is not a general control-register write to force
already-on Extended Tags off and should not be used as a runtime toggler.
The observed V2 diagnostic showed ExtTag disabled in Device Control on the
root and affected downstream bridge, whereas the upstream switch still had
ExtTag enabled.

### Configuration correctness questions

In the tested source, the new cached-capability check returns before reading
Device Control and before the stock `host->no_ext_tags` branch. Consequently,
a matching function whose firmware already enabled Extended Tags may retain
that control state; the patch can also bypass the stock branch that would
otherwise clear the control bit on that function when the host policy
requires it. This is a source-level review finding, not an observed failure
or proven vulnerability. The early fixup log proves the cached mask ran, not
that the hardware control bit was cleared.

Read-only inspection of `lspci -vv` can distinguish the advertised hardware
capability (DevCap ExtTag) from the actual enable bit (DevCtl ExtTag). Boot,
warm reboot and resume behavior need review before asserting that the
workaround consistently disables the feature across firmware states.

## Failure patterns

- Older kernels failed to complete boot with the BE200 installed; later
  CachyOS kernels reached a desktop but did not discover Wi-Fi.
- Firmware files and driver aliases were present in stock CachyOS.
- Keeping the suspected downstream bridge at D0 with port PM disabled did
  not cause the Wi-Fi endpoint to enumerate.
- Bus rescan attempts caused xHCI disconnects, AHCI controller loss and
  later failures. These suggest shared chipset involvement; exact causality
  remains unproven. Do not repeat invasive rescans to collect evidence.
- V1 (1483 only) did not expose the BE200 on this X570 test. V2 (1483 +
  57a3) did; driver/firmware initialization and scanning then worked.
  A downstream-only test and controlled repeat trials are still needed if a
  narrower workaround is pursued.

## Tradeoffs and follow-up

The patch affects every matching root/downstream bridge, including ports
not necessarily related to Wi-Fi. Fewer available outstanding tags on some
requesters could affect performance. It does not impose lower PCIe link
speed or disable Wi-Fi 7. The exact performance cost has not been measured.

The full patched desktop has now booted, associated with Wi-Fi, exchanged
traffic and connected Bluetooth devices on one system. This demonstrates
functionality, not comparative performance, long-term stability, or safety.

## Security and privacy assessment — pending

Extended Tags identify outstanding PCIe requests and completions. They are
not encryption, authentication or DMA-access permissions. This patch does
not intentionally modify IOMMU mappings/policies, ACS controls, Wi-Fi
authentication or encryption, kernel mitigations, or application privacy
settings. However, the effective security and privacy impact is **unknown**.
The broad quirk and altered generic configuration path warrant review of
isolation, error recovery, resume, data integrity, and the custom kernel's
build/signing/update chain. No security audit or proof of unchanged isolation
has been completed.

The [validation plan](VALIDATION-PLAN.md) records planned tests, safety
limits, baseline constraints, and open code-review questions. Independent
review and reproducible results are needed before broad recommendations.
Where safely feasible, a downstream-only or more narrowly scoped variant
could establish which ports actually require the workaround; neither has
been validated yet.
