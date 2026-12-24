"""Which buildings are built here, and the ones with a shape of their own."""
from __future__ import annotations

import importlib.util
import os

import parts
import fine
import kit as T  # noqa: F401


def _load(leaf):
    """A painter from tools/art32/buildings32, under a name of its own."""
    at = os.path.join(parts.solid.ROOT, "tools", "art32", "buildings32", leaf + ".py")
    spec = importlib.util.spec_from_file_location("buildings32_" + leaf, at)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    parts.install()                                     # it put fine.py's parts back
    return mod


_paint = _load("paint")
_odd = _load("structures")
HOUSES, STRUCTURES = _paint.HOUSES, _odd.STRUCTURES
# painted by the props and vehicles painters since (outdoor32, vehicles32)
THEIRS = ("buildings/stables_corral", "buildings/stables_hitch", "buildings/stables_loads", "badger_pass/lift_",
          "tuolumne/sunrise_stone_stair", "tuolumne/sunrise_spring_box")
NAMES = [n for n in (*HOUSES, *STRUCTURES) if n not in _paint.ELSEWHERE and not n.startswith(THEIRS)]
OWN: dict = {}                                          # filled by own.py, odd.py
# pictures that are not in the painters' lists: name -> (w, h, paint, "snow lit")
MORE: dict = {}                                         # filled by home.py, camp.py


def build(name, w, h, seed):
    if name in MORE:
        cv = fine.Canvas(w // 2, h // 2)
        MORE[name][2](cv, seed)
        return cv
    if name in OWN:
        cv = fine.Canvas(w // 2, h // 2)
        OWN[name](cv, seed)
        return cv
    if name in STRUCTURES:
        cv = fine.Canvas(w // 2, h // 2)
        paint, *more = STRUCTURES[name]
        paint(cv, seed, *more)
        return cv
    s = HOUSES[name]
    if "paint" in s:
        return s["paint"](w // 2, h // 2, s, seed)
    return _paint.house(w // 2, h // 2, s, seed)
