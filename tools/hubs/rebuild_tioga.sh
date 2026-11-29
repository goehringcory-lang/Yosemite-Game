#!/usr/bin/env bash
# Rebuilds Tioga Pass, Gaylor Lakes and Mono Pass onto the 32px grid: draws
# their art (tools/hubs/tioga_art.gd), runs the 16px builder, upgrades their
# generated PNGs, migrates the scenes to 32px, restores shared art untouched,
# paints native 32px ground with tools/art32/ground32/paint.py, dresses wild
# ground clutter, generates normal maps and water cells, and re-imports.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_tioga.sh
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1
ids=(tioga_pass gaylor_lakes mono_pass)

"$GODOT" --headless --path . res://tools/hubs/build_tioga_pass.tscn

mine=(
	assets/sprites/ahwahnee/ground_tioga_pass.png
	assets/sprites/ahwahnee/ground_gaylor_lakes.png
	assets/sprites/ahwahnee/ground_mono_pass.png
	assets/sprites/tioga/*.png
)
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for id in "${ids[@]}"; do
	"$PYTHON" tools/art32/migrate_built.py "scenes/regions/$id.tscn" --fresh "${mine[@]}"
done

# Restore any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

for id in "${ids[@]}"; do
	# Paint native 32px ground.
	"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump_$id" "$id"
	"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump_$id" "$id"
	# Dress wild ground clutter.
	"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- "$id"
done

# Paint normal maps for all generated region art.
"$PYTHON" tools/normals/normals.py "${mine[@]}"

# Update water_cells.json for the new grounds only.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" <<'PY'
import json, sys
keys = [
	"res://assets/sprites/ahwahnee/ground_tioga_pass.png",
	"res://assets/sprites/ahwahnee/ground_gaylor_lakes.png",
	"res://assets/sprites/ahwahnee/ground_mono_pass.png",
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
echo "== Done rebuilding Tioga Pass, Gaylor Lakes and Mono Pass"
