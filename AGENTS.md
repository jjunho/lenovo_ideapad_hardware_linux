# Project guide for agents

Public reverse-engineering project for the Lenovo IdeaPad Slim 3 15ABR8 (82XM)
on Linux. Docs are in English for a public audience.

## Where to look

- `docs/state.md` — verified baseline of hardware and exposed controls, measured
  2026-12-21 on Manjaro with kernel 7.3.9.
- `docs/gaps.md` — missing or unverified controls and reconstruction leads.
- `docs/references.md` — kernel driver/ABI, Lenovo PSREF, sibling-model notes.
- `scripts/collect-state.sh` — read-only state capture.

## Rules

- Keep verified facts, inferences and open questions distinct; name the command
  or file that proves each claim.
- Raw captures go to `dados/` (gitignored). Before committing, remove serial
  numbers, MAC addresses, SSIDs, account data and any ACPI table containing
  MSDM (the Windows product key). Commit only the excerpt needed as evidence.
- Sysfs or ACPI writes need a restore point (record the previous value and the
  exact write command) and prior authorization.
- Suspend testing is hazardous on the IdeaPad 15/16ABR8 family (firmware bug
  breaks keyboard and lid switch after s2idle). Ask before triggering suspend.
- Public docs and scripts stay generic: model numbers and component IDs, not
  the maintainer's hostname, accounts or network.

## Commits

- Keep history atomic: one coherent change per commit, with a Conventional
  Commits subject in English (`docs:`, `feat:`, `fix:`, `chore:`).
