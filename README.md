# Lenovo IdeaPad Slim 3 15ABR8 (82XM) on Linux

Notes and tools for getting the hardware controls back on a Lenovo IdeaPad Slim
3 15ABR8 (machine type **82XM**) running Linux, and for documenting what the
vendor provides on Windows that Linux still lacks.

The machine used for the baseline shipped without Windows, so vendor utilities
were never available here. The goal is to compare the vendor's Windows
software/driver stack with the in-kernel support and reconstruct whatever is
missing — through the existing kernel interfaces, ACPI/WMI analysis or a small
userspace helper.

**Status (2026-12-21):** initial baseline documented; no system changes applied
yet. Most hardware works out of the box with a stock Manjaro/GNOME install. The
known gaps are USB-C PD/Type-C control (failed UCSI PPM init), fan telemetry
and mode semantics, touchpad EC toggle, a few controls that only exist in sysfs,
and vendor firmware/driver discovery.

## Tested configuration

| | |
|---|---|
| Model | Lenovo IdeaPad Slim 3 15ABR8, type 82XM, board LNVNB161216 |
| BIOS / EC | KYCN31WW (03/18/2024) / EC 1.31 |
| OS | Manjaro Linux rolling, kernel 7.3.9-1-MANJARO, GNOME Shell 51.2; Wi-Fi needed `disable_aspm_l1=y disable_aspm_l1ss=y` |
| CPU / GPU | AMD Ryzen 5 7530U, Radeon Graphics (Barcelo, `1002:15e7`) |
| RAM / storage | 14 GiB visible / Solidigm P41 Plus 1 TB NVMe (`025e:f1ab`) |
| Wi-Fi / Bluetooth | Realtek RTL8852BE `10ec:b852` (`rtw89`) / Realtek `0bda:4853` |
| Camera / card reader | Chicony `04f2:b7ba` (`uvcvideo`) / Genesys GL9750 `17a0:9750` |
| Touchpad / audio | ELAN `04F3:32B9` I2C HID / ALC257 HDA + HDMI audio |
| Battery | Sunwoda L22D3PF2, 47 Wh design |

Some 82XM units ship with different Wi-Fi (MediaTek MT7921), fingerprint
(Goodix) or card reader (O2 Micro) parts, and keyboard backlight/fingerprint
are optional SKU features. See `docs/references.md`.

## Control status at a glance

| Feature | Interface on Linux | Status |
|---|---|---|
| Power profiles (low-power / balanced / performance) | `platform_profile` via DYTC v4; power-profiles-daemon + GNOME | **Works** with `ideapad_laptop.allow_v4_dytc=1` |
| Battery charging mode (Fast / Standard / Long_Life) | `/sys/class/power_supply/BAT0/charge_types`; UPower + GNOME Settings (Battery Charging) | **Exposed**; UPower reports support. Not toggled in baseline. `conservation_mode` is deprecated |
| Fn Lock | `VPC2004:00/fn_lock` + `platform::fnlock` LED | **Exposed** (`fn_lock=1`); toggle not exercised |
| Camera power | `VPC2004:00/camera_power` | **Exposed** (`camera_power=1`); write not exercised |
| Always-on USB charging | `VPC2004:00/usb_charging` | **Exposed** (`usb_charging=1`); write not exercised |
| Fn hotkeys, Fn+Q profile cycle | `ideapad_wmi` + `lenovo_wmi_hotkey_utilities` | **Driver bound**; individual keys not exercised |
| Wi-Fi, Bluetooth, audio, webcam, card reader, touchpad | in-kernel drivers | **Bound/enumerated**; Wi-Fi connected during baseline |
| Screen brightness | `amdgpu_bl1` backlight | **Exposed**; valid range, not toggled in baseline |
| Touchpad EC toggle | `touchpad_ctrl_via_ec=1` module param adds `touchpad` attr | **Unverified** (hidden by default) |
| Fan mode / fan RPM | `VPC2004:00/fan_mode`; no hwmon fan sensor | **Anomalous**: reads `133` (ABI expects 0/1/2/4); RPM missing |
| USB-C PD / Type-C roles / DP alt-mode | UCSI (`USBC000:00`) | **Missing**: PPM init fails `-ECOMM`; no `typec` class devices |
| Keyboard backlight | `platform::kbd_backlight` LED if supported | **Not available** on this unit (EC has no support; likely non-backlit SKU) |
| Fingerprint reader | libfprint | **Not present** on this unit (optional SKU) |
| BIOS settings | `thinklmi` firmware attributes (root-only) | **Present but unused**; values not read yet |
| BIOS / firmware updates | fwupd | **Unverified**: no updates offered; vendor delivery path not reached |
| Lenovo Vantage / PC Manager equivalents | — | **No single app**; most knobs exist in sysfs, vendor driver list not retrieved yet |

## Repository layout

- [`docs/state.md`](docs/state.md) — verified baseline: hardware IDs, kernel
  command line, sysfs values, LEDs, WMI devices, firmware state, boot messages.
- [`docs/gaps.md`](docs/gaps.md) — each missing/unverified control, the evidence
  and the reconstruction leads.
- [`docs/references.md`](docs/references.md) — kernel driver and ABI, Lenovo
  PSREF, sibling-model reports and vendor pages (including access problems).
- [`scripts/collect-state.sh`](scripts/collect-state.sh) — read-only capture of
  the same fields on another machine.

## Collecting state

```sh
scripts/collect-state.sh > dados/coleta-$(date +%F).txt
```

The script only reads files and runs read-only commands; no root required. Its
output contains machine identifiers (serial numbers, MACs), and `dados/` is
gitignored. Redact those fields before attaching a report to an issue.

## Contributing

Reports from other 82XM / 15ABR8 units are useful, especially:

- the component variants listed above;
- `lsusb`, `lspci -nn`, `dmesg | grep -iE 'ideapad|ucsi|typec'`;
- whether `USB-C` charging/DisplayPort works and whether `dmesg` also shows
  `ucsi_acpi USBC000:00: error -ECOMM: PPM init failed`;
- the value of `VPC2004:00/fan_mode` (and what it does when written);
- whether a keyboard backlight exists on the unit.

Open an issue with the relevant excerpt (serial numbers removed).

## License

MIT. See [LICENSE](LICENSE).
