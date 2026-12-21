# Missing and unverified controls

Status after the 2026-12-21 root-assisted session. Verified facts, inferences
and remaining leads are kept separate. Nothing was changed permanently; every
tested write was restored.

## 1. USB-C PD / Type-C control (UCSI) — missing; firmware lead

**Verified**

- `ucsi_acpi USBC000:00: error -ECOMM: PPM init failed` at boot.
  `-ECOMM` is `UCSI_ERROR_CC_COMMUNICATION_ERR` from `UCSI_GET_ERROR_STATUS`
  after a UCSI command failed during `ucsi_init()`. The PPM-reset error path
  would have logged "failed to reset PPM!", so the failing command is later in
  init.
- `/sys/class/typec/` is empty; the UCSI driver unbinds/does not register a
  port.
- SSDT `UsbCTabl` defines `USBC000` (`UBTC`) with `_DSM` UUID
  `6f8398c2-7ca4-11e4-ad36-631042b5008f` translating CTL/MGO/MGI/CCI registers
  at `0xCCC37000` to an EC mailbox (EC offsets `0x60…0x84`, shared memory
  `0xFE00D460`). The `_DSM` evaluation itself succeeds.
- `i2c i2c-8: SMBus Timeout! Failed reset ...` also appears ~0.7 s before the
  UCSI error (i2c-8 = PIIX4 SMBus port 0 at `0x0b00`). Confirmed unrelated:
  it is the DIMM SPD probe on the primary SMBus (auxiliary i2c-10 instantiates
  SPD at 0x50/0x51 right after).
- Test unit BIOS KYCN31WW / EC 1.31 (2024-03). Lenovo release notes: KYCN31WW
  "Fix UCSI PPM Reset issue"; KYCN32WW EC "Add ITE PD support follow LNV
  requirement"; KYCN43WW (2026-10-23) is the latest package found. Newer EC
  firmware is the main lead.

**Remaining reconstruction steps (need new authority or a supervised reboot)**

- Dynamic debug on `ucsi_acpi`/`typec_ucsi`/`typec` shows registration with
  UCSI version 1.0.0; `ucsi-rebind` (unbind/bind `USBC000:00`) and
  `ucsi-reload` (module reload) both re-run probe and fail with the same
  `-ECOMM`; no `typec` devices appear. Software retry/reload does not fix it.
- UCSI debugfs commands identify the failing command: `SET_NOTIFICATION_ENABLE`
  (0x05, with or without notification bits) fails with a write error, while
  `GET_CAPABILITY`/`GET_CONNECTOR_STATUS`/`GET_CABLE_PROPERTY` return success
  and `GET_ERROR_STATUS` returns `0x10` (`CC_COMMUNICATION_ERR`). Init aborts
  on that command right after a successful PPM reset. A manual debugfs
  `PPM_RESET` (0x01) returned a write error through the helper and did not
  change the error status or make `SET_NOTIFICATION_ENABLE` succeed.
- Physical USB-C charger test: clean review with only the USB-C charger
  connected (round-tip physically out), charge type `Standard`, 40 samples
  over 20 s: `BAT0` stayed `Charging` at 9.1–9.5 W and `energy_now` rose
  34.85→34.90 Wh (+0.05 Wh ≈ 9 W); `Long_Life` restored afterwards. An earlier
  round-tip unplug without USB-C charger showed `Discharging` at ~4.9 W and
  one with USB-C connected kept `BAT0` at Not charging/power 0 (system powered
  by USB-C). So USB-C PD power and battery charging work in firmware/EC
  independent of Linux UCSI; `/sys/class/typec` remains empty and Linux cannot
  show/control PD roles or alt-modes. USB-C data is also verified: a Samsung
  phone in MTP mode enumerated as USB device `04e8:6860` on bus 1
  (`SAMSUNG_Android`, `cdc_acm`). DisplayPort alt-mode is still untested; the
  owner reports regularly using a second monitor over HDMI at home (DRM has
  `HDMI-A-1` and `DP-1` connectors in addition to `eDP-1`). Linux UCSI
  visibility / control remains the gap.
