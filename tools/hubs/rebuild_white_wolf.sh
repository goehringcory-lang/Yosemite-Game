#!/usr/bin/env bash
# Rebuilds the western Tioga Road country onto the 32px grid: White Wolf
# (with Lukens and Harden Lakes), the Yosemite Creek / Ten Lakes trailhead,
# and the Ten Lakes basin. Draws White Wolf's art
# (tools/hubs/white_wolf_art.gd), runs the 16px builder
# (build_white_wolf.gd), upgrades its PNGs, migrates the scenes to 32px,
# restores the shared art it redrew, paints native 32px ground
# (tools/art32/ground32), dresses wild clutter, and writes normal maps and
# water cells.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_white_wolf.sh
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1
regions=(white_wolf yosemite_creek ten_lakes)

"$GODOT" --headless --path . res://tools/hubs/build_white_wolf.tscn

mine=(assets/sprites/white_wolf/*.png)
for r in "${regions[@]}"; do mine+=("assets/sprites/ahwahnee/ground_$r.png"); done
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for r in "${regions[@]}"; do
	"$PYTHON" tools/art32/migrate_built.py "scenes/regions/$r.tscn" --fresh "${mine[@]}"
done

# Restore any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

for r in "${regions[@]}"; do
	"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump_$r" "$r"
	"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump_$r" "$r"
	"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- "$r"
done

"$PYTHON" tools/normals/normals.py "${mine[@]}"

# Update water_cells.json for these grounds only.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" "${regions[@]}" <<'PY'
import json, sys
keys = ["res://assets/sprites/ahwahnee/ground_%s.png" % r for r in sys.argv[2:]]
new = json.load(open("data/park/water_cells.json"))
old = json.load(open(sys.argv[1]))
for key in keys:
	if key in new["grounds"]:
		old["grounds"][key] = new["grounds"][key]
old["grounds"] = dict(sorted(old["grounds"].items()))
open("data/park/water_cells.json", "w").write(json.dumps(old, separators=(",", ":")) + "\n")
PY

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
echo "== Done rebuilding White Wolf, Yosemite Creek and Ten Lakes"
