#!/usr/bin/env bash
# Rebuilds Crane Flat, the Tuolumne Grove and the Merced Grove onto the 32px
# grid: draws their art (tools/hubs/crane_flat_art.gd), runs the 16px
# builder (build_crane_flat.tscn), upgrades the PNGs it drew for these areas,
# moves the scenes onto the 32px grid, puts back the shared flora load_flora
# redrew on the way, paints native 32px ground (tools/art32/ground32), dresses
# wild ground clutter, paints normal maps, notes where water is, and
# re-imports.
#
#   tools/hubs/rebuild_crane_flat.sh
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_crane_flat.sh
#   ONLY=merced_grove tools/hubs/rebuild_crane_flat.sh   # just these
#
# Then run tools/discovery/list_places.tscn and tools/map/list_regions.tscn.
# The Python steps need Pillow and numpy.
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
REGIONS=(crane_flat tuolumne_grove merced_grove)
if [[ -n "${ONLY:-}" ]]; then
	IFS=, read -ra REGIONS <<< "$ONLY"
fi
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

"$GODOT" --headless --path . res://tools/hubs/build_crane_flat.tscn

mine=(assets/sprites/crane_flat/*.png)
for id in "${REGIONS[@]}"; do
	mine+=("assets/sprites/ahwahnee/ground_$id.png")
done
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for id in "${REGIONS[@]}"; do
	"$PYTHON" tools/art32/migrate_built.py "scenes/regions/$id.tscn" --fresh "${mine[@]}"
done

# Everything else it drew is shared art that is already on the 32px grid.
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump" "${REGIONS[@]}"
"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump" "${REGIONS[@]}"

"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- "${REGIONS[@]}"

"$PYTHON" tools/normals/normals.py "${mine[@]}"

# Note where their water is, and leave every other ground's entry as it was.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" "${REGIONS[@]}" <<'PY'
import json, sys
new = json.load(open("data/park/water_cells.json"))
old = json.load(open(sys.argv[1]))
for rid in sys.argv[2:]:
	key = "res://assets/sprites/ahwahnee/ground_%s.png" % rid
	if key in new["grounds"]:
		old["grounds"][key] = new["grounds"][key]
	else:
		old["grounds"].pop(key, None)
old["grounds"] = dict(sorted(old["grounds"].items()))
open("data/park/water_cells.json", "w").write(json.dumps(old, separators=(",", ":")) + "\n")
PY

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
git status --short
echo "== Done rebuilding Crane Flat and its groves"
