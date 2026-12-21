# Baseline state — 2026-12-21

Measured on the test machine (Lenovo IdeaPad Slim 3 15ABR8, type 82XM) under
Manjaro Linux, kernel 7.3.9-1-MANJARO, GNOME Shell 51.2. Raw captures live in
the gitignored `dados/` directory.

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
| Bluetooth | Realtek `0bda:4853` | btusb, btrtl | initialised; controller powered |
| Camera | Chicony `04f2:b7ba` | uvcvideo | detected |
| Card reader | Genesys GL9750 `17a0:9750` | sdhci/mmc | detected (`mmc0`) |
| NVMe | Solidigm P41 Plus `025e:f1ab`, fw `002C` | nvme | works |
| Touchpad | ELAN06FA:00 `04F3:32B9` | i2c-hid + hid-multitouch | works |
| Audio | ALC257 HDA analog + HDMI/DP audio | snd_hda_* | cards 0 and 1; subsystem `17aa:3862` |
| Fingerprint | none in `lsusb` | — | absent on this unit |
| Touchscreen | none in input devices / I2C | — | absent on this unit |
| Keyboard backlight | none in `/sys/class/leds` | — | unsupported by EC (see below) |

Sensors (`sensors`): k10temp `Tctl`, amdgpu edge/PPT/sclk, nvme Composite,
acpitz `temp1`, BAT0 voltage/power. **No fan RPM sensor** in any hwmon.

### Kernel command line (relevant options)

```text
disable_aspm_l1=y disable_aspm_l1ss=y iommu=pt
ideapad_laptop.allow_v4_dytc=1 i8042.nopnp
transparent_hugepage=madvise zswap.max_pool_percent=30
```

- `disable_aspm_l1*`: Wi-Fi stability on the RTL8852BE (also documented for the
  16ABR8 sibling). `iommu=pt`: Wi-Fi/Bluetooth context.
- `ideapad_laptop.allow_v4_dytc=1`: DYTC platform-profile path. The DSDT `DYTC`
  query returns `0x50000101` (revision 5, enabled), so this parameter should
  not be required for this model; not yet tested without it.
- `i8042.nopnp`: keyboard workaround associated with the s2idle firmware bug
  on the 15/16ABR8 family.

## `ideapad-laptop` platform device

`/sys/bus/platform/devices/VPC2004:00/` (module `ideapad_laptop`, driver
`ideapad_acpi`, bound to ACPI `VPC2004:00`):

| Attribute | Value | Notes |
|---|---|---|
| `camera_power` | `1` | rw, root |
| `conservation_mode` | `1` | rw, root; deprecated in favour of `charge_types` |
| `fan_mode` | `133` (`0x85`) | rw, root; ABI expects `0`, `1`, `2` or `4`; constant |
| `fn_lock` | `1` | rw, root |
| `usb_charging` | `1` | rw, root |
| `touchpad` | *(absent)* | appears with `touchpad_ctrl_via_ec=1` |
| `platform-profile/platform-profile-0` | name `ideapad-laptop`, profile `performance`, choices `low-power balanced performance` | via DYTC |

Module parameters: `allow_v4_dytc=Y`, the rest `N` (including
`touchpad_ctrl_via_ec=N`).

### Raw debugfs capture (`ideapad-debug`)

```text
=== status ===
Backlight max:  21
Backlight now:  17
BL power value: on (1)
Radio status: off (0)   (hardware rfkill switch absent; radios work)
Wifi status:  off (0)
BT status:    off (0)
3G status:    off (0)
Touchpad status: on (1)
Camera status:   on (1)
GBMD: 0x10860020
HALS: 0x0000cec0
=== cfg ===
_CFG: 0xfe0d0018
Capabilities: bluetooth wifi camera
OSD support: num-lock caps-lock mic-mute touchpad camera
```

Decoded against the DSDT `VPC0` methods:

- `_CFG` bits: 16 bluetooth, 18 Wi-Fi, 19 camera; OSD bits 27–31 all set
  (num-lock, caps-lock, mic-mute, touchpad, camera).
- `HALS` (`0xcec0`, bits 6,7,9,10,11,14,15):
  - bit 6 USB-charging support = 1; bit 7 state = 1
  - bit 9 FnLock support = 1; bit 10 state = 1
  - bit 11 hotkeys primary = 1
  - bit 14 always set by `HALS`; bit 15 `CIBM` (ChargeInBattery) = 1
  - **bit 4 keyboard-backlight support = 0, bit 5 state = 0**; `KBLC` method
    absent → keyboard backlight not supported by this EC/SKU.
