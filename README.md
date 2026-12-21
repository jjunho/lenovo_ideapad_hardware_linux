# Lenovo IdeaPad Slim 3 15ABR8 (82XM) on Linux

Notes and tools for getting the hardware controls back on a Lenovo IdeaPad Slim
3 15ABR8 (machine type **82XM**) running Linux, and for documenting what the
vendor provides on Windows that Linux still lacks.

The machine used for the baseline shipped without Windows, so vendor utilities
were never available here. The goal is to compare the vendor's Windows
software/driver stack with the in-kernel support and reconstruct whatever is
missing — through the existing kernel interfaces, ACPI/WMI analysis or a small
userspace helper.

**Status (2026-12-21):** baseline and first root-assisted investigation
complete. Most hardware works out of the box with a stock Manjaro/GNOME
install. Verified: power modes, battery charge modes, Fn Lock (with LED),
camera power, USB charging, touchpad EC toggle (verified physically), EC fan telemetry.
Known gaps/leads: USB-C/Type-C Linux visibility/control (UCSI init fails with
`-ECOMM`, though firmware PD charging and USB-C data work), legacy `fan_mode`
sysfs is unusable (`0x85`),
Dolby speaker tuning, and no GNOME UI for some sysfs/ThinkLMI controls.
See [`docs/windows-drivers.md`](docs/windows-drivers.md) for the vendor driver
inventory and [`docs/gaps.md`](docs/gaps.md) for the detailed status.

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
| Power profiles (low-power / balanced / performance) | `platform_profile` via DYTC; power-profiles-daemon + GNOME | **Verified**: profile and EC `SPMO`/`FCMO` follow; `allow_v4_dytc=1` on this machine (DSDT reports DYTC v5) |
| Battery charging mode (Fast / Standard / Long_Life) | `/sys/class/power_supply/BAT0/charge_types`; UPower + GNOME Settings (Battery Charging) | **Verified** transitions (restored); UPower reports support; `conservation_mode` is deprecated |
| Fn Lock | `VPC2004:00/fn_lock` + `platform::fnlock` LED | **Verified** toggle and LED (restored) |
| Camera power | `VPC2004:00/camera_power` | **Verified** write/readback (restored) |
| Always-on USB charging | `VPC2004:00/usb_charging` | **Verified** write/readback (restored) |
| Fn hotkeys, Fn+Q profile cycle | `ideapad_wmi` + `lenovo_wmi_hotkey_utilities` | **Verified physically**: Fn+Esc toggles Fn Lock+LED, Fn+Q cycles power profile (GNOME icon changes), volume/mute OSD works |
| Wi-Fi, Bluetooth, audio, webcam, card reader, touchpad | in-kernel drivers | **Bound/enumerated**; Wi-Fi connected; mic-boost quirk for `17aa:3862` |
| Screen brightness | `amdgpu_bl1` backlight | **Exposed**; valid range (not toggled) |
| Suspend / resume | `s2idle` via systemd | **Verified manually and via lid** on 7.3.9: `amd_pmc` 2.5 s delay applied, perfect resume (keyboard/touchpad/lid) |
| Touchpad EC toggle | `touchpad_ctrl_via_ec=1` adds `touchpad` attr | **Verified physically**: `touchpad=0` freezes the cursor, `touchpad=1` restores; reloading `ideapad_laptop` briefly drops Wi-Fi |
| Fan mode / fan speed | `VPC2004:00/fan_mode`; EC RAM `FANS` at offset `0x06` | `fan_mode` reads constant `133`/`0x85` (ABI mismatch; do not write); `FANS` tracked load 26→38 (unit unknown, not a calibrated RPM) |
| USB-C PD / Type-C roles / DP alt-mode | UCSI (`USBC000:00`) | **Linux UCSI missing** (`-ECOMM`, `SET_NOTIFICATION_ENABLE` fails; no `typec` devices), **but USB-C charger powers and charges the laptop (~9 W on USB-C alone vs ~35 W round-tip) and a phone enumerates in MTP mode via USB-C** (firmware/EC handles PD and USB 2.0 data); DP alt-mode untested; newer BIOS/EC lead |
| Keyboard backlight | `platform::kbd_backlight` LED if supported | **Absent on this SKU** (HALS bit 4 = 0, no `KBLC`, no LED) |
| Fingerprint reader | libfprint | **Not present** on this unit (optional SKU) |
| BIOS settings | `thinklmi` firmware attributes (root-only) | **Present**; values read; write verified with `AlwaysOnUsb` (Enable↔Disable, restored) |
| BIOS / firmware updates | fwupd | fwupd offers none; latest Lenovo package KYCN43WW (2026-10-23) available directly; installed KYCN31WW (2024-03); not flashed |
| Lenovo Vantage / PC Manager equivalents | sysfs, UPower/GNOME, thinklmi | No single app; vendor driver inventory in `docs/windows-drivers.md` |
| Speakers / Dolby processing | snd_hda_codec_realtek (+ quirk for mic boost) | Flat vs Windows Dolby Access; no Linux tuning yet |

## GUI (IdeaPad Controls)

A small GTK4/libadwaita panel for the verified controls with two tabs:

- **Controls**: power profile, battery charge mode, Fn Lock, USB charging,
camera power, and read-only status (battery health, fan, temperatures,
BIOS/EC).
- **Admin**: touchpad EC toggle (with reload-module button; reload briefly
drops Wi-Fi), the four reversible ThinkLMI switches (`AlwaysOnUsb`,
`ChargeInBattery`, `FoolProofFnCtrl`, `HotkeyMode`), and About.

