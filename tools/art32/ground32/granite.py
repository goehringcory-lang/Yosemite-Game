"""Glaciated Sierra granite for the 32px ground painter: the bare rock of the
domes, lake basins and rims.

Most of it is bedrock modelled and lit in Blender (tools/blender, "granite"):
long swells, sheets peeling off in broken lips, joints with gravel in them,
polished and weathered patches, a few stones the ice dropped. This lays it
down, darkens it in broad weathered stretches and grows the lichen, in drifts
rather than confetti. A map that is one great rock (Half Dome's summit) is lit
by its own shape instead, with ledges that follow it (_great_rock).

Everything is deterministic from the painter's seed.
"""
from __future__ import annotations

import math

import numpy as np

import field as F
import tiles as TI


def _unit(angle: float) -> tuple[float, float]:
    return math.cos(angle), math.sin(angle)


def _joints(hh: int, ww: int, x0: int, y0: int, angle: float, spacing: float, keep: float,
            run: float, seed: int, warp: np.ndarray) -> np.ndarray:
    """One set of parallel joints: lines 1 pixel wide, broken along their length."""
    c, s = _unit(angle)
    yy, xx = np.mgrid[y0:y0 + hh, x0:x0 + ww].astype(np.float32)
    u = xx * c + yy * s + warp
    # a hand-cracked line: it steps a pixel aside here and there
    u = u + np.floor(F.hash2((xx * -s + yy * c).astype(np.int64) // 9, np.zeros((hh, ww), np.int64), seed + 4) * 2.0)
    v = -xx * s + yy * c
    line = np.floor(u / spacing).astype(np.int64)
    off = (0.15 + F.hash2(line, line * 3 + 7, seed) * 0.7) * spacing
    d = np.abs(u - line * spacing - off)
    seg = np.floor(v / run + F.hash2(line, line * 5, seed + 1)).astype(np.int64)
    roll = F.hash2(line * 13 + 5, seg, seed + 2)
    on_line = F.hash2(line, line * 11 + 3, seed + 3) < keep
    drawn = on_line & (roll > 0.45)
    return drawn & (d < 0.75)


def _great_rock(p, box, relief, st, rnd) -> tuple[np.ndarray, np.ndarray]:
    """A map that is one great rock, lit by its own shape: the tones over
    [param box], and where the ice left it polished. [param st]: too steep to
    walk on."""
    y0, y1, x0, x1 = box
    hh, ww = y1 - y0, x1 - x0
    s = p.seed
    R, Nm, Ns = (a[y0:y1, x0:x1] for a in (p.R, p.Nm, p.Ns))

    # ---- the swell of the rock
    h = F.fbm(p.H, p.W, 192, s + 701, 2)[y0:y1, x0:x1]
    rise = relief + (h - 0.5) * 34.0
    gy, gx = np.gradient(F.blur(rise, 6))
    shine = (gx * 0.55 + gy * 0.45 + 0.7) / np.sqrt(1.0 + gx * gx + gy * gy)
    # flat planes of light, their edges broken along the grain
    t = np.round(2.7 + shine * 5.8 + (Nm - 0.5) * 1.1 + (Ns - 0.5) * 0.4)
    lit = (shine - 0.5) * 3.0
    h = rise / 170.0  # (a shell every 34 pixels up)
    gy, gx = gy / 170.0, gx / 170.0
    mag = np.sqrt(gx * gx + gy * gy) + 1e-6

    # ---- glacial polish: bright patches with a crisp, spalled edge
    ice = rnd.uniform(-0.5, 0.5)  # the way the ice ran, off horizontal
    c, sn = _unit(ice)
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    along = xx * c + yy * sn
    across = -xx * sn + yy * c
    pol_f = F.fbm(p.H, p.W, 68, s + 702, 2)[y0:y1, x0:x1] + (Ns - 0.5) * 0.06
    # one soft step up from the rock round it, a second where the shine lies
    # thickest: no outline, so a patch reads as light on the rock rather than
    # as torn paper on top of it
    polish = (pol_f > 0.66) & (lit > -0.8) & ~st
    t = np.where(polish, np.maximum(t, 7.0), t)
    t = np.where(polish & (pol_f > 0.76), 8.0, t)
    stri = F.hash2(np.floor(across).astype(np.int64), np.floor(along / 22.0 + F.hash2(np.floor(across).astype(np.int64), np.zeros((hh, ww), np.int64), s + 703) * 3).astype(np.int64), s + 704)
    t = np.where(polish & (stri < 0.06), t - 1.0, t)
    t = np.where(polish & (stri > 0.92), t + 1.0, t)

    # ---- exfoliation shells
    # A ledge is a short, crisp thing: it swells out of the rock, runs a few
    # tiles and dies away again (a line of one width the whole length of a
    # contour reads as a hose lying on the slab).
    shells = 5.0
    hs = h * shells
    band = np.floor(hs)
    frac = hs - band
    px_per = 1.0 / (mag * shells)  # art pixels per shell
    d_up = frac * px_per  # distance from the ledge, on the sheet above it
    d_dn = (1.0 - frac) * px_per  # distance from the ledge, on the rock below it
    swell = F.fbm(p.H, p.W, 84, s + 708, 2)[y0:y1, x0:x1]
    stands = np.clip((swell - 0.5) * 5.0, 0.0, 1.0) * (px_per < 150)
    # the ledge faces downhill: toward the light it shines, away it is dark
    face = (gx + gy) / mag  # > 0: downhill is to the upper left, a lit face
    lip = (face > 0.25) & (d_up < 1.8 * stands)
    t = np.where(lip, np.maximum(t, 7.0), t)
    cast = face < -0.25
    t = np.where(cast & (d_dn < 5.5 * stands), np.minimum(t, 5.0), t)
    t = np.where(cast & (d_dn < 1.7 * stands), 3.0, t)

    # ---- joints: a master set and a cross set
    master = rnd.uniform(0.25, 1.2)
    cross = master + rnd.uniform(1.25, 1.85)
    warp = (F.fbm(p.H, p.W, 180, s + 706, 2)[y0:y1, x0:x1] - 0.5) * 44.0
    for k, (ang, spacing, keep, run) in enumerate(((master, 68.0, 0.55, 80.0), (cross, 122.0, 0.42, 60.0))):
        thin = _joints(hh, ww, x0, y0, ang, spacing, keep, run, s + 710 + k * 10, warp if k == 0 else -warp * 0.6)
        thin = thin & ~st  # (the joints run out where the rock curves away)
        t = np.where(thin, np.minimum(t - 2.0, 4.0), t)

    # ---- an aplite dike, now and then, straight across the lot
    n_dikes = int(np.clip(round(hh * ww / 700000.0 + rnd.uniform(-0.4, 0.5)), 0, 3))
    for i in range(n_dikes):
        ang = rnd.uniform(0, math.pi)
        dc, ds = _unit(ang)
        px, py = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        run = (xx - px) * dc + (yy - py) * ds
        dist = (xx - px) * (-ds) + (yy - py) * dc + (Nm - 0.5) * 10.0
        long = rnd.uniform(140, 380)
        # it pinches out at both ends
        width = rnd.uniform(1.4, 2.4) * np.sqrt(np.clip(1.0 - (run / long) ** 2, 0.0, 1.0))
        dike = np.abs(dist) < width
        t = np.where(dike, 8.0, t)

    # ---- crystals: a thin salt and pepper
    # (grains of one or two pixels: feldspar, then mica)
    t += (R > 0.975)
    t -= (R < 0.025)
    fleck = F.hash2((xx + yy).astype(np.int64) // 2, (xx - yy).astype(np.int64) // 2, s + 707)
    t += (fleck > 0.985)
    t -= (fleck < 0.018)
    return t, polish


def slab(p, tone: np.ndarray, slab_mask: np.ndarray, over: np.ndarray, over_m: np.ndarray,
         ramps: dict, colors: dict, steep: np.ndarray | None = None, relief: np.ndarray | None = None) -> None:
    """Paints the granite of [param slab_mask] into [param tone] (and a few
    flecks into the overlay). [param p] is the Painter. [param relief] is how
    high the rock stands, in pixels, where the map is one great rock with a
    shape of its own (dome.py): the light and the ledges follow it."""
    ys, xs = np.nonzero(slab_mask)
    if len(ys) == 0:
        return
    y0, y1, x0, x1 = int(ys.min()), int(ys.max()) + 1, int(xs.min()), int(xs.max()) + 1
    hh, ww = y1 - y0, x1 - x0
    s = p.seed
    sub = slab_mask[y0:y1, x0:x1]
    Nl = p.Nl[y0:y1, x0:x1]
    Nm = p.Nm[y0:y1, x0:x1]
    Np = p.Np[y0:y1, x0:x1]
    rnd = F.rng(s + 700)
    st = steep[y0:y1, x0:x1] if steep is not None else np.zeros((hh, ww), bool)

    lying = []
    if relief is None:
        # the bedrock modelled in Blender, darker in broad weathered stretches
        thing, step = TI.square("granite", p.H, p.W, s)
        thing, step = thing[y0:y1, x0:x1], step[y0:y1, x0:x1]
        weathered = (Nl * 0.8 + Nm * 0.2) < 0.3
        t = np.where(thing == 0, 6.0 + step, 6.0) - weathered
        polish = np.zeros((hh, ww), bool)
        for k, names in TI.THINGS.items():
            for i, name in enumerate(names):
                lying.append(((thing == k) & (step == i), colors[name]))
    else:
        t, polish = _great_rock(p, (y0, y1, x0, x1), relief[y0:y1, x0:x1], st, rnd)
    tone[y0:y1, x0:x1][sub] = t[sub]

    # ---- gravel in the joints, stones, lichen (the overlay)
    def put(mask_local: np.ndarray, color) -> None:
        m = mask_local & sub
        o = over[y0:y1, x0:x1]
        o[m] = color
        over_m[y0:y1, x0:x1] |= m

    for at, color in lying:
        put(at, color)

    # lichen: pale green and near-black crusts in drifts on the weathered rock
    drift = (Np > 0.58) & ~polish & sub
    # crusts: ragged rosettes a few pixels across, not single specks
    ly_, lx_, pick = F.scatter(hh, ww, 9, 0.34, s + 750, drift)
    shapes = (([".aa.", "aaaa", ".aab"], "lichen", "lichen_dk"), ([".a.a", "aaa.", ".aab", "..b."], "lichen", "lichen_dk"),
              (["aa.", "aaa", ".aa"], "lichen_dk", "lichen_dk"), (["a.a", ".a.", "ab."], "lichen_dk", "lichen_dk"))
    for i, (rows, a, b) in enumerate(shapes):
        sel = (pick * len(shapes)).astype(int) == i
        for dy, row in enumerate(rows):
            for dx, ch in enumerate(row):
                if ch == ".":
                    continue
                yv = np.clip(ly_[sel] + dy, 0, hh - 1)
                xv = np.clip(lx_[sel] + dx, 0, ww - 1)
                ok = sub[yv, xv]
                over[y0 + yv[ok], x0 + xv[ok]] = colors[a if ch == "a" else b]
                over_m[y0 + yv[ok], x0 + xv[ok]] = True
    oy, ox, _ = F.scatter(hh, ww, 18, 0.1, s + 751, drift & (Nm > 0.55))
    for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1), (0, 2), (2, 1)):
        yv = np.clip(oy + dy, 0, hh - 1)
        xv = np.clip(ox + dx, 0, ww - 1)
        ok = sub[yv, xv]
        over[y0 + yv[ok], x0 + xv[ok]] = colors["lichen_o"]
        over_m[y0 + yv[ok], x0 + xv[ok]] = True


def fellfield(p, tone: np.ndarray, mask: np.ndarray, over: np.ndarray, over_m: np.ndarray,
              ramps: dict, colors: dict, dots, cushions: list) -> None:
    """The ground above the trees: frost-shattered stones lying flat on grit,
    sorted by the freeze and thaw into stripes of coarse and fine, with
    cushion plants in the lee of the bigger stones."""
    ys, xs = np.nonzero(mask)
    y0, y1, x0, x1 = int(ys.min()), int(ys.max()) + 1, int(xs.min()), int(xs.max()) + 1
    hh, ww = y1 - y0, x1 - x0
    s = p.seed
    sub = mask[y0:y1, x0:x1]
    Nm = p.Nm[y0:y1, x0:x1]
    Nl = p.Nl[y0:y1, x0:x1]
    # grit and plates, a step darker in the hollows
    t = 4.5 + (Nl > 0.45) + TI.square("fellfield", p.H, p.W, s)[1][y0:y1, x0:x1]
    coarse = F.fbm(p.H, p.W, 44, s + 760, 2)[y0:y1, x0:x1]
    tone[y0:y1, x0:x1][sub] = t[sub]
    # cushion plants and a little lichen on the stones
    dens = np.zeros(mask.shape, np.float32)
    dens[y0:y1, x0:x1] = np.where(coarse < 0.5, 0.3, 0.1)
    dots(14, dens, 770, mask, cushions)
    ly, lx, _ = F.scatter(hh, ww, 12, 0.12, s + 771, sub & (Nm > 0.5))
    for dy, dx in ((0, 0), (0, 1), (1, 0), (1, 1), (0, 2)):
        yv = np.clip(ly + dy, 0, hh - 1)
        xv = np.clip(lx + dx, 0, ww - 1)
        over[y0 + yv, x0 + xv] = colors["lichen_o"]
        over_m[y0 + yv, x0 + xv] = True
