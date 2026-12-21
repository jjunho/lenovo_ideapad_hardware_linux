#!/usr/bin/env bash
# Read-only state capture for Lenovo IdeaPad 15ABR8 (82XM) on Linux.
# No root required. Redact identifiers before attaching output to an issue.
set -u

section() { printf '\n## %s\n\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }
show_file() {
	local f="$1"
	if [ -r "$f" ]; then
		printf '%s: %s\n' "${f##*/}" "$(tr '\n' ' ' < "$f" 2>/dev/null)"
	elif [ -e "$f" ]; then
		printf '%s: (unreadable)\n' "${f##*/}"
	fi
}

section "System"
printf 'kernel: %s\n' "$(uname -r 2>/dev/null)"
if [ -r /etc/os-release ]; then
	# shellcheck disable=SC1091
	. /etc/os-release
	printf 'os: %s\n' "${PRETTY_NAME:-unknown}"
fi
have gnome-shell && printf 'gnome-shell: %s\n' "$(gnome-shell --version 2>/dev/null)"
if have pacman; then
	pacman -Q 2>/dev/null |
		grep -E '^(linux[0-9]*|gnome-control-center|power-profiles-daemon|upower|fwupd) ' || true
fi
# Relevant kernel options only (drop root= and other machine-specific values).
printf 'cmdline: '
tr ' ' '\n' < /proc/cmdline 2>/dev/null |
	grep -E '^(ideapad_laptop\.|i8042\.|iommu=|disable_aspm|amd_pmc|transparent_hugepage|zswap)' |
	tr '\n' ' '
printf '\n'

section "DMI"
for f in sys_vendor product_name product_version board_name bios_version bios_date ec_firmware_release; do
	show_file "/sys/class/dmi/id/$f"
done

section "PCI / USB"
have lspci && lspci -nn 2>/dev/null
have lsusb && lsusb 2>/dev/null

section "ideapad platform device (VPC2004:00)"
base=/sys/bus/platform/devices/VPC2004:00
if [ -d "$base" ]; then
	for a in camera_power conservation_mode fan_mode fn_lock usb_charging touchpad; do
		if [ -e "$base/$a" ]; then
			printf '%s: %s\n' "$a" "$(cat "$base/$a" 2>/dev/null || echo '(unreadable)')"
		else
			printf '%s: (absent)\n' "$a"
		fi
	done
	for f in "$base"/platform-profile/platform-profile-*/name \
		"$base"/platform-profile/platform-profile-*/profile \
		"$base"/platform-profile/platform-profile-*/choices; do
		[ -r "$f" ] || continue
		printf '%s: %s\n' "${f##*/}" "$(tr '\n' ' ' < "$f")"
	done
else
	echo "VPC2004:00 not present"
fi
if [ -d /sys/module/ideapad_laptop/parameters ]; then
	for f in /sys/module/ideapad_laptop/parameters/*; do
		[ -r "$f" ] || continue
		printf 'param %s=%s\n' "${f##*/}" "$(cat "$f" 2>/dev/null)"
	done
fi

section "Power profiles"
show_file /sys/firmware/acpi/platform_profile
show_file /sys/firmware/acpi/platform_profile_choices
have powerprofilesctl && {
	printf 'powerprofilesctl get: %s\n' "$(powerprofilesctl get 2>/dev/null)"
	powerprofilesctl list 2>/dev/null
}

section "Battery"
for p in /sys/class/power_supply/BAT*; do
	[ -d "$p" ] || continue
	printf 'battery: %s\n' "${p##*/}"
	for f in charge_types status capacity energy_full energy_full_design cycle_count; do
		if [ -r "$p/$f" ]; then
			printf '  %s: %s\n' "$f" "$(tr '\n' ' ' < "$p/$f")"
		elif [ -e "$p/$f" ]; then
			printf '  %s: (unreadable)\n' "$f"
		else
			printf '  %s: (absent)\n' "$f"
		fi
	done
done
if have upower && have busctl; then
	bat=$(upower -e 2>/dev/null | grep -m1 'battery' || true)
	if [ -n "$bat" ]; then
		busctl --system introspect org.freedesktop.UPower "$bat" 2>/dev/null |
			grep -E '\.(Charge|Capacity|EnergyFull)' || true
	fi
fi

section "LEDs"
for l in /sys/class/leds/*; do
	[ -e "$l" ] && basename "$l"
done

section "Backlight"
for b in /sys/class/backlight/*; do
	[ -d "$b" ] || continue
	printf '%s: ' "${b##*/}"
	for f in max_brightness brightness actual_brightness type; do
		[ -r "$b/$f" ] && printf '%s=%s ' "$f" "$(cat "$b/$f")"
	done
	printf '\n'
done

section "rfkill"
have rfkill && rfkill list 2>/dev/null

section "Sensors"
have sensors && sensors 2>/dev/null

section "Input devices"
[ -r /proc/bus/input/devices ] &&
	grep -E '^(N: Name=|S: Sysfs=)' /proc/bus/input/devices 2>/dev/null

section "Sound cards"
[ -r /proc/asound/cards ] && cat /proc/asound/cards

section "WMI devices"
for d in /sys/bus/wmi/devices/*; do
	[ -e "$d" ] || continue
	drv=$(readlink "$d/driver" 2>/dev/null || true)
	printf '%s: %s\n' "${d##*/}" "${drv##*/}"
done

section "thinklmi attributes"
attr_dir=/sys/class/firmware-attributes/thinklmi/attributes
if [ -d "$attr_dir" ]; then
	for a in "$attr_dir"/*; do
		[ -d "$a" ] || continue
		printf '%s' "${a##*/}"
		if [ -r "$a/current_value" ]; then
			printf ': %s' "$(cat "$a/current_value" 2>/dev/null)"
		else
			printf ': (unreadable)'
		fi
		[ -r "$a/possible_values" ] && printf ' [%s]' "$(tr ';' ' ' < "$a/possible_values")"
		printf '\n'
	done
else
	echo "thinklmi interface not present"
fi

section "Suspend modes"
show_file /sys/power/mem_sleep

section "Relevant kernel log"
if have journalctl; then
	journalctl -k -b -o cat --no-pager 2>/dev/null |
		grep -iE 'ideapad|VPC2004|ucsi|USBC000|typec|i2c-8|ELAN06FA|Keyboard backlight|DYTC' |
		grep -vE '^(Command line|Kernel command line|Hostname set to)' |
		head -60 ||
		true
fi
