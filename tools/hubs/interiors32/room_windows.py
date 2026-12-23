#!/usr/bin/env python3
"""Writes where every room's windows and their painted daylight are, what
each window looks out on, and the room's painted wall lamps (sconces, which
RoomWindows lights after dark), for RoomWindows
(scripts/world/room_windows.gd), into data/park/room_windows.json.

The room pictures are painted with the noon light baked in: daylight through
each window falls as a bright shaft across the floor (materials.window_shaft).
RoomWindows turns that light with the clock: it takes the shafts away at
night, warms and stretches them at either end of the day, and shows the view
beyond the glass (pictures.outlook) as it is at that hour. It needs to know
where the painters put them, so this runs the painters (park_rooms.py and the
Ahwahnee's rooms.py) without saving anything and notes each window and shaft
they paint, in the picture's pixels:

    python3 tools/hubs/interiors32/room_windows.py

Run it again whenever a room's windows change.
"""
from __future__ import annotations

import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "ahwahnee32"))
sys.path.insert(0, HERE)

import decor as D  # noqa: E402
import materials as M  # noqa: E402
import park_rooms as PR  # noqa: E402
import pictures  # noqa: E402
import rooms as AR  # noqa: E402
from kit import ROOT  # noqa: E402

OUT = os.path.join(ROOT, "data", "park", "room_windows.json")

_found: dict = {}


def _record() -> None:
    """Wraps the painters' window and shaft calls so each one is noted in
    _found as it is painted."""
    shaft, sash, tall, lancet, lamp = M.window_shaft, D.window, M.tall_window, D.lancet, M.sconce

    def window_shaft(delta, x, w, y_floor, length, strength=0.9, slant=0.5):
        _found["shafts"].append({"x": int(x), "w": int(w), "y": int(y_floor), "len": int(length),
            "strength": round(float(strength), 3), "slant": round(float(slant), 3)})
        return shaft(delta, x, w, y_floor, length, strength, slant)

    def pane(cv, x, y, w, h, room_id, kind):
        name, sx, sy = pictures.outlook(room_id, x, w, h, cv.w)
        _found["panes"].append({"x": int(x), "y": int(y), "w": int(w), "h": int(h), "kind": kind,
            "view": "window_" + name, "at": [int(sx), int(sy)]})

    def window(cv, x, y, w, h, room_id, *args, **kw):
        pane(cv, x, y, w, h, room_id, "sash")
        return sash(cv, x, y, w, h, room_id, *args, **kw)

    def tall_window(cv, x, y, w, h, room_id, transom, *args, **kw):
        pane(cv, x, y + transom, w, h - transom, room_id, "tall")
        return tall(cv, x, y, w, h, room_id, transom, *args, **kw)

    def lancet_window(cv, x, y, w, h, *args, **kw):
        _found["panes"].append({"x": int(x), "y": int(y), "w": int(w), "h": int(h), "kind": "stained"})
        return lancet(cv, x, y, w, h, *args, **kw)

    def sconce(cv, x, y, *args, **kw):
        _found["lamps"].append({"x": int(x), "y": int(y) + 5, "kind": "sconce"})
        return lamp(cv, x, y, *args, **kw)

    M.window_shaft, D.window, M.tall_window, D.lancet, M.sconce = window_shaft, window, tall_window, lancet_window, sconce


def _note(room_id: str, paint) -> dict | None:
    _found.clear()
    _found.update({"panes": [], "shafts": [], "lamps": []})
    paint()
    if not _found["panes"] and not _found["shafts"] and not _found["lamps"]:
        return None
    out = {"panes": list(_found["panes"]), "shafts": list(_found["shafts"])}
    if _found["lamps"]:
        out["lamps"] = list(_found["lamps"])
    return out


def main() -> None:
    _record()
    rooms: dict[str, dict] = {}
    jobs = [(r, lambda r=r: PR.paint(r)) for r in PR.room_ids()]
    jobs += [(k, lambda s=s: PR.paint_spec(s)) for k, s in PR.CURRY.items()]
    jobs += [(k, fn) for k, fn in AR.ROOMS.items()]
    for room_id, paint in jobs:
        found = _note(room_id, paint)
        if found:
            rooms[room_id] = found
            print(room_id, len(found["panes"]), "windows,", len(found["shafts"]), "shafts,", len(found.get("lamps", [])), "wall lamps")
    with open(OUT, "w") as f:
        json.dump(rooms, f, indent=1, sort_keys=True)
        f.write("\n")
    print("wrote", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