![IdeaPad Controls - Controls tab](docs/screenshot.png)
![IdeaPad Controls - Admin tab](docs/screenshot-admin.png)

Install user-level (no root):

```sh
bash scripts/install-gui.sh
```

Then launch **IdeaPad Controls** from the application menu or run
`~/.local/bin/ideapad-controls`. Writes try direct sysfs access when the user
has permission, otherwise they call the project root helper (install it once
with `sudo bash scripts/install-root-helper.sh`).

Checks: `./gui/ideapad-controls --self-test` (no window) and
`env -u WAYLAND_DISPLAY GDK_BACKEND=x11 xvfb-run -a ./gui/ideapad-controls --smoke-test`.

## Repository layout

- [`docs/state.md`](docs/state.md) — verified baseline: hardware IDs, kernel
  command line, sysfs/ThinkLMI values, EC RAM decode, ACPI/UCSI analysis,
  audio/suspend/firmware state.
- [`docs/gaps.md`](docs/gaps.md) — each missing/unverified control, the evidence
  and the reconstruction leads.
- [`docs/windows-drivers.md`](docs/windows-drivers.md) — Lenovo Windows driver
  inventory (document IDs, BIOS packages) mapped to Linux equivalents.
- [`docs/bios-update.md`](docs/bios-update.md) — BIOS/EC packages, hashes,
  capsule contents and supervised-update notes (not flashed).
- [`docs/wmi-bios.md`](docs/wmi-bios.md) — DSDT WMI device/GUID map and the
  38-entry Lenovo BIOS settings table (exposed vs hidden).
- [`docs/future-work.md`](docs/future-work.md) — pending complex tasks
  (Dolby capture with Windows-to-Go, UCSI kernel workaround, DP alt-mode,
  fan calibration/upstreaming).
- [`docs/references.md`](docs/references.md) — kernel driver and ABI, Lenovo
  PSREF, sibling-model reports and vendor pages.
- [`scripts/collect-state.sh`](scripts/collect-state.sh) — read-only capture of
  the same fields on another machine (no root).
- [`scripts/ec-parse.py`](scripts/ec-parse.py) — decode selected EC RAM fields
  (`FANS`, `CPUT`, `SPMO`/`FCMO`, `TPAD`, …) from a raw 256-byte `ec_sys` dump.
- [`scripts/lenovo-ideapad-hw`](scripts/lenovo-ideapad-hw) and
  [`scripts/install-root-helper.sh`](scripts/install-root-helper.sh) — optional
  project-scoped root helper for ACPI/debugfs/sysfs investigation; see
  [`docs/state.md`](docs/state.md) for what it exposes. Review before running
  with sudo.
- [`gui/ideapad-controls`](gui/ideapad-controls) — GTK4/libadwaita control panel;
  [`scripts/install-gui.sh`](scripts/install-gui.sh) installs it for the current
  user (desktop entry and icon included).
- [`hwmon/`](hwmon/) — read-only out-of-tree hwmon module exposing EC `FANS`,
  `CPUT` and `CPUS` (`fan1_input`, `temp1_input`, `temp2_input`).

## Reading EC fan/thermal fields

```sh
sudo modprobe ec_sys write_support=0
sudo dd if=/sys/kernel/debug/ec/ec0/io bs=256 count=1 status=none | scripts/ec-parse.py
```

`FANS` is the EC fan field at offset `0x06`; it rises with CPU load. The unit
is undocumented (likely a cooling level or ~100 RPM units). Use `write_support=0`;
never load `ec_sys` with write support enabled for this.

### Optional read-only hwmon module

```sh
make -C hwmon                      # needs linux73-headers / kernel build tree
sudo bash scripts/install-root-helper.sh   # installs the .ko root-owned
sudo -n /usr/local/sbin/lenovo-ideapad-hw hwmon-load
sensors | grep -A3 ideapad_ec
```

It registers hwmon `ideapad_ec` (`hwmon6` in the tested boot): `fan1_input` =
`FANS × fan_scale` (module parameter, default 100; uncalibrated estimate),
`temp1_input` = EC `CPUT`, `temp2_input` = EC `CPUS` (both °C). Verified
matching the EC dump (`FANS=24 → 2400`, `CPUT=55 → 55000`, `CPUS=38 → 38000`).
The module is unsigned/out-of-tree, so loading taints the kernel; it does not
autoload. Unload with `sudo -n /usr/local/sbin/lenovo-ideapad-hw hwmon-unload`.

## Collecting state

```sh
scripts/collect-state.sh > dados/coleta-$(date +%F).txt
```

The script only reads files and runs read-only commands; no root required. Its
output contains machine identifiers (serial numbers, MACs), and `dados/` is
gitignored. Redact those fields before attaching a report to an issue.

## Contributing

Reports from other 82XM / 15ABR8 units are useful, especially:

- the component variants listed above and the BIOS/EC version;
- `lsusb`, `lspci -nn`, `dmesg | grep -iE 'ideapad|ucsi|typec'`;
- whether USB-C charging/DisplayPort works and whether `dmesg` shows
  `ucsi_acpi USBC000:00: error -ECOMM: PPM init failed`, and on which BIOS;
- whether a keyboard backlight or fingerprint reader exists on the unit;
- whether unplugging the charger produces an ACPI AC-adapter uevent on kernel
  7.3.x (UPower `OnBattery`) — works on the tested unit, but check other
  units/BIOS; and whether suspend works on 6.18 LTS vs 7.3.x.

Open an issue with the relevant excerpt (serial numbers removed).

## License

MIT. See [LICENSE](LICENSE).
