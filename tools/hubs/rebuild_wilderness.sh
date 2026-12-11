#!/usr/bin/env bash
# Builds wilderness sections (tools/hubs/build_wilderness.gd) onto the 32px
# grid. Each section is a builder tools/hubs/build_<section>.gd/.tscn that
# writes its art to assets/sprites/<section>/ and makes the regions it lists
# in SECTION_REGIONS below. Runs the 16px builder, upgrades its generated
# PNGs, migrates the scenes to 32px, restores shared art untouched, paints
# native 32px ground, dresses wild ground clutter, makes normal maps and
# water cells, and re-imports. Then run tests/stream_test.tscn and
# tests/wilderness_test.tscn to check the ends meet their neighbors.
#
#   GODOT=~/godot/godot tools/hubs/rebuild_wilderness.sh long_meadow
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
declare -A SECTION_REGIONS=(
	[long_meadow]="upper_long_meadow"
	[fletcher_creek]="fletcher_creek"
	[echo_creek]="echo_creek"
	[mcgee_lake]="mcgee_lake"
	[merced_river]="merced_river"
	[sunrise_lakes]="sunrise_lakes"
)
if [ $# -eq 0 ]; then
	echo "usage: $0 <section>... (${!SECTION_REGIONS[*]})" >&2
	exit 1
fi
for section in "$@"; do
	if [ -z "${SECTION_REGIONS[$section]:-}" ]; then
		echo "unknown section $section" >&2
		exit 1
	fi
done
stamp="$(mktemp)"
tmp="$(mktemp -d)"
trap 'rm -f "$stamp" "$stamp.cells"; rm -rf "$tmp"' EXIT
sleep 1

ids=()
for section in "$@"; do
	"$GODOT" --headless --path . "res://tools/hubs/build_${section}.tscn"
	read -r -a regions <<< "${SECTION_REGIONS[$section]}"
	ids+=("${regions[@]}")
done

mine=()
scenes=()
for section in "$@"; do
	shopt -s nullglob
	mine+=(assets/sprites/"$section"/*.png)
	shopt -u nullglob
done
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

for id in "${ids[@]}"; do
	"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$tmp/dump_$id" "$id"
	"$PYTHON" tools/art32/ground32/paint.py "$tmp/dump_$id" "$id"
done

"$GODOT" --headless --path . res://tools/hubs/dress_wilds.tscn -- "${ids[@]}"

"$PYTHON" tools/normals/normals.py "${mine[@]}"

# water_cells.json: only these grounds change.
cp data/park/water_cells.json "$stamp.cells"
"$PYTHON" tools/perf/water_cells.py
"$PYTHON" - "$stamp.cells" "${ids[@]}" <<'PY'
import json, sys
keys = ["res://assets/sprites/ahwahnee/ground_%s.png" % i for i in sys.argv[2:]]
new = json.load(open("data/park/water_cells.json"))
old = json.load(open(sys.argv[1]))
for key in keys:
	if key in new["grounds"]:
		old["grounds"][key] = new["grounds"][key]
old["grounds"] = dict(sorted(old["grounds"].items()))
open("data/park/water_cells.json", "w").write(json.dumps(old, separators=(",", ":")) + "\n")
PY

"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
echo "== Done building wilderness: $*"
