#!/usr/bin/env bash
# Rebuilds the Valley's north rim onto the 32px grid: the Yosemite Falls
# Trail, the top of the falls (yosemite_point), Eagle Peak and North Dome.
#
# - Their 16px builder (tools/hubs/build_north_rim.gd, art in
#   north_rim_art.gd), then the PNGs they own upgraded to the 32px palette art
#   (tools/art32/upgrade.py) and their scenes moved onto the 32px grid
#   (tools/art32/migrate_built.py).
# - Native 32px ground (tools/art32/ground32) and wild clutter (dress_wilds).
# - Normal maps, water cells for their grounds only, any shared flora art
#   load_flora() redrew put back, and a re-import.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_north_rim.sh
#
# The Python steps need Pillow and numpy, and BLENDER_PYTHON (else PYTHON)
# needs bpy: tools/blender/README.md.
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
BLENDER_PYTHON="${BLENDER_PYTHON:-$PYTHON}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

regions=(yosemite_falls_trail yosemite_point eagle_peak north_dome)

"$GODOT" --headless --path . res://tools/hubs/build_north_rim.tscn

grounds=()
for r in "${regions[@]}"; do grounds+=("assets/sprites/ahwahnee/ground_$r.png"); done
mine=(
	"${grounds[@]}"
	assets/sprites/north_rim/*.png
)
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for r in "${regions[@]}"; do
	"$PYTHON" tools/art32/migrate_built.py "scenes/regions/$r.tscn" --fresh "${mine[@]}"
done

# Put back any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump" "${regions[@]}"
"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump" "${regions[@]}"
"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- "${regions[@]}"
# The walls below the rims, summer and winter (the builder's give their outline).
"$BLENDER_PYTHON" tools/blender/bake_north_rim.py
"$BLENDER_PYTHON" tools/blender/bake_landmarks.py indian_rock_arch

"$PYTHON" tools/normals/normals.py "${mine[@]}" assets/sprites/north_rim/seasons/*.png

# Water cells for these grounds only.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" "${grounds[@]}" <<'PY'
import json, sys
new = json.load(open("data/park/water_cells.json"))
old = json.load(open(sys.argv[1]))
for path in sys.argv[2:]:
	key = "res://" + path
	old["grounds"][key] = new["grounds"].get(key, [])
old["grounds"] = dict(sorted(old["grounds"].items()))
open("data/park/water_cells.json", "w").write(json.dumps(old, separators=(",", ":")) + "\n")
PY

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
echo "== Done rebuilding the north rim"
