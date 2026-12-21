# References

Consulted on 2026-12-21.

## Kernel support

- `ideapad-laptop.c` (upstream `master`; running kernel is 7.3.9-1-MANJARO):
  https://raw.githubusercontent.com/torvalds/linux/master/drivers/platform/x86/lenovo/ideapad-laptop.c
  Used to interpret the sysfs attributes: `camera_power`, `conservation_mode`
  (now deprecated in favour of `charge_types`), `fan_mode`, `fn_lock`,
  `touchpad`, `usb_charging`; the HALS/SALS/GBMD/SBMC/DYTC/EC paths; the
  `keymap` and the Fn+Q (`0x3d`) WMI handling.
- ABI documentation:
  https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/plain/Documentation/ABI/testing/sysfs-platform-ideapad-laptop
  Documents `fan_mode` values (`0` Super Silent, `1` Standard, `2` Dust
  Cleaning, `4` Efficient Thermal Dissipation), `fn_lock`, `camera_power`,
  `touchpad`, `usb_charging`.
- Running kernel source tree locally only has headers/Kconfig (no driver `.c`),
  so code claims above come from upstream `master`; runtime values and dmesg
  come from the tested machine.

## Device specifications

- Lenovo PSREF PDF for IdeaPad Slim 3 15ABR8:
  https://psref.lenovo.com/syspool/Sys/PDF/IdeaPad/IdeaPad_Slim_3_15ABR8/IdeaPad_Slim_3_15ABR8_Spec.pdf
  Lists CPU options (incl. Ryzen 5 7530U), soldered RAM, M.2 2242 SSD, 47 Wh
  battery with Rapid Charge Boost, optional keyboard backlight, optional
  fingerprint reader, USB-C 3.2 Gen 1 with USB PD 45–65 W and DP 1.2, HDMI 1.4,
  2x USB 3.2 Gen 1, SD card reader, ALC-class HD audio with Dolby Audio, and
  the "No preload operating system" option.
- Lenovo driver list page (HTTP 403 from this network on 2026-12-21):
  https://pcsupport.lenovo.com/us/en/products/laptops-and-netbooks/ideapad-s-series-netbooks/slim-3-15abr8/82xm/82xm0088rk/downloads/driver-list

## Community notes

- ArchWiki, sibling model IdeaPad Slim 3 16ABR8:
  https://wiki.archlinux.org/title/Lenovo_IdeaPad_Slim_3_16ABR8
  Battery Conservation/Rapid Charge, DYTC performance modes, the
  `allow_v4_dytc=1` parameter, Realtek Wi-Fi ASPM parameters, and
  `rtw89bt-dkms-git` + `iommu=pt` for Bluetooth.
- "Running Linux on an AMD Zen3-based Lenovo IdeaPad Slim 3" (2026-06-03):
  https://blog.gibson.sh/2026/06/03/ideapad-linux/
  Firmware bug on 16ABR8: keyboard and lid switch stop working after s2idle;
  `i8042.nopnp`, an `amd_pmc` suspend-delay patch, and the ACPI `AE_NOT_FOUND`
  `\_SB.PC00.LPCB.EC0.SNTM` stub.
- linux-hardware.org probe of another 82XM unit:
  https://linux-hardware.org/?probe=5c59d4f135
  Shows a variant with MediaTek MT7921 Wi-Fi, Goodix fingerprint reader, O2
  Micro card reader, Foxconn/MediaTek Bluetooth and OpenMandriva; the tested
  machine here instead has Realtek RTL8852BE, Genesys GL9750 and no visible
  fingerprint reader.
