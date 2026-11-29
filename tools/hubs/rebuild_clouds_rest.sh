#!/usr/bin/env bash
# Rebuilds Clouds Rest onto the 32px grid: runs its 16px builder (which also
# paints the view west, assets/sprites/clouds_rest/vista.png, and the drop it
# shows through), upgrades the PNGs it owns, migrates the scene to 32px,
# restores shared art untouched, paints native 32px ground with
# tools/art32/ground32/paint.py, dresses wild ground clutter, generates normal
# maps and water cells, and re-imports.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_clouds_rest.sh
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

"$GODOT" --headless --path . res://tools/hubs/build_clouds_rest.tscn

grounds=(
	assets/sprites/ahwahnee/ground_clouds_rest.png
)
mine=(
	"${grounds[@]}"
	assets/sprites/clouds_rest/vista.png
	assets/sprites/clouds_rest/clouds_rest_view.png
)
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
"$PYTHON" tools/art32/migrate_built.py scenes/regions/clouds_rest.tscn --fresh "${mine[@]}"

# Restore any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

# Paint native 32px ground, and dress wild ground clutter.
"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump" clouds_rest
"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump" clouds_rest
"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- clouds_rest

"$PYTHON" tools/normals/normals.py "${grounds[@]}"

# Water cells for this ground only.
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
echo "== Done rebuilding Clouds Rest"