- Test the physical port: USB-C data, USB-C charging (PD 45–65 W) and a DP
  adapter. This distinguishes a firmware/control failure from an OS-only one.
- Compare with the newer BIOS/EC after a supervised update (see §7).
- Next diagnostic needing a new helper surface or supervised session: read
  the UCSI debugfs state / trace the ACPI `_DSM` mailbox values while the
  failing command is sent; test whether a kernel workaround that ignores the
  `SET_NOTIFICATION_ENABLE` error and falls back to polling can bring the
  connector up (needs building/loading a kernel module, not available with
  the current helper surface).

## 2. Fan mode and fan telemetry — `fan_mode` unusable; RPM readable from EC RAM

**Verified**

- `VPC2004:00/fan_mode` returns `133` (`0x85`) constantly, idle and under load.
  The kernel ABI documents `0..4`; the EC's VPC command `0x2B` leaves
  `VDAT=0x85` and never changes with profile/load. Writing it was **not**
  tested because the driver rejects restoring `0x85` (`fan_mode_store` accepts
  only 0,1,2,4) — no safe restore point via that interface.
- The real fan value is `FANS` at EC RAM offset `0x06` (DSDT `ERAX` field,
  readable via `ec_sys write_support=0` and `scripts/ec-parse.py`). Under a
  25 s CPU load: `FANS` 26→38, `CPUT` 49→82 °C; idle afterwards 33 then
  decayed. Unit unknown (cooling level or ~100-RPM units; not calibrated).
- No hwmon fan input existed in the baseline. The project's read-only
  out-of-tree module (`hwmon/ideapad_ec_hwmon.c`) now exposes `ideapad_ec`
  (`fan1_input` = `FANS × fan_scale`, default 100; `temp1_input` = `CPUT`;
  `temp2_input` = `CPUS`), verified against the EC dump (`24→2400`,
  `55→55000`, `38→38000`). It is unsigned/out-of-tree (taints kernel) and does
  not autoload; unload with the helper's `hwmon-unload`.
- Thermal profile control already works through DYTC (`platform_profile`), with
  EC `SPMO`/`FCMO` = 2/2 low-power, 0/0 balanced, 1/1 performance.

**Reconstruction leads**

- The hwmon export is implemented as the local module above; remaining work is
  upstreaming/persisting it (in-kernel patch or autoload) and calibrating the
  fan unit, which still needs a tachometer reference.
- Propose a kernel quirk hiding or fixing the legacy `fan_mode` attribute on
  this EC generation, or document that it is not a fan control.
- Manual fan-mode control does not appear to exist in the vendor ACPI/WMI
  tables; Windows ITS uses the same DYTC profiles. No manual override is worth
  building without evidence.

## 3. Touchpad EC toggle — verified physically

- Loading `ideapad_laptop.touchpad_ctrl_via_ec=1` exposes
  `VPC2004:00/touchpad`; read returns `1`, writes `0`/`1` read back correctly.
- Reloading the module with the parameter works (`reload-ideapad touchpad`),
  and reloading without it restores the default attribute set.
- Physical test 2026-12-22: with `touchpad=0` the touchpad stopped responding
  (cursor frozen while the user touched it); after `touchpad=1` it worked
  again. The ELAN input device stays in `/proc/bus/input/devices` and EC RAM
  bytes `0xa0..0xa3` do not change, so the disable is done by the EC rather
  than by removing the input device.
- Caveat: reloading `ideapad_laptop` re-registers rfkill and caused a brief
  NetworkManager Wi-Fi deauthentication (it reconnected). For permanent use,
  add `options ideapad_laptop touchpad_ctrl_via_ec=1` via `modprobe.d` and
  reboot deliberately; the toggle is not in the GUI because of the reload
  caveat.

## 4. Keyboard backlight — closed as absent on this SKU

- DSDT `HALS` never sets bit 4 (`HALS_KBD_BL_SUPPORT_BIT`); bit 5 state is 0;
  `KBLC` method is absent; `ideapad_acpi` logs "Keyboard backlight control not
  available"; no `platform::kbd_backlight` LED.
