# Lenovo WMI BIOS settings (DSDT analysis)

The DSDT declares three WMI devices (`PNP0C14`):

| Device | `_UID` | GUIDs (`_WDG`) | Driver bound |
|---|---|---|---|
| `WMI1` | `1` | 8 entries | `think-lmi` binds `51F5230E-9677-46CD-A1CF-C0B23EE34DB7` (object ID `0x3041`); the other 7 are unbound |
| `WMIU` | `"LSK20"` | 3 entries | `lenovo_wmi_hotkey_utilities` (`CE6C0974…`), `ideapad_wmi` (`8FC0DE0C…`), `wmi-bmof` |
| `WMI4` | `4` | 2 entries | unbound `C3A03776-51AC-49AA-AD0F-F2F7D62C3F3C` (battery maker/HwId/date via `WQAD`), `wmi-bmof` |

## WMI1 GUIDs and methods

Object IDs are the two ASCII bytes little-endian (`0x3141` = `"A1"`), matching
the Lenovo BIOS WMI methods `WQA0`/`WMA1`…`WMA7`/`WQA5`:

| GUID | Method (`A?`) |
|---|---|
| `51F5230E-9677-46CD-A1CF-C0B23EE34DB7-5` | `A0` → `WQA0` (bound to think-lmi) |
| `98479A64-33F5-4E33-A707-8E251EBBC3A1-6` | `A1` → `WMA1` |
| `6A4B54EF-A5ED-4D33-9455-B0D9B48DF4B3-7` | `A2` → `WMA2` |
| `74F1EBB6-927A-4C7D-95DF-698E21E80EB5-8` | `A3` → `WMA3` |
| `7EEF04FF-4328-447C-B5BB-D449925D538D-9` | `A4` → `WMA4` |
| `8ADB159E-1E32-455C-BC93-308A7ED98246-10` | `A5` → `WQA5` |
| `2651D9FD-911C-4B69-B94E-D0DED5963BD7-11` | `A6` → `WMA6` |
| `7364651A-132F-4FE7-ADAA-40C6C7EE2E3B-12` | `A7` → `WMA7` |

All of them operate the same `ITEM`/`VSEL` table in the DSDT (38 settings).
`think-lmi` already exposes the 19 supported attributes under
`/sys/class/firmware-attributes/thinklmi/attributes/`; the remaining 7 GUIDs
are unused on Linux.

## Settings table (38 `ITEM` entries)

Exposed via think-lmi (19): `AlwaysOnUsb`, `AMDPlatformSecurityProcessor`,
`AMDSVMTechnology`, `BiosBackFlash`, `BootMode`, `BootOrder`, `BootPriority`,
`ChargeInBattery`, `FlipBoot`, `FoolProofFnCtrl`, `HotkeyMode`,
`IntelHyperThreading`, `PxeBootPriority`, `PxeBootToLAN`,
`SATAControllerMode`, `SecureBoot`, `USBBoot`, `USBLegacy`, `WirelessLAN`.

Also present in the DSDT table but **not exposed** by think-lmi on this
firmware (candidate for a future WMI driver):

`PowerBeep`, `IntelVtd`, `FastBoot`, `ESATABoot`, `EthernetLAN`,
`WirelessWAN`, `Bluetooth`, `USBPort`, `MemoryCardSlot`, `SmartCardSlot`,
`IntegratedCamera`, `Microphone`, `FingerprintReader`, `Thunderbolt`, `NFC`,
`PowerOnPassword`, `ClearUserPassword`, `SecurityChip` (plus a duplicate
`BiosBackFlash ` entry with a trailing space).

Most entries use `Disable`/`Enable`; special value lists in `VSEL`:
`SATAControllerMode` (AHCI/RAID), `BootMode` (LegacySupport/UEFI),
`BootPriority` (UEFIFirst/LegacyFirst), `ClearUserPassword` (`Enter`),
`SecureBoot`/`BiosBackFlash` (enable-style with empty first entry).

## Status

- Read-only values for the think-lmi attributes are in
  [`state.md`](state.md); safe writes verified for the four helper-allowlisted
  attributes (`AlwaysOnUsb`, `ChargeInBattery`, `FoolProofFnCtrl`,
  `HotkeyMode`).
- Exposing the hidden 18 settings would require a dedicated WMI/ACPI driver or
  a whitelist extension in `think-lmi`; none was attempted. They are BIOS
  configuration switches, not missing runtime hardware controls.
