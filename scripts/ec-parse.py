#!/usr/bin/env python3
"""Decode selected EC shared-RAM fields of the IdeaPad Slim 3 15ABR8 (82XM).

Input: the raw 256-byte EC RAM dump from `ec_sys` (write_support=0), e.g.
  sudo dd if=/sys/kernel/debug/ec/ec0/io bs=256 count=1 status=none | scripts/ec-parse.py
or the output of `lenovo-ideapad-hw ec-dump`.

Field offsets/widths were parsed from DSDT.dsl OperationRegion ERAX
(SystemMemory 0xFE00D400) and match the ec_sys dump byte-for-byte as far as
tested. Units are not documented by Lenovo; FANS tracks CPU temperature under
load (observed 26 idle -> 38 while CPUT reached 82 C) and is probably a
cooling level or 100-RPM units, not a calibrated tachometer.
"""
import sys

FIELDS = {
    # name: (bit offset, width)
    "FANS": (48, 8),
    "SPMO": (232, 8),
    "FCMO": (256, 8),
    "KBLO": (1104, 1),
    "UCHE": (1105, 1),
    "CIBM": (1110, 1),
    "TPDV": (1112, 3),
    "QCHO": (1120, 1),
    "QCBX": (1127, 1),
    "TPAD": (1290, 1),
    "HKDB": (1291, 1),
    "ADPI": (1308, 2),
    "ADPT": (1311, 1),
    "CPUT": (1408, 8),
    "CPUS": (1416, 8),
    "PLVL": (1404, 4),
    "BTSM": (84, 1),
    "CDMB": (82, 1),
    "ESMC": (592, 1),
    "FAN1": (1372, 1),
    "FAN2": (1373, 1),
    "FAOK": (1374, 1),
}


def extract(data: bytes, bit: int, width: int) -> int:
    byte = bit // 8
    shift = bit % 8
    nbytes = (shift + width + 7) // 8
    raw = int.from_bytes(data[byte : byte + nbytes], "little") >> shift
    return raw & ((1 << width) - 1)


def main() -> int:
    if len(sys.argv) > 1:
        with open(sys.argv[1], "rb") as fh:
            data = fh.read()
    else:
        data = sys.stdin.buffer.read()
    if len(data) < 256:
        print(f"expected at least 256 bytes, got {len(data)}", file=sys.stderr)
        return 1
    for name, (bit, width) in FIELDS.items():
        value = extract(data, bit, width)
        print(f"{name}={value}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
