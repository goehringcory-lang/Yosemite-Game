#!/usr/bin/env python3
"""Mends the painted road and lot lines on the committed grounds without
painting the grounds again.

paint.py used to drop single pixels from every painted line at random: one
in eight from the white fog lines (on top of gaps a few pixels long), one in
ten from the stall lines of a lot, one in twenty-five from the double yellow.
At the game's scale that read as static running along every road. The lines
are now whole: the double yellow is unbroken, stall lines are scuffed in tone
but not dotted, and a fog line is rubbed away over a stretch of road here and
there and fades towards each bare stretch.

A committed ground carries other tools' work on top of the painter's (lifts,
aprons, trailheads, bent water, joined roads), so painting it afresh would
lose that. Instead each area is painted twice, the old way and the new, and
only the pixels that differ between the two are carried over, and only where
the committed ground, the pixel and what lies round it, still shows what the
old painter put there. Anything another tool has painted since is left alone
(Tenaya Lake's road, laid again when the area was turned north-up, is one).

    godot --headless --path . res://tools/art32/ground32/dump.tscn -- DUMP_DIR
    python3 tools/art32/ground32/mend_lines.py DUMP_DIR [region ids]

Then normals.py on the grounds it names and `godot --headless --path . --import`.
Run it on the committed grounds once: after it they show the new lines, and
there is nothing left of the old to find. Needs Pillow and numpy.
"""
from __future__ import annotations

import json
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(HERE, ".."))

import field as F  # noqa: E402
import paint as P  # noqa: E402

# A pixel is mended only if this share of the ground within NEAR pixels of it
# is still what the old painter put there.
NEAR = 5
SURE = 0.9


def mend(job: tuple[str, str]) -> str:
    dump_dir, rid = job
    dump = json.load(open(os.path.join(dump_dir, rid + ".json")))
    kinds = np.array(dump["kinds"])
    if not np.isin(kinds, (P.ROAD, P.PARKING)).any():
        return ""
    path = os.path.join(ROOT, dump["ground"].replace("res://", ""))
    cur = np.array(Image.open(path).convert("RGBA"))
    P.SPECKLED_LINES = True
    old = P.Painter(dump).paint()
    P.SPECKLED_LINES = False
    new = P.Painter(dump).paint()
    if old.shape != cur.shape:
        return f"  {rid}: the committed ground is another size, left alone"
    changed = (old != new).any(axis=2)
    # Only where the ground round the pixel is the old painter's too: a road
    # another tool has since laid somewhere else matches it here and there
    # by chance (the asphalt's grain repeats), and must not get stray paint.
    same = (cur == old).all(axis=2)
    take = changed & same & (F.box_blur(same.astype(np.float32), NEAR) > SURE)
    if not take.any():
        return f"  {rid}: nothing to mend ({int(changed.sum())} line pixels differ, none still the old painter's)"
    cur[take] = new[take]
    Image.fromarray(cur, "RGBA").save(path)
    return (f"  {rid}: mended {int(take.sum())} of {int(changed.sum())} line pixels "
            f"({take.sum() / changed.sum():.0%}) -> {os.path.relpath(path, ROOT)}")


def main() -> None:
    args = sys.argv[1:]
    if not args:
        print(__doc__)
        sys.exit(1)
    dump_dir = args[0]
    wanted = set(args[1:])
    ids = sorted(n[:-5] for n in os.listdir(dump_dir) if n.endswith(".json"))
    jobs = [(dump_dir, rid) for rid in ids if not wanted or rid in wanted]
    with Pool(int(os.environ.get("JOBS", "2"))) as pool:
        for line in pool.imap(mend, jobs):
            if line:
                print(line, flush=True)


if __name__ == "__main__":
    main()
