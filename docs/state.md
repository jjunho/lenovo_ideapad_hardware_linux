# Baseline state — 2026-12-21

All values below were measured on the test machine (Lenovo IdeaPad Slim 3
15ABR8, type 82XM) under Manjaro Linux, kernel 7.3.9-1-MANJARO, GNOME Shell
51.2. Commands are shown so each claim can be re-checked.

## Identification

```text
$ cat /sys/class/dmi/id/sys_vendor /sys/class/dmi/id/product_name \
      /sys/class/dmi/id/product_version
LENOVO
82XM
IdeaPad Slim 3 15ABR8
$ cat /sys/class/dmi/id/bios_version /sys/class/dmi/id/bios_date
KYCN31WW
03/18/2024
$ cat /sys/class/dmi/id/ec_firmware_release
1.31
$ uname -r
7.3.9-1-MANJARO
$ gnome-shell --version
GNOME Shell 51.2
```

Installed control/firmware packages: `gnome-control-center 51.2.1`,
`power-profiles-daemon 0.30`, `upower 1.91.5`, `fwupd 2.1.10`.

### Hardware (PCI/USB/input)

| Component | ID | Driver | State |
|---|---|---|---|
| GPU | AMD Barcelo `1002:15e7` | amdgpu | works |
| Wi-Fi | Realtek RTL8852BE `10ec:b852` | rtw89_8852be | works (with ASPM L1 disabled) |
| Bluetooth | Realtek `0bda:4853` | btusb, btrtl | works |
| Camera | Chicony `04f2:b7ba` | uvcvideo | detected |
| Card reader | Genesys GL9750 `17a0:9750` | sdhci/mmc | detected (`mmc0`) |
| NVMe | Solidigm P41 Plus `025e:f1ab`, fw `002C` | nvme | works |
| Touchpad | ELAN06FA:00 `04F3:32B9` | i2c-hid + hid-multitouch | works |
| Audio | ALC257 HDA analog + HDMI/DP audio | snd_hda_* | cards 0 and 1 |
| Fingerprint | none in `lsusb` | — | absent on this unit |
| Keyboard backlight | none in `/sys/class/leds` | — | unsupported (see below) |

Sensors (`sensors`): k10temp `Tctl`, amdgpu edge/PPT/sclk, nvme Composite,
acpitz `temp1`, BAT0 voltage/power. **No fan RPM sensor** in any hwmon.

### Kernel command line

Relevant options in `/proc/cmdline`:

```text
disable_aspm_l1=y disable_aspm_l1ss=y iommu=pt
ideapad_laptop.allow_v4_dytc=1 i8042.nopnp
transparent_hugepage=madvise zswap.max_pool_percent=30
```

- `disable_aspm_l1*`: Wi-Fi stability on the RTL8852BE (also documented for the
  16ABR8 sibling).
- `iommu=pt`: same Wi-Fi/Bluetooth context.
- `ideapad_laptop.allow_v4_dytc=1`: enables the DYTC v4 platform-profile path.
- `i8042.nopnp`: keyboard workaround associated with the s2idle firmware bug on
  the 15/16ABR8 family.

## `ideapad-laptop` platform device

`/sys/bus/platform/devices/VPC2004:00/` (module `ideapad_laptop`, driver
`ideapad_acpi`, bound to ACPI `VPC2004:00`):

| Attribute | Value | Notes |
|---|---|---|
| `camera_power` | `1` | rw, root |
| `conservation_mode` | `1` | rw, root; deprecated in favour of `charge_types` |
| `fan_mode` | `133` | rw, root; ABI expects `0`, `1`, `2` or `4` |
| `fn_lock` | `1` | rw, root |
| `usb_charging` | `1` | rw, root |
| `touchpad` | *(absent)* | hidden unless `touchpad_ctrl_via_ec=1` |
| `platform-profile/platform-profile-0` | name `ideapad-laptop`, profile `performance`, choices `low-power balanced performance` | via DYTC |

Module parameters recorded in `/sys/module/ideapad_laptop/parameters/`:
`allow_v4_dytc=Y`, the remaining booleans `N`.

Kernel log:

```text
ideapad_acpi VPC2004:00: Keyboard backlight control not available
ideapad_acpi VPC2004:00: conservation_mode attribute has been deprecated, see charge_types.
```

## Battery and charging

```text
$ cat /sys/class/power_supply/BAT0/charge_types
Fast Standard [Long_Life]
$ cat /sys/class/power_supply/BAT0/status
Not charging
```

- Battery model L22D3PF2, design 47 Wh, full 44.23 Wh, 46 cycles, 79 % at
  measurement, `Long_Life` active.
- `charge_control_start_threshold`, `charge_control_end_threshold` and
  `charge_behaviour` do not exist; the kernel exposes the new `charge_types`
  interface instead (`Fast`, `Standard`, `Long_Life`).
- UPower (`busctl introspect org.freedesktop.UPower
  /org/freedesktop/UPower/devices/battery_BAT0`): `ChargeThresholdSupported=true`,
  `ChargeThresholdEnabled=true`, `ChargeThresholdSettingsSupported=4`,
  start/end thresholds `0`.
