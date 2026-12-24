#!/usr/bin/env bash
# Lays the bike paths (data/park/bike_paths.json) and paints them into the
# ground of the areas they run through, over the pictures as they stand in
# git, with nothing else on them disturbed. From the project's folder:
#
#     tools/bikes/repaint.sh [WORK_DIR] [area ...]
#
# The areas' scenes and pictures should be as they are in HEAD to begin with:
# the ground is painted once from those tiles and once with the paths laid,
# and only what differs is laid over the picture.
set -euo pipefail
cd "$(dirname "$0")/../.."
work="${1:-/tmp/bike_paths}"
shift || true
areas=("$@")
if [ ${#areas[@]} -eq 0 ]; then
	mapfile -t areas < <(python3 -c 'import json; print("\n".join(json.load(open("data/park/bike_paths.json"))["areas"]))')
fi
mkdir -p "$work"/{was,now,old,new}
godot --headless --path . res://tools/art32/ground32/dump.tscn -- "$work/was" "${areas[@]}"
python3 tools/bikes/lay_bike_paths.py
godot --headless --path . res://tools/art32/ground32/dump.tscn -- "$work/now" "${areas[@]}"
for area in "${areas[@]}"; do
	printf '%s\n' "$work/was $work/old $area" "$work/now $work/new $area"
done | xargs -P 4 -L 1 sh -c 'python3 tools/art32/ground32/paint.py --out "$1" "$0" "$2"'
python3 tools/bikes/composite.py "$work/old" "$work/new" "$work/now"
python3 - "$work/now" "${areas[@]}" <<'PY' | xargs python3 tools/normals/normals.py
import json, sys
for area in sys.argv[2:]:
    print(json.load(open(f"{sys.argv[1]}/{area}.json"))["ground"].replace("res://", ""))
PY
python3 tools/perf/water_cells.py
godot --headless --path . --import
