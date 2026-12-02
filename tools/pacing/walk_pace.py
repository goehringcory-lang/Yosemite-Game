#!/usr/bin/env python3
"""Reads user://walk_pace.json (tools/pacing/walk_pace.tscn) and prints, per
outdoor area: real seconds to walk and run across it, the clock minutes that
costs, how fast the clock spins while you do (game minutes per real second,
against the clock's own pace), and the longest stretch of the walk with
nothing to stop for (no place, person, find, note, register or off-trail
spot within reach of the line), in real walking seconds.

  python3 tools/pacing/walk_pace.py [path] [--all]
"""
import json, os, sys

PATH = os.path.expanduser("~/.local/share/godot/app_userdata/Valley Days/walk_pace.json")
# A sight this far off the line still breaks up the walk (you see it).
SEEN = 480.0


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    d = json.load(open(args[0] if args else PATH))
    spm = d["seconds_per_tick"] / d["minutes_per_tick"]
    walk = d["walk_speed"]
    run = walk * d["run_boost"]
    rows = []
    for a in d["areas"]:
        long_side = max(a["w"], a["h"])
        if long_side <= 0:
            continue
        horizontal = a["w"] >= a["h"]
        tw, tr = long_side / walk, long_side / run
        clock_w = tw / spm + a["walk_minutes"]
        spin = clock_w / tw / (1.0 / spm)  # clock speed against its own pace
        start = a["x"] if horizontal else a["y"]
        along = sorted((s[0] if horizontal else s[1]) - start for s in a["sights"])
        stops = [0.0] + [min(max(p, 0.0), long_side) for p in along] + [long_side]
        gap = max(b - c for b, c in zip(stops[1:], stops[:-1])) / walk
        rows.append((a["id"], a["walk_minutes"], tw, tr, clock_w, spin, len(a["sights"]), gap))
    rows.sort(key=lambda r: -r[5])
    print("clock: %.1f real s per game minute; walk %d px/s, run %d px/s" % (spm, walk, run))
    print("%-24s %5s %6s %6s %6s %6s %6s %7s" % ("area", "wm", "walkS", "runS", "clock", "spin", "sights", "deadS"))
    for r in rows:
        if "--all" in sys.argv or r[1] > 0 or r[7] > 12:
            print("%-24s %5d %6.1f %6.1f %6.0f %5.1fx %6d %7.1f" % r)


if __name__ == "__main__":
    main()
