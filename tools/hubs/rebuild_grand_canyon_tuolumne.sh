#!/usr/bin/env bash
# Rebuilds the Grand Canyon of the Tuolumne and Pate Valley onto the 32px grid:
# runs their 16px builders, upgrades their generated PNGs, migrates the scenes
# to 32px, restores shared art untouched, paints native 32px ground with
# tools/art32/ground32/paint.py, dresses wild ground clutter, generates normal
# maps and water cells, and re-imports.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_grand_canyon_tuolumne.sh
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

# The falls and the waterwheels, painted natively at 32px (the builder lays them).
"$PYTHON" tools/hubs/tuolumne_canyon_water.py

"$GODOT" --headless --path . res://tools/hubs/build_grand_canyon_tuolumne.tscn

mine=(
	assets/sprites/ahwahnee/ground_grand_canyon_tuolumne.png
	assets/sprites/valley/grand_canyon_tuolumne_wall.png
	assets/sprites/ahwahnee/ground_pate_valley.png
	assets/sprites/valley/pate_valley_wall.png
	assets/sprites/tuolumne_canyon/*.png
)
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for scene in scenes/regions/grand_canyon_tuolumne.tscn scenes/regions/pate_valley.tscn; do
	"$PYTHON" tools/art32/migrate_built.py "$scene" --fresh "${mine[@]}"
done

# Restore any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

# Paint native 32px ground for both.
for id in grand_canyon_tuolumne pate_valley; do
	"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump_$id" "$id"
	"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump_$id" "$id"
done

# Dress wild ground clutter.
"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- grand_canyon_tuolumne pate_valley

# Paint normal maps for all generated region art.
"$PYTHON" tools/normals/normals.py "${mine[@]}"

# Update water_cells.json for the new ground only.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" <<'PY'
import json, sys
keys = [
	"res://assets/sprites/ahwahnee/ground_grand_canyon_tuolumne.png",
	"res://assets/sprites/ahwahnee/ground_pate_valley.png",
]
new = json.load(open("data/park/water_cells.json"))
old = json.load(open(sys.argv[1]))
for key in keys:
	if key in new["grounds"]:
		old["grounds"][key] = new["grounds"][key]
old["grounds"] = dict(sorted(old["grounds"].items()))
open("data/park/water_cells.json", "w").write(json.dumps(old, separators=(",", ":")) + "\n")
PY

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
echo "== Done rebuilding the Grand Canyon of the Tuolumne and Pate Valley"
