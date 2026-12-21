# References

Consulted on 2026-12-21.

## Kernel support

- `ideapad-laptop.c`:
  https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/plain/drivers/platform/x86/lenovo/ideapad-laptop.c
  Used for the sysfs attributes (`camera_power`, `conservation_mode`
  deprecated, `fan_mode`, `fn_lock`, `touchpad`, `usb_charging`), HALS/SALS/
  GBMD/SBMC/DYTC/EC paths, keymap and Fn+Q WMI handling.
- ABI documentation:
  https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/plain/Documentation/ABI/testing/sysfs-platform-ideapad-laptop
  Documents `fan_mode` values (`0` Super Silent, `1` Standard, `2` Dust
  Cleaning, `4` Efficient Thermal Dissipation), `fn_lock`, `camera_power`,
  `touchpad`, `usb_charging`.
- `ucsi_acpi.c` and `ucsi.c`:
  https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/plain/drivers/usb/typec/ucsi/ucsi_acpi.c
  https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/plain/drivers/usb/typec/ucsi/ucsi.c
  `ucsi_acpi` uses `_DSM` UUID `6f8398c2-7ca4-11e4-ad36-631042b5008f`;
  `-ECOMM` is `UCSI_ERROR_CC_COMMUNICATION_ERR` mapped by `ucsi_read_error()`.
- Realtek ALC269 quirk for `17aa:3862` ("Lenovo IdeaPad Slim 3 15ABR8"):
  https://github.com/torvalds/linux/blob/master/sound/hda/codecs/realtek/alc269.c
  (`ALC269_FIXUP_LIMIT_INT_MIC_BOOST`).
- Touchscreen wake-GPIO quirk for 82XM (commit `8d37f20173a2`,
  "gpiolib: acpi: Add quirk for Lenovo IdeaPad Slim 3 15ABR8"):
  https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=8d37f20173a2760718bb02b58bafc5a7cac93d67

Local ACPI tables were dumped with the project helper (`read-table`) and
disassembled with `iasl` (acpica 20260930); DSDT, SSDT1 `UsbCTabl` and the
other SSDTs are in `dados/acpi/` (gitignored).

## Device specifications and vendor files

- Lenovo PSREF PDF:
  https://psref.lenovo.com/syspool/Sys/PDF/IdeaPad/IdeaPad_Slim_3_15ABR8/IdeaPad_Slim_3_15ABR8_Spec.pdf
- Lenovo support driver pages (HTTP 403 from the test network; titles/IDs read
  via search snippets, see `docs/windows-drivers.md`):
  https://pcsupport.lenovo.com/us/en/products/laptops-and-netbooks/ideapad-s-series-netbooks/slim-3-15abr8/82xm/downloads/driver-list
- BIOS packages and release notes (direct, verified 200):
  https://download.lenovo.com/consumer/mobiles/kycn43ww.exe
  https://download.lenovo.com/consumer/mobiles/kycn43ww.txt
  https://download.lenovo.com/consumer/mobiles/kycn41ww.exe
  https://download.lenovo.com/consumer/mobiles/kycn41ww.txt
  https://download.lenovo.com/consumer/mobiles/kycn32ww.txt
  https://download.lenovo.com/consumer/mobiles/kycn31ww.txt

## Community notes and reports

- ArchWiki, sibling model IdeaPad Slim 3 16ABR8:
  https://wiki.archlinux.org/title/Lenovo_IdeaPad_Slim_3_16ABR8
- "Running Linux on an AMD Zen3-based Lenovo IdeaPad Slim 3" (2026-06-03):
  https://blog.gibson.sh/2026/06/03/ideapad-linux/
  s2idle keyboard/lid bug, `i8042.nopnp`, `amd_pmc` suspend delay, ACPI SNTM
  `AE_NOT_FOUND`.
- linux-hardware.org probe of another 82XM unit:
  https://linux-hardware.org/?probe=5c59d4f135 (MediaTek Wi-Fi, Goodix
  fingerprint, O2 Micro card reader variant).
- linuxhw/DMI and linuxhw/ACPI dumps for 82XM (BIOS versions KYCN24–32):
  https://github.com/linuxhw/DMI/tree/master/Notebook/Lenovo/IdeaPad/IdeaPad%20Slim%203%2015ABR8%2082XM
  https://github.com/linuxhw/ACPI/tree/master/Notebook/Lenovo/IdeaPad/IdeaPad%20Slim%203%2015ABR8%2082XM
- `DanielGibson/amd_pmc-ideapad#5` — 7.3.x lid-suspend keyboard regression on
  15ABR8 with BIOS KYCN43WW:
  https://github.com/DanielGibson/amd_pmc-ideapad/issues/5
- `ROCm/amd-debug-tools#77` — s2idle report on 15ABR8, BIOS KYCN41WW / EC 1.33,
  spurious wake via touchscreen GPIO (fixed by mainline commit above):
  https://github.com/ROCm/amd-debug-tools/issues/77
- `shuhaowu/linux-thinkpad-speaker-improvements#20` — request for 15ABR8 Dolby
  speaker tuning:
  https://github.com/shuhaowu/linux-thinkpad-speaker-improvements/issues/20
- `omacom/omarchy#22339` — ACPI AC-adapter missing change uevents on kernel
  7.3.x affecting UPower: https://github.com/omacom/omarchy/issues/22339
- GitHub issues search on 82XM/15ABR8 also surfaced `0xless/battmngr#1` and
  `linux-hardware` DMI/ACPI dumps; the touchscreen quirk commit above came from
  kernel git log search.
