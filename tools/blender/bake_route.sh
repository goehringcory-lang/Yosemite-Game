#!/usr/bin/env bash
# Bakes every pitch of a route in Blender and turns each into wall tones.
#   BPY=~/bl/bin/python tools/blender/bake_route.sh nutcracker 5 [seed]
# BPY is a Python with Blender's bpy module (pip install bpy), or use
# "blender -b -P" by hand. Writes assets/climb/blender/<route>_<pitch>.png;
# run Godot's --import afterwards and commit the .png.import files too.
set -euo pipefail
route=$1; pitches=$2; seed=${3:-7}
BPY=${BPY:-python3}
here=$(cd "$(dirname "$0")" && pwd)
out="$here/../../assets/climb/blender"
tmp=$(mktemp -d)
mkdir -p "$out"
for ((p = 0; p < pitches; p++)); do
	"$BPY" "$here/climb_wall_model.py" --route "$route" --pitch "$p" --seed "$seed" --out "$tmp/${route}_$p.png" >/dev/null
	python3 "$here/climb_wall_pixels.py" "$tmp/${route}_$p.png" "$out/${route}_$p.png"
done
