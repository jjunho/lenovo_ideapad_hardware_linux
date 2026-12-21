# Future work

Pending, complex or hardware-dependent tasks for the 82XM on Linux.

## 1. Speaker tuning / Dolby impulse response (needs real Windows)

Goal: capture the Dolby Access/Realtek speaker processing impulse response on
this hardware and reproduce it with EasyEffects Convolver.

**A virtual machine is not suitable:** the guest sees an emulated audio device,
not the ALC257/subsystem `17aa:3862`, so the Realtek driver/Dolby APO processing
and the physical speaker path are not the ones being measured; the resulting
`.irs` would be wrong. The Lenovo BIOS updater also cannot flash real BIOS/EC
from a VM.

Plan:
1. Boot real Windows on this laptop via **Windows-to-Go** (external SSD/USB) or
   temporary dual boot; keep Linux partitions untouched/backed up.
2. Install Lenovo's Realtek Audio Driver + Dolby Access for 15ABR8; verify
   Dolby effects change the speaker output.
3. Follow the impulse-response capture method from
   `shuhaowu/linux-thinkpad-speaker-improvements` (Audacity + WASAPI loopback,
   `impulse48khz-2sec.wav`, export `.irs`).
4. Copy `.irs` to Linux; tune with EasyEffects Convolver (preset only when
   internal speakers are active; keep headphones neutral).

The kernel already carries `ALC269_FIXUP_LIMIT_INT_MIC_BOOST` for `17aa:3862`;
that only handles internal mic boost, not speaker EQ.

## 2. UCSI kernel workaround (needs build/load of a patched module)

Current state: `SET_NOTIFICATION_ENABLE` fails with `CC_COMMUNICATION_ERR`
(0x10), aborting `ucsi_init()`; `/sys/class/typec` is empty. Firmware PD
charging, USB-C data and charging already work without Linux UCSI; the gap is
Linux visibility/control (roles, PD, alt-modes, UPower source).

Idea: patch `typec_ucsi`/`ucsi` to ignore the `SET_NOTIFICATION_ENABLE` error,
continue init and poll CCI instead of relying on notifications. Requires kernel
source matching 7.3.9, building an unsigned out-of-tree module, loading it as
root and checking whether `GET_CAPABILITY`/connector commands return sane data
(debugfs payloads were partly stale before). Reversible by unloading the module
or rebooting; risky if the firmware state is inconsistent.

Reference: `drivers/usb/typec/ucsi/ucsi.c` `ucsi_init()`, `ucsi_acpi.c` `_DSM`
UUID `6f8398c2-7ca4-11e4-ad36-631042b5008f`, SSDT `UsbCTabl` (EC mailbox).

## 3. DisplayPort alt-mode over USB-C (needs adapter/monitor)

HDMI second monitor works (owner's routine use; DRM has `HDMI-A-1`, `DP-1`,
`eDP-1`). USB-C DisplayPort alt-mode (`DP-1`) was not testable without a
USB-C→DP/HDMI adapter or USB-C monitor; test when available.

## 4. Optional follow-ups

- Calibrate `FANS` (and the hwmon `fan_scale`) against a known tachometer; the
  current 100× scale is an uncalibrated estimate.
- Upstream/persist the EC hwmon module (`hwmon/ideapad_ec_hwmon.c`): currently
  an unsigned out-of-tree module that taints the kernel and does not autoload.
- Propose a kernel quirk hiding or fixing the legacy `fan_mode` attribute
  (reads constant `0x85`; ABI expects 0/1/2/4; writes were not tested).
- Expose the hidden WMI BIOS settings (`FastBoot`, camera/mic/Bluetooth/USB
  toggles, etc.) via a dedicated driver if ever needed; see
  [`wmi-bios.md`](wmi-bios.md).
- Re-check whether a newer BIOS/EC (KYCN43WW or later) changes UCSI behaviour;
  flashing was explicitly excluded from the current work (see
  [`bios-update.md`](bios-update.md)).
