#!/usr/bin/env bash
# One-time installation of the project-scoped root helper.
# Run from the repository: sudo bash scripts/install-root-helper.sh
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
	printf 'run as root: sudo bash scripts/install-root-helper.sh\n' >&2
	exit 1
fi

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
helper_src=$repo_dir/scripts/lenovo-ideapad-hw
sudoers_src=$repo_dir/scripts/sudoers.lenovo-ideapad-hw

[ -f "$helper_src" ] || { printf 'missing %s\n' "$helper_src" >&2; exit 1; }
[ -f "$sudoers_src" ] || { printf 'missing %s\n' "$sudoers_src" >&2; exit 1; }

install -o root -g root -m 0755 "$helper_src" /usr/local/sbin/lenovo-ideapad-hw
install -o root -g root -m 0440 "$sudoers_src" /etc/sudoers.d/lenovo-ideapad-hardware-linux

module_dir=/usr/local/lib/lenovo-ideapad-hw
module_src=$repo_dir/hwmon/ideapad_ec_hwmon.ko
install -d -o root -g root -m 0755 "$module_dir"
if [ -f "$module_src" ]; then
	install -o root -g root -m 0644 "$module_src" "$module_dir/ideapad_ec_hwmon.ko"
	printf 'Installed EC hwmon module at %s/ideapad_ec_hwmon.ko\n' "$module_dir"
else
	printf 'Note: %s not built; run make -C hwmon and rerun this installer for the hwmon module.\n' "$module_src"
fi

visudo -c

# ACPI disassembly and I2C diagnostics used by the project.
exec pacman -S --needed --noconfirm acpica i2c-tools