- `GBMD` (`0x10860020`, bits 5,17,18,23,28):
  - bit 5 conservation (`BTSM`) = 1 (Long_Life active)
  - bit 17 rapid-charge supported (`QCBX`) = 1
  - bit 2 rapid-charge state (`QCHO`) = 0
  - bits 18, 23, 28 are constants set by `GBMD`.

Kernel log:

```text
ideapad_acpi VPC2004:00: Keyboard backlight control not available
ideapad_acpi VPC2004:00: conservation_mode attribute has been deprecated, see charge_types.
```

## Battery, charging and verified writes

```text
$ cat /sys/class/power_supply/BAT0/charge_types
Fast Standard [Long_Life]
$ cat /sys/class/power_supply/BAT0/status
Not charging
```

- Battery model L22D3PF2, design 47 Wh, full 44.23 Wh, 46 cycles, 79 % at
  measurement while plugged in with `Long_Life` active.
- `charge_control_start_threshold`, `charge_control_end_threshold` and
  `charge_behaviour` do not exist; the kernel exposes `charge_types`.
- UPower reports `ChargeThresholdSupported=true`, `ChargeThresholdEnabled=true`,
  `ChargeThresholdSettingsSupported=4`; `gnome-control-center` contains the
  "Battery Charging" UI (`Maximize Charge` / `Preserve Battery Health`). The
  panel was not opened visually.

Reversible toggles verified on 2026-12-21 (all restored to the starting value):

| Control | Test | Result |
|---|---|---|
| `fn_lock` | `1 → 0 → 1` | readback changes; `platform::fnlock` LED follows (1→0→1) |
| `usb_charging` | `1 → 0 → 1` | readback changes |
| `camera_power` | `1 → 0 → 1` | readback changes |
| `charge_types` | Long_Life → Standard → Fast → Long_Life | readback `Fast [Standard] Long_Life` etc.; final state restored |
| `platform_profile` | performance → power-saver → balanced → performance | `platform_profile` follows `low-power` / `balanced` / `performance` (power-profiles-daemon) |
| `touchpad_ctrl_via_ec=1` reload | reload module with param | `touchpad` attribute appears, reads 1, writes 0/1; physical test confirmed the touchpad stops responding at 0 and works again at 1; after `reload-ideapad default` attribute disappears and everything else is restored |

Caveat: reloading `ideapad_laptop` re-registers rfkill and made NetworkManager
briefly deauthenticate from Wi-Fi (it reconnected). Prefer a `modprobe.d`
option plus a controlled reboot over reloading on a live connection.

On the follow-up touchpad test, writing `touchpad=0` left the ELAN input device
present in `/proc/bus/input/devices` and EC RAM bytes `0xa0..0xa3` unchanged
(`00 08 00 86`); the physical test then confirmed the cursor froze while the
user touched the touchpad during the 30 s off window and worked again after
`touchpad=1`. The EC disables the touchpad without removing the input device.

The GUI (`gui/ideapad-controls`) has **Controls** and **Admin** tabs and was
exercised end-to-end under Xvfb with `xdotool`: clicking the Fn Lock switch
changed `fn_lock` 1→0→1, selecting a profile in the power-mode combo changed
`platform_profile` to `low-power` (`power-saver`), selecting Standard in the
charging-mode combo changed `charge_types` to `Fast [Standard] Long_Life`, and
switching to the Admin tab and clicking the Always-on USB switch changed
`AlwaysOnUsb` Enable→Disable→Enable; everything was restored. The GUI calls
the same verified paths.

## Power profiles and EC thermal fields

`/sys/firmware/acpi/platform_profile` choices are `low-power balanced
performance`. `power-profiles-daemon` reports `CpuDriver: amd_pstate`,
`PlatformDriver: platform_profile`, `Degraded: no`.

EC shared RAM (read with `ec_sys write_support=0`, decoded by
`scripts/ec-parse.py`) confirms the DYTC mapping:

| Profile | `SPMO` | `FCMO` |
|---|---|---|
| low-power | 2 | 2 |
| balanced | 0 | 0 |
| performance | 1 | 1 |

Load test (12 CPU burners for ~25 s, plugged in, performance profile):
`FANS` rose 26 → 38 while `CPUT` rose 49 → 82 °C and `Tctl` 72 → 89 °C, then
decayed as the CPU cooled. `FANS` is at EC RAM offset `0x06` (DSDT `ERAX`
field `FANS`); its unit is undocumented (probably a cooling level or 100-RPM
units, not a calibrated tachometer). `CPUT` is at `0xB0`, `CPUS` at `0xB1`.
`fan_mode` stayed `133` throughout; it is a legacy interface that returns the
constant `0x85` on this EC (VPC command `0x2B` → `VDAT=0x85`).

