# Contributing

Useful contributions include sanitized before/after logs, independently
reproduced device IDs and topologies, test results on other boards, review
of the patch scope, and reproducible build fixes.

- Follow [the live testing protocol](docs/TESTING.md).
- Distinguish physical hardware tests, VM boot tests, source checks and
  speculation. Don't mark tests as passed without evidence.
- Do not recommend PCI rescans, live bridge resets or risky firmware
  modifications; prior experiments caused loss of multiple controllers.
- Keep changes narrowly scoped. V2 matches all instances of the two AMD
  device IDs, so further narrowing and performance review are welcome.
- Preserve upstream license notices, patch provenance and credit.
- Do not commit binary distributions, full logs, firmware, private
  credentials, network identifiers or personal hardware serials.
- Do not add Signed-off-by or Tested-by attribution without the named
  contributor's explicit approval.
- Run the local checks: `python3 -m unittest discover -s tests -v`.

An upstream submission should be a focused patch series or report based
on actual controlled tests; maintainers should review whether both
device IDs and the chosen scope are appropriate.
