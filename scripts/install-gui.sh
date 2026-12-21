#!/usr/bin/env bash
# User-level installer for the IdeaPad Controls GUI. No root required.
# Run from the repository: bash scripts/install-gui.sh
set -euo pipefail

repo_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
bin_dir="$HOME/.local/bin"
apps_dir="$HOME/.local/share/applications"
icon_dir="$HOME/.local/share/icons/hicolor/scalable/apps"

mkdir -p "$bin_dir" "$apps_dir" "$icon_dir"

install -m 0755 "$repo_dir/gui/ideapad-controls" "$bin_dir/ideapad-controls"
install -m 0644 \
	"$repo_dir/gui/io.github.jjunho.IdeaPadControls.svg" \
	"$icon_dir/io.github.jjunho.IdeaPadControls.svg"

desktop_tmp=$(mktemp)
trap 'rm -f "$desktop_tmp"' EXIT
sed "s|@EXEC@|$bin_dir/ideapad-controls|g" \
	"$repo_dir/gui/io.github.jjunho.IdeaPadControls.desktop.in" > "$desktop_tmp"
install -m 0644 \
	"$desktop_tmp" \
	"$apps_dir/io.github.jjunho.IdeaPadControls.desktop"

if command -v desktop-file-validate >/dev/null 2>&1; then
	desktop-file-validate "$apps_dir/io.github.jjunho.IdeaPadControls.desktop"
fi
if command -v update-desktop-database >/dev/null 2>&1; then
	update-desktop-database "$apps_dir" >/dev/null 2>&1 || true
fi

printf 'Installed IdeaPad Controls at %s\n' "$bin_dir/ideapad-controls"
printf 'Desktop entry: %s\n' "$apps_dir/io.github.jjunho.IdeaPadControls.desktop"
printf 'Note: writing controls needs the root helper; see scripts/install-root-helper.sh.\n'
