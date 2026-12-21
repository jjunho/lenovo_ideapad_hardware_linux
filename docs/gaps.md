# Missing and unverified controls

Each item separates what was measured from what is still a lead. Nothing on the
machine was changed during the baseline.

## 1. USB-C PD / Type-C control (UCSI) — missing

**Verified evidence**

- `ucsi_acpi USBC000:00: error -ECOMM: PPM init failed` at boot.
- `/sys/class/typec/` is empty; no Type-C port/partner/Power Delivery objects.
- `i2c i2c-8: SMBus Timeout! Failed reset ...` occurs about 0.7 s before the
  UCSI failure on the PIIX4 SMBus port 0.
- ACPI device `USBC000:00` exists (`/sys/bus/acpi/devices/USBC000:00`).

**Why it matters**

The Lenovo PSREF spec lists one USB-C 3.2 Gen 1 port supporting data, USB PD
45–65 W and DisplayPort 1.2. Without a working UCSI PPM, the kernel cannot
negotiate PD/role-switch/alternate modes.

**Reconstruction leads (not yet done)**

- Dump ACPI tables and disassemble `USBC000` (`_DSM`, `_CRS`, related SSDT) to
  see what the PPM call expects; compare with the working SMBus path.
- Find the Windows driver package for USBC000 (AMD/Lenovo UCSI or USB4 stack)
  and compare its ACPI/EC sequence with the Linux `ucsi_acpi` driver.
- Check whether a newer Lenovo BIOS/EC update (current KYCN31WW, 2024-03-18)
  fixes the PPM init or the i2c-8 timeout.
- Test the physical port: does USB-C data work? Does charging via USB-C work?
  Does a DP adapter work? (Separate from software control.)
- Root/ACPI dump is required; see the safety note in `AGENTS.md`.

## 2. Fan mode and fan telemetry — anomalous

**Verified evidence**

- `VPC2004:00/fan_mode` reads `133`.
- The kernel ABI documents four modes for this attribute: `0` Super Silent,
  `1` Standard, `2` Dust Cleaning, `4` Efficient Thermal Dissipation. The
  upstream `fan_mode_store` accepts `0..4` except `3`.
- The attribute appears because `read_ec_data(VPCCMD_R_FAN)` succeeded; the
  driver has no semantics for the value `133`.
- No fan tachometer/RPM in `/sys/class/hwmon`.

**Reconstruction leads**

- Read `/sys/kernel/debug/ideapad/status` and `cfg` as root (raw CFG/HALS/GBMD
  values and feature flags), then test writing `0`, `1`, `2`, `4` to
  `fan_mode` with a restore value and observe behavior/readback.
- Disassemble the DSDT/EC methods around `VPC0` and opcode `0x2B` to decode what
  the EC returns (`133 = 0x85` looks like a bitfield/speed value, not a mode).
- If the EC exposes fan speed, add a hwmon/EC readout or a small helper; if
  `fan_mode` cannot work on this model, propose a kernel quirk hiding it.
- Thermal management through `platform_profile` (DYTC) already works; this gap
  is the raw fan-mode attribute and telemetry, not the Fn+Q/performance profile.

## 3. Touchpad EC toggle — unverified

- The `touchpad` sysfs attribute is hidden unless the module is loaded with
  `ideapad_laptop.touchpad_ctrl_via_ec=1`.
- The WMI keymap in `ideapad-laptop` maps touchpad toggle (`0x29` →
  `KEY_TOUCHPAD_TOGGLE`); whether the physical Fn key on this keyboard sends it
  and whether the EC actually disables the touchpad is untested.
- Test: enable the parameter, read/write `touchpad`, press the Fn toggle (if
  present), check `libinput`/GNOME behavior. Record the result.

## 4. Keyboard backlight — not available on this unit

- `ideapad_acpi VPC2004:00: Keyboard backlight control not available`.
- No `platform::kbd_backlight` LED. The driver only registers it when the EC
  HALS bit `HALS_KBD_BL_SUPPORT_BIT` is set or `KBLC` reports a supported type.
- PSREF lists both "LED backlight" and "Non-backlight" keyboard options, so
  this is probably the SKU without backlight.
- Check physically: are the keys backlit / does Fn+Space do anything? If the
  unit *does* have a backlight, reverse-engineering the EC HALS/KBLC path is
  needed; if not, close the item as hardware-absent.

## 5. GNOME/desktop exposure of existing sysfs controls

**Already exposed by GNOME/UPower**

