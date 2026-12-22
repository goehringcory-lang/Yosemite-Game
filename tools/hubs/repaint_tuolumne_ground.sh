#!/usr/bin/env bash
# Paints Tuolumne Meadows' ground again, natively at 32px
# (tools/art32/ground32/paint.py), without rebuilding the rest of the area,
# draws its normal map (tools/normals) and re-imports it.
#
#   tools/hubs/repaint_tuolumne_ground.sh
#   GODOT=/path/to/godot PYTHON=/path/to/python3 tools/hubs/repaint_tuolumne_ground.sh
#
# The Python steps need Pillow and numpy.
set -eu
cd "$(dirname "$0")/../.."
GODOT="${GODOT:-godot}"
PYTHON="${PYTHON:-python3}"
dump="$(mktemp -d)"
trap 'rm -rf "$dump"' EXIT
"$GODOT" --headless --path . res://tools/art32/ground32/dump.tscn -- "$dump" tuolumne_meadows > /dev/null
"$PYTHON" tools/art32/ground32/paint.py "$dump" tuolumne_meadows
"$PYTHON" tools/normals/normals.py assets/sprites/ahwahnee/ground_tuolumne_meadows.png
"$GODOT" --headless --path . --import > /dev/null 2>&1 || true
