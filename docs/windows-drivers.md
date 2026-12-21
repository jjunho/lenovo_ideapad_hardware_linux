# Lenovo Windows drivers and their Linux counterparts

Inventory for the IdeaPad Slim 3 15ABR8 (82XM) family. The Lenovo support pages
(`support.lenovo.com/us/en/downloads/ds…`) return HTTP 403 from the test
network; titles, document IDs and versions below were read from search-engine
snippets of those official pages and from third-party driver indexes on
2026-12-21. Verify in a browser before relying on an exact version. BIOS
packages were verified directly on `download.lenovo.com`.

| Lenovo package (document ID / version) | Linux counterpart | Status on 82XM |
|---|---|---|
| BIOS Update (`ds560742`, package `kycn43ww.exe`) | `fwupd` / manual vendor capsule | Latest package is KYCN43WW (2026-10-23); test unit has KYCN31WW (2024-03-18), EC 1.31. Not flashed. Release notes list EC "Add ITE PD support" in KYCN32WW and Fn-key/fan-table changes later. |
| AMD Chipset Driver (`ds560660`) | in-kernel AMD drivers | No user-space equivalent needed |
| AMD Power Processor Driver (`ds560653`) | `amd_pstate`, `amd_pmf` | Works; power-profiles-daemon uses `amd_pstate` + `platform_profile` |
| VGA Driver (`ds560652`, v31.0.21024.14002) | `amdgpu` | Works (`1002:15e7`) |
| Realtek Audio Driver (`ds560658`) | `snd_hda_codec_realtek` | Works; upstream quirk `ALC269_FIXUP_LIMIT_INT_MIC_BOOST` for `17aa:3862`. Dolby/speaker tuning missing |
| WLAN Driver — Realtek, MediaTek (`ds560656`) | `rtw89` / `mt7921e` | Works; RTL8852BE needs `disable_aspm_l1=y disable_aspm_l1ss=y` here |
| Bluetooth Driver — Realtek, MediaTek (`ds560657`) | `btrtl`/`btusb`, `btmtk` | Works (Realtek `0bda:4853`) |
| Camera Driver — Realtek, Sunplus, Sonix (`ds560659`) | `uvcvideo` | Works (Chicony `04f2:b7ba` on test unit) |
| FingerPrinter Driver — Goodix, ELAN, FPC (`DS560654`) | `libfprint` / TOD drivers | Hardware absent on test unit; optional SKU |
| Lenovo Energy Management (`ds560722`) | `ideapad_laptop` (`charge_types`, `camera_power`, `fn_lock`, `usb_charging`), UPower/GNOME | Verified; rapid charge and conservation modes exposed; GNOME Battery Charging UI present via UPower |
| Intelligent Thermal Solution (ITS) Driver (`DS560650`) | `ideapad_laptop` DYTC + `platform_profile`, power-profiles-daemon | Power modes work; fan telemetry only via EC RAM (`FANS`), `fan_mode` legacy is stuck at `0x85` |
| Lenovo Smart Appearance Driver (`ds560723`) | — | Windows camera-effects package; no Linux equivalent (not a hardware control) |
| Lenovo System Update (v5.08.03.59) | `fwupd` + distro package manager | No Lenovo BIOS updates via fwupd here |
| Lenovo Diagnostics (v1.7.3) | `lm_sensors`, `smartctl`, vendor self-tests | No direct port needed |
| Lenovo Aware (v2.0.75) | — | Windows-only presence/attention utility; no Linux equivalent |
| Card reader (Genesys GL9750) | `sdhci`, `mmc` | Works out of the box (`mmc0`) |

## BIOS package notes

Direct downloads (verified 2026-12-21):

- `https://download.lenovo.com/consumer/mobiles/kycn43ww.exe` (and `.txt`) —
  KYCN43WW, 2026-10-23: security CVE fixes; EC removes debug code and tunes the
  fan table during Modern Standby.
- `https://download.lenovo.com/consumer/mobiles/kycn41ww.exe` (and `.txt`) —
  KYCN41WW, 2026-02-03: WHQL, Lenovo CA cert, DBX signatures; EC fixes Fn key
  combinations.
- `https://download.lenovo.com/consumer/mobiles/kycn32ww.exe` (and `.txt`) —
  KYCN32WW, 2024-04-26: setup fixes, security; EC "Add ITE PD support follow
  LNV requirement".
- `https://download.lenovo.com/consumer/mobiles/kycn31ww.exe` (and `.txt`) —
  KYCN31WW, 2024-03-19: "Fix UCSI PPM Reset issue"; this is the installed
  version.

The packages are Windows PE self-extractors (`7z`-listable) containing
`LenovoBiosUpdateTool` and `Rfs/Fw/IdeaPad/bios.cap` (UEFI capsule). Applying
one from Linux is untested and was not attempted; a failed flash is not
recoverable without a hardware programmer, so keep BIOS updates supervised and
on AC power.

## Not found yet

- Lenovo Vantage / PC Manager itself (Microsoft Store package).
- Dedicated card-reader driver page on Lenovo (optional component; in-kernel
  works).
- Lenovo Hotkey / power-management driver pages (the ACPI/WMI interfaces are
  implemented by `ideapad-laptop`, `ideapad_wmi` and
  `lenovo_wmi_hotkey_utilities`).
