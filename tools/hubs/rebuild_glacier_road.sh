#!/usr/bin/env bash
# Rebuilds the Glacier Point Road country onto the 32px grid:
#
# - Dewey Point (the Pohono Trail along the south rim past Stanford, Crocker
#   and Dewey Points), in Glacier Point's look with its own painting of El
#   Capitan over the drop (tools/hubs/dewey_vista_art.gd).
# - Badger Pass (the ski area, Summit Meadow and the road down to
#   Chinquapin), with its art drawn by tools/hubs/badger_art.gd.
# - Ostrander Lake and its stone ski hut under Horse Ridge.
# - Bridalveil Creek, which the three join (rebuilt from its own builder,
#   which reproduces its committed ground).
#
# For each: the 16px builder, the PNGs it owns upgraded to the 32px palette
# art (tools/art32/upgrade.py), the scene moved onto the 32px grid
# (tools/art32/migrate_built.py), native 32px ground (tools/art32/ground32),
# wild clutter (dress_wilds), normal maps, and water cells for these grounds
# only. Shared art that load_flora() redraws is put back, and the scenes'
# unique ids are kept where nodes didn't change, so diffs stay small.
#
#   GODOT=~/godot/godot PYTHON=/usr/bin/python3 tools/hubs/rebuild_glacier_road.sh [ids...]
#
# With no ids it rebuilds all four. The Python steps need Pillow and numpy.
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

ids=("$@")
if [ ${#ids[@]} -eq 0 ]; then
	ids=(badger_pass dewey_point ostrander_lake bridalveil_creek)
fi

mine=()
for id in "${ids[@]}"; do
	mine+=("assets/sprites/ahwahnee/ground_$id.png")
	case "$id" in
		dewey_point) mine+=(assets/sprites/glacier/dewey_point_view.png assets/sprites/glacier/dewey_vista.png) ;;
		ostrander_lake) mine+=(assets/sprites/valley/ostrander_lake_wall.png) ;;
	esac
done

# The scenes as they were, to keep their unique ids.
for id in "${ids[@]}"; do
	[ -f "scenes/regions/$id.tscn" ] && cp "scenes/regions/$id.tscn" "$tmp/$id.old.tscn"
done

# Badger Pass and Ostrander Lake share one sheet of art.
case " ${ids[*]} " in
	*" badger_pass "* | *" ostrander_lake "*)
		"$GODOT" --headless --path . -s res://tools/hubs/badger_art_run.gd
		for f in assets/sprites/badger_pass/*.png; do mine+=("$f"); done
		;;
esac

for id in "${ids[@]}"; do
	"$GODOT" --headless --path . "res://tools/hubs/build_$id.tscn"
done

mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
"$PYTHON" tools/art32/upgrade.py --fresh "${mine[@]}"
for id in "${ids[@]}"; do
	"$PYTHON" tools/art32/migrate_built.py "scenes/regions/$id.tscn" --fresh "${mine[@]}"
done

# Put back any shared art redrawn by load_flora().
for f in "${fresh[@]}"; do
	case " ${mine[*]} " in *" $f "*) ;; *) git checkout -q -- "$f" "$f.import" 2>/dev/null || git checkout -q -- "$f" 2>/dev/null || true ;; esac
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true

"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump" "${ids[@]}"
"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump" "${ids[@]}"
case " ${ids[*]} " in *" badger_pass "*)
	"$PYTHON" tools/art32/ground32/badger_base.py "$tmp/dump"
	"$PYTHON" tools/art32/ground32/dry_slopes.py "$tmp/dump" ;;
esac
"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- "${ids[@]}"

"$PYTHON" tools/normals/normals.py "${mine[@]}"

# Water cells for these grounds only.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
grounds=()
for id in "${ids[@]}"; do grounds+=("assets/sprites/ahwahnee/ground_$id.png"); done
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

# Keep the unique ids of nodes that are still there.
for id in "${ids[@]}"; do
	[ -f "$tmp/$id.old.tscn" ] && "$PYTHON" tools/hubs/keep_unique_ids.py "$tmp/$id.old.tscn" "scenes/regions/$id.tscn"
	[ -f "scenes/regions/dressing/wild/$id.tscn" ] && git show "HEAD:scenes/regions/dressing/wild/$id.tscn" > "$tmp/$id.wild.tscn" 2>/dev/null \
		&& "$PYTHON" tools/hubs/keep_unique_ids.py "$tmp/$id.wild.tscn" "scenes/regions/dressing/wild/$id.tscn"
done

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
# The import re-saves some unrelated .import files; leave those as they were.
mapfile -t churn < <(git diff --name-only -- 'assets/*.import')
for f in "${churn[@]}"; do
	case " ${mine[*]} " in *" ${f%.import} "*) ;; *) git checkout -q -- "$f" ;; esac
done
echo "== Done rebuilding the Glacier Point Road country"
