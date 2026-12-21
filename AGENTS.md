# Project guide for agents

Public reverse-engineering project for the Lenovo IdeaPad Slim 3 15ABR8 (82XM)
on Linux. Docs are in English for a public audience.

## Where to look

- `docs/state.md` — verified baseline of hardware and exposed controls, measured
  2026-12-21 on Manjaro with kernel 7.3.9 (includes EC RAM decode and UCSI).
- `docs/gaps.md` — missing or unverified controls and reconstruction leads.
- `docs/windows-drivers.md` — Lenovo Windows driver/BIOS inventory and Linux
  equivalents.
- `docs/references.md` — kernel driver/ABI, Lenovo PSREF, community reports.
- `scripts/collect-state.sh` — read-only state capture (no root).
- `scripts/ec-parse.py` — decode EC RAM fields from an `ec-dump`/`ec_sys` dump.
- `scripts/lenovo-ideapad-hw` — project-scoped root helper (installed at
  `/usr/local/sbin/lenovo-ideapad-hw`; source here; reinstall needs root).
- `gui/ideapad-controls` — GTK4/libadwaita control panel for the verified
  controls; `scripts/install-gui.sh` installs it per-user. Self-test:
  `./gui/ideapad-controls --self-test`; smoke test with
  `env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a ./gui/ideapad-controls --smoke-test`.
- `hwmon/` — read-only out-of-tree hwmon module for EC `FANS`/`CPUT`/`CPUS`;
  build with `make -C hwmon`, load with the helper's `hwmon-load`.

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