A read-only out-of-tree hwmon module (`hwmon/ideapad_ec_hwmon.c`, using the
exported `ec_read`) was built and loaded: `/sys/class/hwmon/hwmon6`
(`ideapad_ec`) exposed `fan1_input=2400` (`FANS=24 × 100`), `temp1_input=55000`
(`CPUT=55`) and `temp2_input=38000` (`CPUS=38`), matching the EC dump. It taints
the kernel (unsigned, out-of-tree) and does not autoload; `fan1_input` is an
uncalibrated estimate scaling `FANS` by the `fan_scale` parameter (default
100).

## ThinkLMI BIOS attributes (root read)

`/sys/class/firmware-attributes/thinklmi/attributes/` (mode 0600 values):

| Attribute | Value | Possible |
|---|---|---|
| `AlwaysOnUsb` | Enable | Disable/Enable |
| `AMDPlatformSecurityProcessor` | Disable | Disable/Enable |
| `AMDSVMTechnology` | Enable | Disable/Enable |
| `BiosBackFlash` | Disable | (blank)/Enable |
| `BootMode` | UEFI | LegacySupport/UEFI |
| `BootOrder` | USBHDD:NVMe0:HDD0:HDD1:ATAPICD0:PCILAN:USBFDD:USBCD | device list |
| `BootPriority` | UEFIFirst | UEFIFirst/LegacyFirst |
| `ChargeInBattery` | Enable | Disable/Enable |
| `FlipBoot` | Enable | Disable/Enable |
| `FoolProofFnCtrl` | Disable | Disable/Enable |
| `HotkeyMode` | Disable | Disable/Enable |
| `IntelHyperThreading` | Enable | Disable/Enable |
| `PxeBootPriority` | Disable | Disable/Enable |
| `PxeBootToLAN` | Disable | Disable/Enable |
| `SATAControllerMode` | AHCI | AHCI/RAID |
| `SecureBoot` | Disable | (blank)/Enable |
| `USBBoot` | Enable | Disable/Enable |
| `USBLegacy` | Disable | Disable/Enable |
| `WirelessLAN` | Enable | Disable/Enable |

`pending_reboot` and `save_settings` are files, not attributes. All four
helper-allowlisted attributes (`AlwaysOnUsb`, `ChargeInBattery`,
`FoolProofFnCtrl`, `HotkeyMode`) were toggled to the opposite value and
restored via `lmi-set`; readback changed immediately each time and the final
values match the starting table. No BIOS password was required.

## WMI devices

Bound WMI drivers:

| GUID | Driver | ACPI device |
|---|---|---|
| `51F5230E-9677-46CD-A1CF-C0B23EE34DB7-5` | `think-lmi` | WMI1 (UID 1) |
| `8FC0DE0C-B4E4-43FD-B0F3-8871711C1294-3` | `ideapad_wmi` | WMIU (UID LSK20) |
| `CE6C0974-0407-4F50-88BA-4FC3B6559AD8-2` | `lenovo_wmi_hotkey_utilities` | WMIU |
| `05901221-D566-11D1-B2F0-00A0C9062910-*` | `wmi-bmof` | WMI1/WMI4/WMIU |

Unbound WMI GUIDs all come from device `WMI1` (object IDs decode as `A1`…`A7`,
the Lenovo BIOS WMI methods `WMA1`…`WMA7`): `98479A64-33F5-4E33-A707-8E251EBBC3A1`,
`6A4B54EF-A5ED-4D33-9455-B0D9B48DF4B3`,
`74F1EBB6-927A-4C7D-95DF-698E21E80EB5`,
`7EEF04FF-4328-447C-B5BB-D449925D538D`,
`8ADB159E-1E32-455C-BC93-308A7ED98246`,
`2651D9FD-911C-4B69-B94E-D0DED5963BD7`,
`7364651A-132F-4FE7-ADAA-40C6C7EE2E3B`. That block exposes the Lenovo BIOS
settings table (`ITEM`/`VSEL`; ~38 entries including FastBoot, camera,
microphone, Bluetooth, USBPort, etc.). ThinkLMI already covers the supported
subset. `WMI4` (`C3A03776-51AC-49AA-AD0F-F2F7D62C3F3C`) exposes battery maker /
hardware id / manufacture date via `WQAD`.

## USB-C / UCSI (SSDT `UsbCTabl`, device `USBC000` / `UBTC`)