- `gnome-control-center` 51.2.1 contains the "Battery Charging" UI
  (`Maximize Charge` / `Preserve Battery Health`), string-checked only; the
  panel was not opened during the baseline.

## Power profiles

```text
$ cat /sys/firmware/acpi/platform_profile
performance
$ cat /sys/firmware/acpi/platform_profile_choices
low-power balanced performance
$ powerprofilesctl get
performance
```

`powerprofilesctl list` reports all three profiles with `CpuDriver: amd_pstate`
and `PlatformDriver: platform_profile`, `Degraded: no`.

## LEDs and rfkill

`/sys/class/leds`: `input2::capslock`, `input2::numlock`,
`input2::scrolllock`, `mmc0::`, `platform::fnlock`, `rtw89-phy0`. No
`platform::kbd_backlight`, no mic-mute LED.

`rfkill list`: `ideapad_wlan`, `ideapad_bluetooth`, `hci0`, `phy0`; none
soft/hard blocked.

## Backlight

`/sys/class/backlight/amdgpu_bl1`: `max_brightness=65535`, `brightness=42691`,
`actual_brightness=41817`, `type=raw`, `scale` present. The backlight device is
exposed; brightness was not changed during the baseline. The user journal contains `gsd_power_backlight_abs_to_percentage:
assertion 'max > min' failed`; cause not investigated (attributes look valid).

## WMI and BIOS-attribute interfaces

Bound WMI drivers (`/sys/bus/wmi/devices/*/driver`):

| GUID | Driver |
|---|---|
| `51F5230E-9677-46CD-A1CF-C0B23EE34DB7-5` | `think-lmi` |
| `8FC0DE0C-B4E4-43FD-B0F3-8871711C1294-3` | `ideapad_wmi` |
| `CE6C0974-0407-4F50-88BA-4FC3B6559AD8-2` | `lenovo_wmi_hotkey_utilities` |
| three `05901221-…` devices | `wmi-bmof` |

Unbound WMI devices present: `2651D9FD-911C-4B69-B94E-D0DED5963BD7-11`,
`6A4B54EF-A5ED-4D33-9455-B0D9B48DF4B3-7`,
`7364651A-132F-4FE7-ADAA-40C6C7EE2E3B-12`,
`74F1EBB6-927A-4C7D-95DF-698E21E80EB5-8`,
`7EEF04FF-4328-447C-B5BB-D449925D538D-9`,
`8ADB159E-1E32-455C-BC93-308A7ED98246-10`,
`98479A64-33F5-4E33-A707-8E251EBBC3A1-6`,
`C3A03776-51AC-49AA-AD0F-F2F7D62C3F3C-0`.

`thinklmi` firmware attributes exposed under
`/sys/class/firmware-attributes/thinklmi/attributes/`: `AlwaysOnUsb`,
`AMDPlatformSecurityProcessor`, `AMDSVMTechnology`, `BiosBackFlash`,
`BootMode`, `BootOrder`, `BootPriority`, `ChargeInBattery`, `FlipBoot`,
`FoolProofFnCtrl`, `HotkeyMode`, `IntelHyperThreading`, `pending_reboot`,
`PxeBootPriority`, `PxeBootToLAN`, `SATAControllerMode`, `save_settings`,
`SecureBoot`, `USBBoot`, `USBLegacy`, `WirelessLAN`. `current_value` files are
mode `0600` root (not read).

`Ideapad extra buttons` (`input8`) exists; `ideapad_wmi` handles Fn keys
including the Fn+Q platform-profile cycle (WMI event `0x3d` in the upstream
driver). Keymap also lists touchpad toggle (`0x29`).

## Boot-time messages worth tracking

From `journalctl -b -o short-monotonic`:

```text
[    5.199] i2c i2c-8: SMBus Timeout!
[    5.199] i2c i2c-8: Failed reset at end of transaction (01)
[    5.199] i2c i2c-8: Failed! (01)
[    5.917] ucsi_acpi USBC000:00: error -ECOMM: PPM init failed
```

- `i2c-8` is `SMBus PIIX4 adapter port 0 at 0b00`.
- No `/sys/class/typec` devices exist. ACPI device `USBC000:00` is present
  (status `15`).
- `i2c_designware AMDI0010:01: [Firmware Bug]: DSDT uses known not-working I2C
  bus speed 400000, forcing it to 100000` — touchpad still works.
- `TSC synchronization ... turning off TSC clock` and `Unstable clock
  detected` — unrelated to controls, noted only.

## Suspend

`/sys/power/mem_sleep` is `[s2idle]` only. Suspend was **not tested** during the
baseline (known firmware bug on 15/16ABR8 family affecting keyboard and lid
switch after s2idle; see `docs/references.md`).

## Firmware

`fwupdmgr get-devices` lists CPU/GPU, Secure Processor, SMU, SSD
`SSDPFKNU010TZ`, System Firmware (UEFI ESRT `25400499`), UEFI CA/dbx entries.
`fwupdmgr get-updates` reports "no available firmware updates". The LVFS device
page for the model returned 403; Lenovo support driver pages returned 403 from
this network (see `docs/gaps.md`).
