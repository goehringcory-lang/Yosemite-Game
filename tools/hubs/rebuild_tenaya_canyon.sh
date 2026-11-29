#!/usr/bin/env bash
# Rebuilds Tenaya Canyon and Snow Creek (tools/hubs/build_tenaya_canyon.gd)
# onto the 32px grid: runs the 16px builder, upgrades the ground PNGs it drew,
# migrates the scenes to 32px, restores shared art untouched, paints native
# 32px ground, dresses wild ground clutter, makes normal maps and water
# cells, and re-imports.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_tenaya_canyon.sh
#
# Tenaya Canyon's wall is Crow's Camp's painting (already 32px): not redrawn.
# The Python steps need Pillow and numpy.
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
ids=(tenaya_canyon snow_creek)
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

"$GODOT" --headless --path . res://tools/hubs/build_tenaya_canyon.tscn

mine=()
scenes=()
for id in "${ids[@]}"; do
	mine+=("assets/sprites/ahwahnee/ground_${id}.png")
	scenes+=("scenes/regions/${id}.tscn")
done
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for scene in "${scenes[@]}"; do
	"$PYTHON" tools/art32/migrate_built.py "$scene" --fresh "${mine[@]}"
done

# Restore any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump" "${ids[@]}"
"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump" "${ids[@]}"
"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- "${ids[@]}"
"$PYTHON" tools/normals/normals.py "${mine[@]}"

# water_cells.json: only these grounds change.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" "${mine[@]}" <<'PY'
import json, sys
keys = ["res://" + p for p in sys.argv[2:]]
new = json.load(open("data/park/water_cells.json"))
old = json.load(open(sys.argv[1]))
for key in keys:
	if key in new["grounds"]:
		old["grounds"][key] = new["grounds"][key]
old["grounds"] = dict(sorted(old["grounds"].items()))
open("data/park/water_cells.json", "w").write(json.dumps(old, separators=(",", ":")) + "\n")
PY

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
echo "== Done rebuilding Tenaya Canyon and Snow Creek"