- `UBTC._HID = USBC000`, `_CID = PNP0CA0`, `_UID = 0`, `_CRS` maps the UCSI
  register block at `0xCCC37000` (4 KiB).
- `UBTC._DSM` UUID `6f8398c2-7ca4-11e4-ad36-631042b5008f` (the UCSI ACPI UUID):
  function 0 returns `0x0F`; function 1 (`ECWR`) copies CTL/MGO registers from
  the register block into an EC mailbox; function 2 (`ECRD`) reads the EC
  mailbox into CCI/MGI registers. The EC mailbox uses EC offsets `0x60…0x84`
  and ACPI shared memory `0xFE00D460` (`ECSM`); a second block `USBC` lives at
  `0xCCC37000`.
- `ucsi_acpi USBC000:00: error -ECOMM: PPM init failed` at boot.
  `-ECOMM` is `UCSI_ERROR_CC_COMMUNICATION_ERR` returned by
  `UCSI_GET_ERROR_STATUS` after a UCSI command failed with CCI_ERROR during
  `ucsi_init()`. `ucsi_register()` rejects a zero version with `-ENODEV`, so
  the `_DSM` read path and the UCSI version register work; the PPM-reset error
  path would have logged "failed to reset PPM!", so the failing command is one
  of the first commands after reset (`SET_NOTIFICATION_ENABLE` or
  `GET_CAPABILITY`). `/sys/class/typec/` stays empty.
- Dynamic debug on `ucsi_acpi`/`typec_ucsi`/`typec` shows
  `Registered UCSI interface with version 1.0.0`. Both `ucsi-rebind`
  (unbind/bind `USBC000:00`) and `ucsi-reload` (reload the module) re-run the
  probe and fail with the same `-ECOMM`; no `typec` devices appear. Software
  retry does not fix it.
- UCSI debugfs (`/sys/kernel/debug/usb/ucsi/USBC000:00/`) was probed via the
  helper: `GET_CAPABILITY` (0x06), `GET_CONNECTOR_STATUS` (0x10012) and
  `GET_CABLE_PROPERTY` (0x10011) return success; `GET_ERROR_STATUS` returns
  `0x10` = `UCSI_ERROR_CC_COMMUNICATION_ERR`; `SET_NOTIFICATION_ENABLE`
  (0x05, 0x80010005, 0x00010005, 0x80000005) fails with a write error. That
  matches init aborting immediately after PPM reset. Payloads of the other
  commands were partly stale/implausible, pointing at broken EC/PPM emulation
  rather than a Linux timing problem. A manual debugfs `PPM_RESET` (0x01) also
  returned a write error through the helper; `GET_ERROR_STATUS` stayed `0x10`
  and `SET_NOTIFICATION_ENABLE` kept failing.
- Related boot message: `i2c i2c-8: SMBus Timeout!` (i2c-8 is the PIIX4 SMBus
  port at 0x0b00). This is the DIMM SPD probe on the primary bus (kernel
  `i2c_register_spd`); the auxiliary bus i2c-10 then instantiates SPD at
  0x50/0x51 successfully. Benign and unrelated to UCSI.
- Current BIOS KYCN31WW (2024-03) is old; latest package found is KYCN43WW
  (2026-10-23). Lenovo release notes: KYCN31WW "Fix UCSI PPM Reset issue";
  KYCN32WW EC "Add ITE PD support follow LNV requirement"; KYCN41WW EC Fn-key
  combination fix; KYCN43WW security fixes + EC fan-table tuning in Modern
  Standby. No BIOS flashing was attempted; newer EC firmware is the main lead
  for the UCSI failure.

## Physical key and USB-C tests (2026-12-22)

- **Fn+Esc** toggles Fn Lock: `fn_lock` and the `platform::fnlock` LED went
  1→0→1 (seen in sysfs and by the user, who noticed Fn behaviour stuck).
- **Fn+Q** cycles `platform_profile`: verified in sysfs through
  balanced→performance→low-power (`power-profiles-daemon` followed:
  balanced→performance→power-saver) while the GNOME power-mode icon changed;
  restored to performance. (An earlier "no change" reading was a wrong
  baseline assumption: the profile had already changed with the key press.)
- **Volume +/− and mute** show the GNOME OSD.
- **USB-C charger**: with the USB-C charger connected, unplugging the round-tip
  adapter for ~10 s left `BAT0` at `Not charging` / `power_now=0` and `ADP0`
  online; the laptop stayed powered. The earlier unplug test *without* a USB-C
  charger showed `Discharging` at ~4.9 W. Clean review test (round-tip
  physically out, only USB-C connected): switching to `Standard` and sampling
  40 times over 20 s kept `BAT0` `Charging` continuously at 9.1–9.5 W and
  `energy_now` rose 34.85→34.90 Wh (+0.05 Wh ≈ 9 W); `Long_Life` was restored
  afterwards. So the USB-C charger supplies power and charges the battery at
  firmware/EC level even though Linux UCSI init fails: `/sys/class/typec`
  stays empty and Linux cannot report PD roles/alt-modes. DisplayPort alt-mode
  was not tested.
