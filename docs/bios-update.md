# BIOS / EC update notes (supervised, not flashed)

The test unit runs **BIOS KYCN31WW (2024-03-18), EC 1.31**. Lenovo publishes
newer packages for the IdeaPad Slim 3 15ABR8 (82XM) family. No update was
applied from Linux: the package is a Windows PE self-extractor and a failed
flash cannot be recovered in software. Treat this as a supervised operation on
AC power, with a recovery plan.

## Available packages

Direct Lenovo CDN downloads (verified HTTP 200 on 2026-12-21):

| Package | Date | Notes from Lenovo release notes |
|---|---|---|
| [`kycn31ww.exe`](https://download.lenovo.com/consumer/mobiles/kycn31ww.exe) | 2024-03-19 | Installed version. "Fix UCSI PPM Reset issue"; EC modified. |
| [`kycn32ww.exe`](https://download.lenovo.com/consumer/mobiles/kycn32ww.exe) | 2024-04-26 | Setup fix + AMD/security CVEs; EC: "Add ITE PD support follow LNV requirement". |
| [`kycn41ww.exe`](https://download.lenovo.com/consumer/mobiles/kycn41ww.exe) | 2026-02-03 | WHQL, Lenovo CA cert, DBX signatures; EC fixes Fn key combinations. |
| [`kycn43ww.exe`](https://download.lenovo.com/consumer/mobiles/kycn43ww.exe) | 2026-10-23 | Security CVEs; EC removes debug code and tunes the fan table in Modern Standby. |

Each `.exe` has a matching `.txt` release note at the same URL (replace `.exe`
with `.txt`). The installed BIOS is older than the EC "ITE PD support" change,
which is the main lead for the UCSI / USB-C PD failure documented in
[`gaps.md`](gaps.md).

## Package inspection (KYCN43WW)

- File: `kycn43ww.exe`, 15,781,720 bytes
- SHA-256: `e0c26feb7f331f1a8429bab0111ce87a1e4d3f608a4deceeb1d5cd07ada129bc`
- Contents (listed/extracted with `7z`):
  - `LenovoBiosUpdateTool/` — .NET Windows updater (`LenovoBiosUpdateTool.exe`,
    `WinFlash64.exe`, `WinCapsuleVer.exe`, etc.)
  - `LenovoBiosUpdateTool/Rfs/Fw/IdeaPad/bios.cap` — 17,711,184 bytes,
    SHA-256 `b1cfc9f223be27ce379d01565826d676a18781cb1f0e295ee2c5f9527fdbffed`
    - UEFI capsule header: GUID `26f84a5a-3ca7-8c46-1293-40c061fc41d6`,
      header size 80, flags `0x10000` (persist across reset), image size
      17,711,184
    - Strings identify a Phoenix BIOS build (`s380abr`), Phoenix capsule
      partition, Lenovo certificate, and `ERR_EC_OPERATION_FAILED` (flasher
      error text).
- The kernel has `CONFIG_EFI_CAPSULE_LOADER=m` but it is not loaded; no
  Lenovo capsule variable was found under `/sys/firmware/efi/efivars/`, and
  `fwupd` offers no update for this machine. Applying the capsule from Linux
  is **untested**.

## Safe approach

1. Confirm the SKU and current version (`/sys/class/dmi/id/bios_version`,
   `/sys/class/dmi/id/ec_firmware_release`) and read the matching `.txt` first.
2. Run only on AC power and with a recovery plan (another way to recover the
   firmware, or acceptance of the risk).
3. Preferred vendor path is the Windows updater (or Windows-to-Go) because it
   is what Lenovo ships. A Linux capsule path would need a supervised test and
   must not be run unattended.
4. After any update, re-check `ucsi_acpi` boot logs, `/sys/class/typec/`,
   `/sys/class/dmi/id/bios_version` and `ec_firmware_release`.