- Power Mode: low-power / balanced / performance via power-profiles-daemon
  (`platform_profile`) — verified through `powerprofilesctl`.
- Battery Charging: `gnome-control-center` 51.2.1 has the
  `Maximize Charge` / `Preserve Battery Health` UI backed by UPower's
  `ChargeThreshold*` properties (UPower reports support); not visually opened
  in the baseline. Writing Fast/Standard/Long_Life through `charge_types`
  should be verified (driver keeps rapid-charge and conservation mutually
  exclusive).

**No desktop UI**

- `fn_lock`, `usb_charging`, `camera_power` (sysfs root-only), `fan_mode`, and
  the `thinklmi` BIOS attributes have no GNOME Settings page.
- Possible reconstructions: a small CLI/helper or a GNOME Quick Settings
  extension; polkit/udev rules so the active user can write the attributes
  after the interfaces are verified. `thinklmi` is already a generic
  firmware-attributes interface and may be enough for BIOS-level switches
  (`HotkeyMode`, `FoolProofFnCtrl`, `AlwaysOnUsb`, `SecureBoot`, ...).

## 6. Lenovo Windows driver list — not retrieved yet

- Canonical Lenovo page for the model:
  `https://pcsupport.lenovo.com/us/en/products/laptops-and-netbooks/ideapad-s-series-netbooks/slim-3-15abr8/82xm/82xm0088rk/downloads/driver-list`
- Requests from this network returned HTTP 403 (Akamai "Access Denied") for
  `pcsupport.lenovo.com`, `support.lenovo.com`, regional paths, the v4 API, and
  a reader proxy. A browser session on another network may work.
- Search results also mention disk images ("Lenovo Ubuntu OEM image") for some
  Lenovo platforms; not checked against 82XM.
- Next step: inventory the Windows driver list (BIOS/EC, audio, chipset, GPU,
  Wi-Fi/BT, card reader, camera, Lenovo Vantage/hotkey/power packages), match
  each to the in-kernel driver or missing feature, and extract ACPI/WMI calls
  from the Lenovo packages where relevant (not yet done).

## 7. Firmware / BIOS updates — unverified

- `fwupdmgr get-updates` offers no updates; the LVFS device query returned 403.
- Lenovo delivers BIOS updates through a Windows utility or bootable image for
  IdeaPads; whether the current BIOS (KYCN31WW, 2024-03-18) is the latest is
  unknown.
- Reconstruction lead: obtain the vendor BIOS package, check the release
  notes/EC changes, and see whether it can be applied from Linux (capsule/ESP
  update or manual UEFI flashing) with a recoverable plan.

## 8. Suspend — not tested; known sibling issue

- Only `s2idle` is available.
- A 2026 report for the 16ABR8 sibling describes a firmware bug where keyboard
  and lid switch stop working after s2idle; `i8042.nopnp` and an `amd_pmc`
  suspend delay are the documented workarounds. On this 15ABR8, `i8042.nopnp`
  is already present, and the amd_pmc delay is not confirmed as needed.
- Do not trigger suspend on a work session without a reboot plan; test only
  when asked.

## 9. Unbound WMI devices — candidate reverse-engineering surface

Nine WMI devices have no driver bound (GUIDs in `docs/state.md`). They may
belong to Lenovo services (hotkey utilities, battery/EC, camera, etc.) or be
unused. Decoding their ACPI `_DSM`/WMI mappings is a way to find vendor
functions that have no Linux interface yet. This is exploratory; check whether
each GUID already has a known driver/mainline user before writing anything.

## Already provided — not gaps

- **Power profiles** via DYTC v4 (`ideapad_laptop.allow_v4_dytc=1`) with GNOME
  Power Mode; Fn+Q handling is present in `ideapad_wmi` (key not exercised).
- **Battery modes**: `charge_types` = `Fast Standard [Long_Life]`; conservation
  and rapid charge are mutually exclusive in the driver; UPower reports
  threshold support. Toggling was not exercised in the baseline.
- **Exposed controls**: Fn Lock (`fn_lock` + `platform::fnlock` LED), camera
  power, USB always-on charging, rfkill for Wi-Fi/BT, backlight, lid and power
  button, touchpad, Wi-Fi/BT/audio/webcam/card reader, TPM. These read back
  sane values; writes and key presses were not exercised one by one.
- **Sensors**: temperatures/power for CPU, GPU, NVMe, ACPI; **no fan RPM**
  (tracked above).
