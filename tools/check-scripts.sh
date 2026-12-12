#!/usr/bin/env bash
# Audit every GDScript, including the vendored editor and test tools.
set -euo pipefail
cd "$(dirname "$0")/.."
godot --headless --import
count=0
while IFS= read -r -d '' script; do
  printf 'Checking %s\n' "$script"
  git ls-files --error-unmatch "$script.uid" >/dev/null
  godot --headless --check-only --script "$script"
  count=$((count+1))
done < <(git ls-files -z '*.gd')
echo "$count scripts parsed, all UID sidecars tracked"
