#!/usr/bin/env bash
# Rebuilds Vogelsang (the High Sierra Camp, Fletcher Lake, Rafferty Creek
# and Tuolumne Pass) onto the 32px grid: draws its art (vogelsang_art.gd),
# runs their 16px builders, upgrades their generated PNGs, migrates the scenes
# to 32px, restores shared art untouched, paints native 32px ground with
# tools/art32/ground32/paint.py, dresses wild ground clutter, generates normal
# maps and water cells, and re-imports.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_vogelsang.sh
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

"$GODOT" --headless --path . res://tools/hubs/build_vogelsang.tscn

mine=(
	assets/sprites/ahwahnee/ground_vogelsang.png
	assets/sprites/vogelsang/*.png
)
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for scene in scenes/regions/vogelsang.tscn; do
	"$PYTHON" tools/art32/migrate_built.py "$scene" --fresh "${mine[@]}"
done

# Restore any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

# Paint native 32px ground for Vogelsang.
"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump" vogelsang
"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump" vogelsang

# Dress wild ground clutter.
"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- vogelsang

# Paint normal maps for all generated region art.
"$PYTHON" tools/normals/normals.py "${mine[@]}"

# Update water_cells.json for the new ground only.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" <<'PY'
import json, sys
keys = [
	"res://assets/sprites/ahwahnee/ground_vogelsang.png",
]
new = json.load(open("data/park/water_cells.json"))
old = json.load(open(sys.argv[1]))
for key in keys:
	if key in new["grounds"]:
		old["grounds"][key] = new["grounds"][key]
old["grounds"] = dict(sorted(old["grounds"].items()))
open("data/park/water_cells.json", "w").write(json.dumps(old, separators=(",", ":")) + "\n")
PY

# The Sign Raid's bare posts and hung board are cut from the camp sign.
"$PYTHON" tools/high_sierra/sign_raid_art.py

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
echo "== Done rebuilding Vogelsang"
