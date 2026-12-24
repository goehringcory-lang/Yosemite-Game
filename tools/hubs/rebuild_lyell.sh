#!/usr/bin/env bash
# Rebuilds Lyell Canyon and Donohue Pass (the John Muir Trail from Tuolumne
# Meadows up the Lyell Fork to the park's boundary) onto the 32px grid:
# draws their art (lyell_art.gd), runs their 16px builders
# (build_lyell.gd), upgrades their generated PNGs, migrates the scenes to
# 32px, restores shared art untouched, paints native 32px ground with
# tools/art32/ground32/paint.py, dresses wild ground clutter, generates normal
# maps and water cells, and re-imports.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_lyell.sh
#
# BLENDER_PYTHON (else PYTHON) needs bpy: tools/blender/README.md.
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
BLENDER_PYTHON="${BLENDER_PYTHON:-$PYTHON}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

"$GODOT" --headless --path . res://tools/hubs/build_lyell.tscn

mine=(
	assets/sprites/ahwahnee/ground_lyell_canyon.png
	assets/sprites/ahwahnee/ground_donohue_pass.png
	assets/sprites/lyell/*.png
)
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for scene in scenes/regions/lyell_canyon.tscn scenes/regions/donohue_pass.tscn; do
	"$PYTHON" tools/art32/migrate_built.py "$scene" --fresh "${mine[@]}"
done

# Restore any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

# Paint native 32px ground.
for id in lyell_canyon donohue_pass; do
	"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump_$id" "$id"
	"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump_$id" "$id"
done

# The peaks are baked from their real shapes (the GDScript ones are stand-ins).
"$BLENDER_PYTHON" tools/blender/bake_formations.py "$tmp/dump_donohue_pass" mount_lyell mount_maclure donohue_peak
"$BLENDER_PYTHON" tools/blender/bake_formations.py "$tmp/dump_lyell_canyon" amelia_earhart_peak kuna_crest lyell_mammoth_peak potter_point

# Dress wild ground clutter.
"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- lyell_canyon donohue_pass

# Paint normal maps for all generated region art.
"$PYTHON" tools/normals/normals.py "${mine[@]}"

# Update water_cells.json for the new grounds only.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" <<'PY'
import json, sys
keys = [
	"res://assets/sprites/ahwahnee/ground_lyell_canyon.png",
	"res://assets/sprites/ahwahnee/ground_donohue_pass.png",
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
echo "== Done rebuilding Lyell Canyon and Donohue Pass"