- PSREF lists both backlit and non-backlit keyboards; this unit is the
  non-backlit option. No driver work applies to this SKU.

## 5. GNOME/desktop exposure

**Verified working**

- Battery charging modes: `charge_types` transitions verified
  (`Long_Life ↔ Standard ↔ Fast`), UPower reports threshold support, and
  gnome-control-center 51.2.1 ships the Battery Charging UI. Panel not opened
  visually.
- Power Mode: power-profiles-daemon switches `platform_profile` and the EC
  thermal fields (`SPMO`/`FCMO`) correctly.
- `fn_lock` (with LED), `usb_charging`, `camera_power`: writes and readback
  verified (values restored).

**GUI instead of GNOME Settings**

- The project's GTK panel (`gui/ideapad-controls`) has **Controls** and
  **Admin** tabs: Controls has power mode, charge mode, `fn_lock`,
  `usb_charging`, `camera_power` and telemetry (battery health, EC fan,
  temperatures, BIOS/EC); Admin has the touchpad EC toggle + module-reload
  button and four safe ThinkLMI switches (`AlwaysOnUsb`, `ChargeInBattery`,
  `FoolProofFnCtrl`, `HotkeyMode`).
- There is still no GNOME Settings page for these controls; the remaining
  ThinkLMI attributes and raw EC writes stay outside the panel. `thinklmi`
  remains the generic firmware-attributes interface for the full BIOS table.
- `thinklmi` values are read; `lmi-set` writes were verified on all four
  allowlisted attributes (`AlwaysOnUsb`, `ChargeInBattery`, `FoolProofFnCtrl`,
  `HotkeyMode`): each toggled to the opposite value and restored with immediate
  readback; no BIOS password was required. Other attributes remain read-only
  through the helper.

## 6. Lenovo driver inventory — retrieved via search snippets

The official driver pages still return HTTP 403 from this network, but the
model's Windows driver list was reconstructed from search-engine snippets of
those pages and a third-party index. See
[`windows-drivers.md`](windows-drivers.md) for package IDs, versions and the
Linux mapping. Remaining gaps: Lenovo Vantage/PC Manager itself and dedicated
hotkey/energy packages were not retrieved as installers; their ACPI/WMI
interfaces are already implemented in the kernel drivers listed there.

## 7. Firmware / BIOS updates — newer BIOS exists; not flashed

See [`bios-update.md`](bios-update.md) for package contents, hashes and safety
notes.

- Installed: KYCN31WW (2024-03-18), EC 1.31.
- Latest direct package found:
  `https://download.lenovo.com/consumer/mobiles/kycn43ww.exe`
  (KYCN43WW, 2026-10-23; verified HTTP 200; Windows flasher plus
  `Rfs/Fw/IdeaPad/bios.cap`).
- `fwupdmgr get-updates` offers nothing; vendor package must be applied from
  Windows or via a supervised UEFI capsule procedure (untested, risky; a failed
  flash is not recoverable in software).
- KYCN32WW notes add "ITE PD support" in EC — directly relevant to the UCSI
  failure; KYCN41WW fixes Fn-key combinations; KYCN43WW has CVE fixes and EC
  fan-table tuning during Modern Standby.

## 8. Suspend — manual and lid-triggered verified

- Only `s2idle` is available.
- Manual `systemctl suspend -i` on kernel 7.3.9 was verified on 2026-12-22:
  s2idle entered/exited (~5.6 s total), `amd_pmc` printed "Delaying suspend by
  2.5s to avoid platform bug", the known harmless SNTM ACPI error appeared,
  and the user reported perfect resume (keyboard/touchpad working). `-i` was
  only needed because Orca held a userspace sleep inhibitor; the call also
  needs an active session for polkit.
- Lid-triggered suspend was also verified: closing/reopening the lid produced
  a second `PM: suspend entry (s2idle)` → `amd_pmc ... Delaying suspend by
  2.5s` → `PM: suspend exit` cycle (~5.5 s) and resumed with no keyboard/lid
  issues.
