#!/usr/bin/env bash
# Run from any directory. Pass --display for native input and rendering.
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --import
for script in *.gd test/*.gd; do
  godot --headless --check-only --script "$script"
done
runner=(-s addons/gdUnit4/bin/GdUnitCmdTool.gd -a test)
if [[ ${1:-} == --display ]]; then
  godot "${runner[@]}"
else
  godot --headless "${runner[@]}" --ignoreHeadlessMode
fi
