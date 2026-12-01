#!/usr/bin/env bash
# Rebuilds Curry Village (and its Store and Mountain Shop rooms) onto the
# 32px grid in one go: runs the 16px builder (build_curry.tscn), upgrades
# every PNG it drew to the 32px palette art (tools/art32/upgrade.py --fresh),
# moves the scenes it wrote onto the 32px grid (tools/art32/migrate_built.py),
# and re-imports. The builder also rewrites the shop and food data, which can
# carry hand edits, so those are put back as they were.
#
#   tools/hubs/rebuild_curry.sh
#   GODOT=/path/to/godot tools/hubs/rebuild_curry.sh
#
# Then put the finish back: tools/hubs/finish_valley_floor.sh curry_village
# (revert what its seam-bending step does to other areas), and the flora
# steps (tools/flora/retree.py and plant.py, see their headers).
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
stamp="$(mktemp)"
trap 'rm -f "$stamp"' EXIT
sleep 1
"$GODOT" --headless --path . res://tools/hubs/build_curry.tscn
mapfile -t fresh < <(find assets -name '*.png' -newer "$stamp")
python3 tools/art32/upgrade.py --fresh "${fresh[@]}"
python3 tools/art32/migrate_built.py scenes/regions/curry_village.tscn scenes/regions/curry_store.tscn \
	scenes/regions/curry_mountain_shop.tscn --fresh "${fresh[@]}"
git checkout -- data/
# The fishing hole (Stoneman Hole) back into the fresh tiles; finish_valley_floor.sh
# paints it into the ground picture.
python3 tools/fishing/river_pools.py --tiles curry_village
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
echo "Rebuilt. Now: tools/hubs/finish_valley_floor.sh curry_village"