- Sibling 16ABR8 firmware issue: keyboard/lid stop working after s2idle;
  workarounds `i8042.nopnp` and an `amd_pmc` suspend delay. `i8042.nopnp` is
  already on this command line (`linux618` 6.18.68 is installed as fallback).
- Report for 15ABR8 (`amd_pmc-ideapad#5`): on kernel 7.3.8 with BIOS KYCN43WW,
  manual suspend worked but lid-triggered suspend left the keyboard dead;
  kernel 6.18.68 LTS worked. That regression did not reproduce here on BIOS
  KYCN31WW / kernel 7.3.9.
- Touchscreen wake-GPIO quirk for 82XM (`GTCH7503:00@10`, mainline commit
  `8d37f20173a2`) applies to touchscreen SKUs; this unit is non-touch.

## 9. Unbound WMI interfaces — mapped, not blocking

- WMI1 GUIDs `98479A64…`, `6A4B54EF…`, `74F1EBB6…`, `7EEF04FF…`, `8ADB159E…`,
  `2651D9FD…`, `7364651A…` are Lenovo BIOS WMI methods `WMA1`…`WMA7` (same
  `ITEM`/`VSEL` BIOS-setting table of 38 entries). See
  [`wmi-bios.md`](wmi-bios.md) for the GUID map and full settings list.
  ThinkLMI covers 19 attributes; the other entries (FastBoot, camera/microphone/
  Bluetooth/USBPort toggles, etc.) are not exposed. Exposing them would need a
  dedicated WMI driver and is optional.
- WMI4 `C3A03776-51AC-49AA-AD0F-F2F7D62C3F3C` exposes battery maker/HwId/date
  (cosmetic; kernel battery sysfs already has model/manufacturer).
- No missing hardware control was found behind these interfaces.

## 10. Audio — mic quirk present; speaker tuning missing

- Upstream `snd_hda_codec_realtek` has `ALC269_FIXUP_LIMIT_INT_MIC_BOOST` for
  subsystem `17aa:3862` ("Lenovo IdeaPad Slim 3 15ABR8"); mixer shows Internal
  Mic Boost limited to 0–1.
- Speakers are flat vs Windows Dolby Access processing (community request
  `linux-thinkpad-speaker-improvements#20`). No Linux tuning profile exists;
  capturing the Dolby impulse response needs real Windows on this hardware
  (a VM does not expose the real ALC257/Dolby path). Plan recorded in
  [`future-work.md`](future-work.md#1-speaker-tuning--dolby-impulse-response-needs-real-windows).

## 11. ACPI AC-adapter uevents on kernel 7.3 — verified working here

A kernel 7.3 regression was reported for ACPI `ACPI0003` adapters on other
machines (no `change` uevent, UPower stuck on AC). A physical unplug/replug
test on this 82XM under 7.3.9 emitted the expected events: `BAT0 change
(Discharging)` + `ADP0 change ONLINE=0`, then `ADP0 change ONLINE=1` +
`BAT0 change (Not charging)`; UPower updated its AC record within seconds.
Not affected on this unit/BIOS.

## Already provided — not gaps

- **Power profiles** via DYTC v4/v5 (`ideapad_laptop` + power-profiles-daemon):
  verified low-power/balanced/performance and EC SPMO/FCMO values. **Fn+Q**
  was verified physically: each press cycles `platform_profile`
  (balanced→performance→low-power) and the GNOME power-mode icon follows.
- **Battery modes**: verified transitions; conservation and rapid charge are
  mutually exclusive in the driver.
- **Exposed controls**: Fn Lock + LED, camera power, USB always-on charging,
  rfkill for Wi-Fi/BT, backlight, lid/power button, touchpad, Wi-Fi/BT/audio/
  webcam/card reader, TPM.
- **Sensors**: CPU/GPU/NVMe/ACPI temperatures and power; fan speed only via EC
  RAM (`FANS`), see §2.