- **USB-C data**: a Samsung phone connected through the USB-C port enumerated
  as `04e8:6860` in MTP mode on USB bus 1 (`SAMSUNG_Android`, high-speed,
  `cdc_acm`), so the USB 2.0 data path over USB-C works; `/sys/class/typec`
  remains empty and DisplayPort alt-mode was not tested.
- **External display**: DRM connectors present are `eDP-1` (connected),
  `HDMI-A-1` and `DP-1` (currently disconnected). The owner reports routinely
  using a second monitor over HDMI at home (user report, not re-tested in this
  session); USB-C DisplayPort alt-mode (`DP-1`) remains untested.

## AC adapter / battery hotplug (physical test 2026-12-22)

Unplugging the round-tip adapter for ~5 s and replugging produced normal uevents:
`BAT0 change` (`Discharging`, power ~4.9 W) and `ADP0 change` (`ONLINE=0`) on
unplug, then `ADP0 change` (`ONLINE=1`) and `BAT0 change` (`Not charging`) on
replug. UPower's `line_power` record updated within seconds, so the kernel 7.3
ACPI AC-adapter missing-uevent regression does not affect this unit/BIOS.

## Audio

- `snd_hda_codec_realtek` carries an upstream quirk for `17aa:3862` ("Lenovo
  IdeaPad Slim 3 15ABR8"): `ALC269_FIXUP_LIMIT_INT_MIC_BOOST`.
  `/proc/asound/card1/codec#0`: Realtek ALC257, subsystem `17aa3a12`;
  `Internal Mic Boost` limits `0–1` (consistent with the quirk).
- Speakers are flat compared with Windows Dolby Access processing; there is no
  Linux tuning (community issue open at
  `shuhaowu/linux-thinkpad-speaker-improvements#20`).

## Suspend

`/sys/power/mem_sleep` is `[s2idle]` only. **Manual suspend verified
working on 2026-12-22** (`systemctl suspend -i`; `-i` was needed only to skip
Orca's userspace sleep inhibitor). Journal: `PM: suspend entry (s2idle)`,
`amd_pmc AMDI0005:00: Delaying suspend by 2.5s to avoid platform bug`, the
known harmless `ACPI BIOS Error ... LPCB.EC0.SNTM AE_NOT_FOUND`, then
`PM: suspend exit` ~5.6 s later. The user reported a perfect resume with
keyboard/touchpad working. **Lid-triggered suspend was also verified**: closing
and reopening the lid produced a second
`PM: suspend entry (s2idle)` → `amd_pmc ... Delaying suspend by 2.5s` →
`PM: suspend exit` cycle (~5.5 s) and resumed with no keyboard/lid problems.

Known reports for the 15ABR8 family: keyboard/lid firmware bug worked around by
`i8042.nopnp` + `amd_pmc` suspend delay; and a later regression on kernel 7.3.x
where lid-triggered s2idle kills the keyboard even with the upstream delay
(`DanielGibson/amd_pmc-ideapad#5`, BIOS KYCN43WW, kernel 7.3.8; 6.18.68 LTS
works). Kernel 6.18.68 is installed as an alternative (`linux618`); both
`/boot/vmlinuz-6.18-x86_64`+initramfs and `7.3-x86_64` images exist,
`amd_pmc` is loaded with `delay_suspend=-1`, and the grub config is root-only
(menu entries not inspected). A touchscreen wake-GPIO quirk for 82XM
(`GTCH7503:00@10`, commit `8d37f20173a2`) exists in mainline; this unit has no
touchscreen.

## Firmware

`fwupdmgr get-devices` lists CPU/GPU, Secure Processor, SMU, SSD
`SSDPFKNU010TZ`, System Firmware (UEFI ESRT `25400499`), UEFI CA/dbx entries.
`fwupdmgr get-updates` reports no available updates; LVFS does not offer the
Lenovo BIOS here. The vendor BIOS package is available directly from
`download.lenovo.com/consumer/mobiles/kycn43ww.exe` (also `.txt` release notes);
the `.exe` contains a Windows flasher and `Rfs/Fw/IdeaPad/bios.cap`. Do not
flash unattended.
