#!/usr/bin/env python3
"""The ground's crisp edges, laid on by paint.py before the tones become
colours: where turf stands over bare ground, a lit lip along its foot, a dark
line under that and the shadow it casts onto the dirt below. Everything is a
pixel or two of the ground's own ramps.
"""
from __future__ import annotations

import numpy as np

TURF = ("grass", "alpine", "dryturf", "sedge")
BARE = ("duff", "needles", "litter", "straw", "soil", "grit", "firduff", "trail", "sand", "camp", "bed")
LITTER = ("duff", "needles", "litter", "firduff")


def _shift_up(mask: np.ndarray, n: int) -> np.ndarray:
    """mask moved n pixels up: true where the pixel n below was true."""
    out = np.zeros_like(mask)
    out[:-n] = mask[n:]
    return out


def _shift_down(mask: np.ndarray, n: int) -> np.ndarray:
    out = np.zeros_like(mask)
    out[n:] = mask[:-n]
    return out


def edges(tone: np.ndarray, material: np.ndarray, mats: dict, skip: np.ndarray) -> None:
    """Edits [param tone] in place. [param material] indexes [param mats];
    [param skip] marks pixels something else is painted over."""
    turf = np.isin(material, [mats[n] for n in TURF]) & ~skip
    bare = np.isin(material, [mats[n] for n in BARE]) & ~skip
    # Under the trees the turf thins out into the litter: half the step there,
    # or the forest floor turns into a jigsaw of outlined pieces.
    litter = np.isin(material, [mats[n] for n in LITTER]) & ~skip
    lip = turf & (_shift_up(bare, 1) | _shift_up(bare, 2))
    onto_litter = _shift_up(litter, 1) | _shift_up(litter, 2)
    foot = bare & _shift_down(turf, 1)
    cast = bare & ~foot & ~litter & (_shift_down(turf, 2) | _shift_down(turf, 3) | _shift_down(turf, 4))
    tone[lip] += np.where(onto_litter[lip], 1.0, 2.0)
    tone[foot] -= np.where(litter[foot], 1.0, 2.0)
    tone[cast] -= 1.0
    # and a single soft step down the turf's other sides
    side = bare & ~foot & ~cast & ~litter
    near = np.zeros_like(side)
    near[:, 1:] |= turf[:, :-1]
    near[:, :-1] |= turf[:, 1:]
    near[:-1] |= turf[1:]
    tone[side & near] -= 1.0
