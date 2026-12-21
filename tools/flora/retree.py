#!/usr/bin/env python3
"""Puts the right trees in each area: the species that grow at its height and
on its ground, as data/park/flora_zones.json lays out.

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- /tmp/dump
    python3 tools/flora/retree.py /tmp/dump            # every area
    python3 tools/flora/retree.py /tmp/dump may_lake   # just these
    python3 tools/flora/retree.py /tmp/dump --report   # only say what stands where

It rewrites the trees already standing in scenes/regions/<area>.tscn: each
keeps its place, its node and its collision, and only its picture (and the
picture's offset, so the trunk's foot stays put) changes. Which species a
tree becomes depends only on where it stands, so running the tool again
changes nothing, and after an area is rebuilt by its builder the same run
puts its trees right again.

- An area with a "pool" has its conifers rerolled by the pool's weights,
  shaped by the ground: junipers and Jeffrey pines take the granite,
  lodgepoles ring the meadows, hemlocks and aspens keep to water, whitebark
  pines to the alpine edge. Species stand in patches (a slow noise per
  species), as real stands do, not salt-and-pepper.
- "convert" turns a share of one species into another (white fir into
  Douglas-fir on the Valley's shaded side).
- "riparian": trees within three tiles of water become alder, willow and
  black cottonwood. "talus": oaks and pines beside talus become canyon live
  oak and bigleaf maple.
- Every species with several drawings gets them all, by place.
The giant sequoias, snags, orchard trees, dogwoods and the foothill trees
are left alone.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
A = "res://assets/sprites/ahwahnee/"
TILE = 32
(FOREST, MEADOW, WET_MEADOW, FOOTHILL, FIR, SUBALPINE, SCRUB, GRANITE, CLIFF, TALUS, SCREE,
 RIVER, LAKE, CREEK, FALLS, SAND, ROAD, PARKING, BRIDGE, TRAIL, PAVED, CAMP, SNOW, ALPINE,
 LAWN, BUILT) = range(26)

# species -> its drawings
VARIANTS = {
    "ponderosa": ["tree_ponderosa_a", "tree_ponderosa_b", "tree_ponderosa_c", "tree_ponderosa_d"],
    "incense_cedar": ["tree_incense_cedar_a", "tree_incense_cedar_b", "tree_incense_cedar_c"],
    "white_fir": ["tree_white_fir", "tree_white_fir_b", "tree_white_fir_c"],
    "sugar_pine": ["tree_sugar_pine_a", "tree_sugar_pine_b"],
    "lodgepole": ["tree_lodgepole_a", "tree_lodgepole_b", "tree_lodgepole_c", "tree_lodgepole_d", "tree_lodgepole_e"],
    "whitebark": ["tree_whitebark", "tree_whitebark_b", "tree_whitebark_c"],
    "red_fir": ["tree_red_fir_a", "tree_red_fir_b", "tree_red_fir_c"],
    "jeffrey": ["tree_jeffrey_a", "tree_jeffrey_b", "tree_jeffrey_c"],
    "western_white_pine": ["tree_western_white_pine_a", "tree_western_white_pine_b"],
    "douglas_fir": ["tree_douglas_fir_a", "tree_douglas_fir_b"],
    "hemlock": ["tree_hemlock_a", "tree_hemlock_b", "tree_hemlock_c"],
    "juniper": ["tree_juniper_a", "tree_juniper_b"],
    "aspen": ["tree_aspen_a", "tree_aspen_b", "tree_aspen_c"],
    "alder": ["tree_alder_a", "tree_alder_b"],
    "willow": ["tree_willow_a", "tree_willow_b"],
    "cottonwood": ["tree_cottonwood_a", "tree_cottonwood_b"],
    "maple": ["tree_maple_a", "tree_maple_b"],
    "live_oak": ["tree_live_oak_a", "tree_live_oak_b"],
    "black_oak": ["tree_black_oak_a", "tree_black_oak_b", "tree_black_oak_c"],
}
SPECIES_OF = {v: k for k, vs in VARIANTS.items() for v in vs}
# the old May Lake hemlocks (16px-era drawings) become the painted ones
OLD = {"tree_mountain_hemlock_a": "hemlock", "tree_mountain_hemlock_b": "hemlock", "tree_mountain_hemlock_c": "hemlock"}
# what a pool rerolls
CONIFERS = {"ponderosa", "incense_cedar", "white_fir", "sugar_pine", "lodgepole", "whitebark", "red_fir", "jeffrey",
            "western_white_pine", "douglas_fir", "hemlock", "juniper", "aspen"}
# species that had one drawing and now have several: spread them out
NEW_DRAWINGS = {"white_fir", "whitebark"}
RIPARIAN = {"alder": 35, "cottonwood": 40, "willow": 25}
RIPARIAN_FROM = CONIFERS | {"black_oak", "alder", "willow", "cottonwood"}
TALUS_TO = {"live_oak": 60, "maple": 40}
TALUS_FROM = {"black_oak", "ponderosa", "live_oak", "maple"}


def h01(*parts) -> float:
    d = hashlib.md5("|".join(str(p) for p in parts).encode()).digest()
    return int.from_bytes(d[:6], "big") / float(1 << 48)


def noise(x: float, y: float, cell: float, key: str) -> float:
    """Smooth noise 0..1 from hashed lattice points, the same every run."""
    gx, gy = x / cell, y / cell
    x0, y0 = int(np.floor(gx)), int(np.floor(gy))
    fx, fy = gx - x0, gy - y0
    fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    a, b = h01(key, x0, y0), h01(key, x0 + 1, y0)
    c, d = h01(key, x0, y0 + 1), h01(key, x0 + 1, y0 + 1)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


class Ground:
    def __init__(self, dump: dict) -> None:
        self.w, self.h = dump["w"], dump["h"]
        self.k = np.array(dump["kinds"], dtype=np.int16).reshape(self.h, self.w)
        self._near: dict[tuple, np.ndarray] = {}

    def kind(self, x: float, y: float) -> int:
        cx, cy = int(x // TILE), int(y // TILE)
        return int(self.k[min(max(cy, 0), self.h - 1), min(max(cx, 0), self.w - 1)])

    def near(self, kinds: tuple, x: float, y: float, reach: int = 3) -> float:
        """1 on such ground, falling to 0 [param reach] tiles away."""
        key = (kinds, reach)
        if key not in self._near:
            m = np.isin(self.k, kinds)
            dist = np.full(m.shape, 99.0, np.float32)
            dist[m] = 0
            for _ in range(reach + 1):
                p = np.pad(dist, 1, constant_values=99.0)
                dist = np.minimum(dist, np.minimum(np.minimum(p[:-2, 1:-1], p[2:, 1:-1]), np.minimum(p[1:-1, :-2], p[1:-1, 2:])) + 1)
            self._near[key] = np.clip(1.0 - dist / (reach + 1), 0, 1)
        cx, cy = int(x // TILE), int(y // TILE)
        return float(self._near[key][min(max(cy, 0), self.h - 1), min(max(cx, 0), self.w - 1)])


ROCK = (GRANITE, CLIFF, TALUS, SCREE)
WATER = (RIVER, LAKE, CREEK)
WET = (MEADOW, WET_MEADOW)


def affinity(sp: str, g: Ground, x: float, y: float) -> float:
    rock = g.near(ROCK, x, y)
    water = g.near(WATER, x, y)
    meadow = g.near(WET, x, y)
    alpine = g.near((ALPINE, SCREE), x, y, 5)
    if sp == "lodgepole":
        return 1.0 + 2.0 * meadow + 1.0 * water
    if sp in ("red_fir", "white_fir", "sugar_pine", "douglas_fir", "incense_cedar", "ponderosa"):
        return 1.3 - 0.9 * rock
    if sp == "jeffrey":
        return 0.5 + 2.5 * rock
    if sp == "juniper":
        return 5.0 * rock if rock > 0.45 else 0.0
    if sp == "western_white_pine":
        return 0.7 + 1.2 * rock
    if sp == "hemlock":
        # cold, north-facing ground: the top of the map, and the lake shores
        north = 1.0 - y / (g.h * TILE)
        return 0.6 + 1.6 * water + 0.9 * north
    if sp == "whitebark":
        return 0.5 + 3.0 * alpine + 1.0 * rock
    if sp == "aspen":
        return 5.0 * max(water, meadow) if max(water, meadow) > 0.45 else 0.0
    return 1.0


def pick(weights: dict[str, float], r: float) -> str:
    total = sum(weights.values())
    if total <= 0:
        return ""
    r *= total
    for k in sorted(weights):
        r -= weights[k]
        if r <= 0:
            return k
    return sorted(weights)[-1]


def choose(region: str, rules: dict, g: Ground, cur: str, x: float, y: float) -> str:
    """The species for the tree of species [param cur] standing at x, y."""
    px, py = round(x), round(y)
    sp = cur
    if "pool" in rules and cur in CONIFERS:
        w = {}
        for s, base in rules["pool"].items():
            patch = 0.35 + 1.5 * noise(x, y, 14 * TILE, region + s) ** 1.5
            w[s] = base * affinity(s, g, x, y) * patch
        sp = pick(w, h01(region, "pool", px, py)) or cur
    for src, to in rules.get("convert", {}).items():
        fam = {src} | set(to)
        if sp in fam:
            r = h01(region, "convert", src, px, py)
            sp = src
            for dst, share in sorted(to.items()):
                if r < share:
                    sp = dst
                    break
                r -= share
    if rules.get("riparian", 0) > 0 and sp in RIPARIAN_FROM and g.near(WATER, x, y, 2) > 0.3:
        if h01(region, "riparian", px, py) < rules["riparian"]:
            sp = pick(RIPARIAN, h01(region, "riparian2", px, py))
        elif sp in RIPARIAN:
            sp = cur if cur not in RIPARIAN else "black_oak"
    if rules.get("talus", 0) > 0 and sp in TALUS_FROM and g.near((TALUS,), x, y, 1) > 0.4:
        if h01(region, "talus", px, py) < rules["talus"]:
            sp = pick(TALUS_TO, h01(region, "talus2", px, py))
    return sp


_sizes: dict[str, tuple[int, int]] = {}


def size_of(res_path: str) -> tuple[int, int]:
    if res_path not in _sizes:
        _sizes[res_path] = Image.open(os.path.join(ROOT, res_path.replace("res://", ""))).size
    return _sizes[res_path]


NODE = re.compile(r'\[node name="([^"]+)" type="StaticBody2D" parent="Entities"[^\]]*\]\nposition = Vector2\(([-\d.e]+), ([-\d.e]+)\)\n')
EXT = re.compile(r'\[ext_resource type="Texture2D"(?: uid="[^"]*")? path="([^"]+)" id="([^"]+)"\]\n')


def retree(region: str, zones: dict, dump_dir: str, report_only: bool) -> dict[str, int]:
    path = os.path.join(ROOT, "scenes/regions", region + ".tscn")
    text = open(path).read()
    dump = json.load(open(os.path.join(dump_dir, region + ".json")))
    g = Ground(dump)
    rules = dict(zones["valley"])
    rules.update(zones["regions"].get(region, {}))
    if "pool" in rules:
        rules.setdefault("convert", {})
        if region not in zones["regions"] or "riparian" not in zones["regions"][region]:
            rules["riparian"] = 0.0
            rules["talus"] = 0.0
        if "convert" not in zones["regions"][region]:
            rules["convert"] = {}
    ext = {m.group(2): m.group(1) for m in EXT.finditer(text)}
    by_path = {p: i for i, p in ext.items()}
    counts: dict[str, int] = {}
    new_ext: dict[str, str] = {}
    out = []
    pos = 0
    changed = 0
    for m in NODE.finditer(text):
        name, x, y = m.group(1), float(m.group(2)), float(m.group(3))
        sm = re.compile(r'\[node name="Sprite" type="Sprite2D" parent="Entities/' + re.escape(name) + r'"[^\]]*\]\n((?:[a-z_]+ = .*\n)*)').search(text, m.end())
        if not sm or sm.start() - m.end() > 200:
            continue
        body = sm.group(1)
        tm = re.search(r'texture = ExtResource\("([^"]+)"\)\n', body)
        if not tm or tm.group(1) not in ext:
            continue
        tex = ext[tm.group(1)]
        base = os.path.basename(tex)[:-4]
        cur = SPECIES_OF.get(base) if tex.startswith(A) else None
        if cur is None:
            cur = OLD.get(base)
        if cur is None:
            if base.startswith("tree_"):
                counts[base] = counts.get(base, 0) + 1
            continue
        sp = choose(region, rules, g, cur, x, y)
        vs = VARIANTS[sp]
        if sp == cur and base in vs and sp not in NEW_DRAWINGS:
            # the same species: the drawing it was placed with stays
            new_base = base
        else:
            new_base = vs[int(h01(region, "variant", round(x), round(y)) * len(vs)) % len(vs)]
        counts[sp] = counts.get(sp, 0) + 1
        new_tex = A + new_base + ".png"
        if new_tex == tex:
            continue
        if new_tex in by_path:
            rid = by_path[new_tex]
        else:
            rid = "flora_" + new_base
            new_ext[rid] = new_tex
        oh, nh = size_of(tex)[1], size_of(new_tex)[1]
        new_body = body.replace(tm.group(0), 'texture = ExtResource("%s")\n' % rid)
        om = re.search(r'offset = Vector2\(([-\d.e]+), ([-\d.e]+)\)\n', new_body)
        dy = (oh - nh) / 2.0
        if om:
            new_body = new_body.replace(om.group(0), "offset = Vector2(%s, %g)\n" % (om.group(1), float(om.group(2)) + dy))
        elif dy:
            new_body += "offset = Vector2(0, %g)\n" % dy
        out.append(text[pos:sm.start(1)])
        out.append(new_body)
        pos = sm.end(1)
        changed += 1
    out.append(text[pos:])
    text = "".join(out)
    if new_ext:
        last = None
        for m in re.finditer(r'\[ext_resource [^\]]*\]\n', text):
            last = m
        add = "".join('[ext_resource type="Texture2D" path="%s" id="%s"]\n' % (p, i) for i, p in sorted(new_ext.items()))
        text = text[:last.end()] + add + text[last.end():]
    # drop tree pictures nothing uses any more
    for rid, p in ext.items():
        if os.path.basename(p).startswith("tree_") and 'ExtResource("%s")' % rid not in text:
            text = re.sub(r'\[ext_resource type="Texture2D"(?: uid="[^"]*")? path="%s" id="%s"\]\n' % (re.escape(p), re.escape(rid)), "", text)
    if not report_only and changed:
        open(path, "w").write(text)
    counts["_changed"] = changed
    return counts


def main() -> None:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    report = "--report" in sys.argv
    dump_dir = args[0]
    zones = json.load(open(os.path.join(ROOT, "data/park/flora_zones.json")))
    regions = args[1:] or sorted(f[:-5] for f in os.listdir(dump_dir) if f.endswith(".json"))
    for r in regions:
        c = retree(r, zones, dump_dir, report)
        ch = c.pop("_changed")
        if c:
            print("%-24s %4d changed  %s" % (r, ch, " ".join("%s:%d" % kv for kv in sorted(c.items(), key=lambda kv: -kv[1]))))


if __name__ == "__main__":
    main()
