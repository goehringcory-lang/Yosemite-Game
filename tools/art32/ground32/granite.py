"""Glaciated Sierra granite for the 32px ground painter: the bare rock of the
domes, lake basins and rims.

The first slabs were three greys in camouflage blotches with wandering lines.
This paints what the ice left, in tone steps of the painter's granite ramp
(the light is from the upper left, as everywhere on the ground):

- broad swells of rock, lit on the side toward the light and shaded on the
  far side, so a slab reads as rounded (roches moutonnees) and not as a floor;
- exfoliation shells: the rock peels in curved sheets, each one ending in a
  ledge that is bright where it faces the light and throws a shadow where it
  faces away;
- two sets of joints crossing the whole slab in straight, nearly parallel
  lines (the master joints that set the grain of the park), some of them
  filled with grus and a line of sedge;
- glacial polish in patches, near white, with striations along the way the
  ice ran, breaking off at a crisp edge where the polished rind has spalled;
- a pale aplite dike or two, dead straight across everything else;
- dark inclusions (the "raisins" in the granodiorite), a thin salt and
  pepper of crystals, weathering pans (some holding water), and lichen in
  drifts rather than confetti.

Everything is deterministic from the painter's seed.
"""
from __future__ import annotations

import math

import numpy as np

import field as F


def _unit(angle: float) -> tuple[float, float]:
    return math.cos(angle), math.sin(angle)


def _joints(hh: int, ww: int, x0: int, y0: int, angle: float, spacing: float, keep: float,
            run: float, seed: int, warp: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """One set of parallel joints. Returns (on the joint, joint is a wide one
    filled with grus). Lines are 1 art pixel wide, broken along their length."""
    c, s = _unit(angle)
    yy, xx = np.mgrid[y0:y0 + hh, x0:x0 + ww].astype(np.float32)
    u = xx * c + yy * s + warp
    v = -xx * s + yy * c
    line = np.floor(u / spacing).astype(np.int64)
    off = (0.15 + F.hash2(line, line * 3 + 7, seed) * 0.7) * spacing
    d = np.abs(u - line * spacing - off)
    seg = np.floor(v / run + F.hash2(line, line * 5, seed + 1)).astype(np.int64)
    roll = F.hash2(line * 13 + 5, seg, seed + 2)
    on_line = F.hash2(line, line * 11 + 3, seed + 3) < keep
    drawn = on_line & (roll > 0.45)
    wide = drawn & (roll > 0.88)
    return drawn & (d < 0.62), wide & (d < 1.45)


def slab(p, tone: np.ndarray, slab_mask: np.ndarray, over: np.ndarray, over_m: np.ndarray,
         ramps: dict, colors: dict, steep: np.ndarray | None = None) -> None:
    """Paints the granite of [param slab_mask] into [param tone] (and a few
    flecks into the overlay). [param p] is the Painter."""
    ys, xs = np.nonzero(slab_mask)
    if len(ys) == 0:
        return
    y0, y1, x0, x1 = int(ys.min()), int(ys.max()) + 1, int(xs.min()), int(xs.max()) + 1
    hh, ww = y1 - y0, x1 - x0
    s = p.seed
    sub = slab_mask[y0:y1, x0:x1]
    R = p.R[y0:y1, x0:x1]
    Nl = p.Nl[y0:y1, x0:x1]
    Nm = p.Nm[y0:y1, x0:x1]
    Np = p.Np[y0:y1, x0:x1]
    Ns = p.Ns[y0:y1, x0:x1]
    rnd = F.rng(s + 700)
    st = steep[y0:y1, x0:x1] if steep is not None else np.zeros((hh, ww), bool)

    # ---- the swell of the rock
    h = F.fbm(p.H, p.W, 96, s + 701, 2)[y0:y1, x0:x1]
    gy, gx = np.gradient(F.blur(h, 4))
    mag = np.sqrt(gx * gx + gy * gy) + 1e-6
    lit = -(gx + gy)
    scale = np.percentile(np.abs(lit), 80) + 1e-6
    lit = lit / scale + (Ns - 0.5) * 0.12
    t = np.full((hh, ww), 6.0, np.float32)
    t += (lit > 0.7)
    t -= (lit < -0.8)
    # weathered, lichen-grey rock in broad patches against the cleaner rock
    t -= ((Nl * 0.8 + Nm * 0.2) < 0.3) & (lit > -0.8)

    # ---- glacial polish: bright patches with a crisp, spalled edge
    ice = rnd.uniform(-0.5, 0.5)  # the way the ice ran, off horizontal
    c, sn = _unit(ice)
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    along = xx * c + yy * sn
    across = -xx * sn + yy * c
    pol_f = F.fbm(p.H, p.W, 34, s + 702, 2)[y0:y1, x0:x1] + (Ns - 0.5) * 0.06
    polish = (pol_f > 0.67) & (lit > -0.8) & ~st
    rind = (pol_f > 0.67) & ~st & ~(F.box_blur(polish.astype(np.float32), 1) > 0.99)
    t = np.where(polish, 8.0, t)
    stri = F.hash2(np.floor(across).astype(np.int64), np.floor(along / 11.0 + F.hash2(np.floor(across).astype(np.int64), np.zeros((hh, ww), np.int64), s + 703) * 3).astype(np.int64), s + 704)
    t = np.where(polish & (stri < 0.07), 7.0, t)
    t = np.where(polish & (stri > 0.9), 9.0, t)
    # the rind stands a hair proud: light on its upper left edge, dark below
    pg_y, pg_x = np.gradient(F.blur(polish.astype(np.float32), 1))
    t = np.where(rind & (pg_x + pg_y > 0.02), 9.0, t)
    t = np.where(rind & (pg_x + pg_y < -0.02), 5.0, t)

    # ---- exfoliation shells
    shells = 7.0
    hs = h * shells
    band = np.floor(hs)
    frac = hs - band
    px_per = 1.0 / (mag * shells)  # art pixels per shell
    d_up = frac * px_per  # distance from the ledge, on the sheet above it
    d_dn = (1.0 - frac) * px_per  # distance from the ledge, on the rock below it
    kept = (F.hash2(band.astype(np.int64), band.astype(np.int64) * 7 + 1, s + 705) < 0.72) & (Np > 0.3) & (px_per < 60)
    kept_dn = (F.hash2((band + 1).astype(np.int64), (band + 1).astype(np.int64) * 7 + 1, s + 705) < 0.72) & (Np > 0.3) & (px_per < 60)
    # the ledge faces downhill: toward the light it shines, away it is dark
    face = (gx + gy) / mag  # > 0: downhill is to the upper left, a lit face
    lip = kept & (d_up < 1.0)
    t = np.where(lip & (face > 0.25), np.maximum(t, 7.0), t)
    t = np.where(lip & (face <= -0.25), 3.0, t)
    cast = kept_dn & (face < -0.25)
    t = np.where(cast & (d_dn < 1.2), 2.0, t)
    t = np.where(cast & (d_dn >= 1.2) & (d_dn < 3.2), np.minimum(t, 4.0), t)
    t = np.where(cast & (d_dn >= 3.2) & (d_dn < 5.0), np.minimum(t, 5.0), t)
    litface = kept_dn & (face > 0.25) & (d_dn < 1.5)
    t = np.where(litface, np.maximum(t, 7.0), t)

    # ---- joints: a master set and a cross set
    master = rnd.uniform(0.25, 1.2)
    cross = master + rnd.uniform(1.25, 1.85)
    warp = (F.fbm(p.H, p.W, 90, s + 706, 2)[y0:y1, x0:x1] - 0.5) * 22.0
    grus = np.zeros((hh, ww), bool)
    for k, (ang, spacing, keep, run) in enumerate(((master, 34.0, 0.55, 40.0), (cross, 61.0, 0.42, 30.0))):
        thin, wide = _joints(hh, ww, x0, y0, ang, spacing, keep, run, s + 710 + k * 10, warp if k == 0 else -warp * 0.6)
        t = np.where(thin, np.minimum(t - 2.0, 4.0), t)
        grus |= wide

    # ---- an aplite dike or two, straight across the lot
    n_dikes = int(np.clip(round(sub.sum() / 60000.0 + rnd.uniform(-0.3, 0.6)), 1, 5))
    for i in range(n_dikes):
        ang = rnd.uniform(0, math.pi)
        dc, ds = _unit(ang)
        px, py = rnd.uniform(x0, x1), rnd.uniform(y0, y1)
        dist = (xx - px) * (-ds) + (yy - py) * dc
        run = (xx - px) * dc + (yy - py) * ds
        width = rnd.uniform(1.0, 1.9)
        fade = np.abs(run) < rnd.uniform(90, 260)
        dike = fade & (np.abs(dist) < width)
        t = np.where(dike, 9.0, t)
        t = np.where(fade & (dist >= width) & (dist < width + 1.0), np.minimum(t, 5.0), t)

    # ---- crystals: a thin salt and pepper
    t += (R > 0.972)
    t -= (R < 0.035)

    tone[y0:y1, x0:x1][sub] = t[sub]

    # ---- inclusions, pans, grus in the joints, lichen (the overlay)
    g = ramps["granite"]

    def put(mask_local: np.ndarray, color) -> None:
        m = mask_local & sub
        o = over[y0:y1, x0:x1]
        o[m] = color
        over_m[y0:y1, x0:x1] |= m

    # dark inclusions: little ovals
    iy, ix, pick = F.scatter(hh, ww, 44, 0.3, s + 730, sub)
    inc = np.zeros((hh, ww), bool)
    for yv, xv, pk in zip(iy, ix, pick):
        rx = 1 + int(pk * 3)
        ry = 1 + int((pk * 7) % 1 * 2)
        ya, yb, xa, xb = max(yv - ry, 0), min(yv + ry + 1, hh), max(xv - rx, 0), min(xv + rx + 1, ww)
        ly, lx = np.mgrid[ya:yb, xa:xb]
        inc[ya:yb, xa:xb] |= ((lx - xv) / (rx + 0.3)) ** 2 + ((ly - yv) / (ry + 0.3)) ** 2 <= 1.0
    put(inc, g[3])
    hi = np.zeros_like(inc)
    hi[:-1, :] = inc[1:, :] & ~inc[:-1, :]
    put(hi & (R > 0.5), g[8])

    # weathering pans: shallow ovals, shadowed under the near rim, some wet
    py_, px_, pick = F.scatter(hh, ww, 76, 0.3, s + 740, sub & ~polish & ~st)
    # Rainwater in a pan: dark wet rock with the sky on it. Not the river's
    # teal, which the water shader would take for a pond and mirror.
    pool, pool_dk, pool_hi = (np.array(c, np.uint8) for c in ((62, 66, 76), (48, 51, 60), (150, 157, 167)))
    for yv, xv, pk in zip(py_, px_, pick):
        rx = 3.5 + pk * 4.0
        ry = 2.0 + ((pk * 5) % 1) * 2.0
        ya, yb = max(int(yv - ry - 2), 0), min(int(yv + ry + 3), hh)
        xa, xb = max(int(xv - rx - 2), 0), min(int(xv + rx + 3), ww)
        ly, lx = np.mgrid[ya:yb, xa:xb].astype(np.float32)
        e = ((lx - xv) / rx) ** 2 + ((ly - yv) / ry) ** 2
        inside = e <= 1.0
        if not (inside & sub[ya:yb, xa:xb]).any() or not sub[ya:yb, xa:xb][inside].all():
            continue
        side = ((lx - xv) / rx + (ly - yv) / ry)
        wet = (pk * 13) % 1 < 0.3
        o = over[y0 + ya:y0 + yb, x0 + xa:x0 + xb]
        om = over_m[y0 + ya:y0 + yb, x0 + xa:x0 + xb]
        floor = pool if wet else g[5]
        o[inside] = floor
        o[inside & (e > 0.55) & (side < -0.35)] = g[2]  # shadow under the near rim
        o[inside & (e > 0.6) & (side > 0.45)] = pool_hi if wet else g[7]
        if wet:
            o[inside & (e < 0.18)] = pool_dk
        rim = (e > 1.0) & (e <= 1.0 + 2.2 / min(rx, ry)) & (side > 0.3)
        o[rim] = g[8]
        om |= inside | rim

    # grus and sedge in the wide joints
    sand = ramps["sand"]
    turf = ramps["dryturf"] if p.high else ramps["grass"]
    put(grus, sand[3])
    put(grus & (R > 0.55), sand[4])
    put(grus & (R < 0.22), turf[5])
    put(grus & (R < 0.09), turf[7])
    up = np.zeros_like(grus)
    up[:-1, :] = grus[1:, :]
    put(up & ~grus & (R < 0.12), turf[6])

    # lichen: pale green and near-black crusts in drifts on the weathered rock
    drift = (Np > 0.58) & ~polish & sub & ~inc
    ly_, lx_, pick = F.scatter(hh, ww, 4, 0.34, s + 750, drift)
    for i, (dy, dx, col) in enumerate(((0, 0, "lichen"), (0, 1, "lichen"), (1, 0, "lichen_dk"), (0, 0, "lichen_dk"))):
        sel = (pick * 4).astype(int) == i
        yv = np.clip(ly_[sel] + dy, 0, hh - 1)
        xv = np.clip(lx_[sel] + dx, 0, ww - 1)
        ok = sub[yv, xv]
        over[y0 + yv[ok], x0 + xv[ok]] = colors[col]
        over_m[y0 + yv[ok], x0 + xv[ok]] = True
        if i < 2:
            over[y0 + ly_[sel], x0 + lx_[sel]] = colors[col]
            over_m[y0 + ly_[sel], x0 + lx_[sel]] = True
    oy, ox, _ = F.scatter(hh, ww, 9, 0.1, s + 751, drift & (Nm > 0.55))
    over[y0 + oy, x0 + ox] = colors["lichen_o"]
    over_m[y0 + oy, x0 + ox] = True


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
    R = p.R[y0:y1, x0:x1]
    Ns = p.Ns[y0:y1, x0:x1]
    Nm = p.Nm[y0:y1, x0:x1]
    Nl = p.Nl[y0:y1, x0:x1]
    # grit, a step darker in the hollows
    t = 4.0 + (Nl > 0.45) + (Ns > 0.6) * 1.0 - (R < 0.06) + (R > 0.95)
    # sorted ground: where the coarse field runs high the stones are big
    coarse = F.fbm(p.H, p.W, 22, s + 760, 2)[y0:y1, x0:x1]
    for cell, seed, keep_lo, keep_hi in ((9, 761, 0.12, 0.7), (5, 765, 0.2, 0.55)):
        bid, d1, gap, bdx, bdy = F.voronoi(hh, ww, cell, s + seed)
        keep = keep_lo + (keep_hi - keep_lo) * np.clip((coarse - 0.35) * 3.0, 0.0, 1.0)
        on = F.hash2(bid, bid * 7, s + seed + 1) < keep
        size = 0.26 + F.hash2(bid, bid * 3, s + seed + 2) * 0.14
        # flat, platy stones: wider than they are tall
        inside = on & (np.maximum(np.abs(bdx) * 0.8, np.abs(bdy) * 1.25) * 0.6 + d1 * 0.4 < cell * size)
        base = 5.0 + np.floor(F.hash2(bid, bid * 5, s + seed + 3) * 2.6)
        lit = (-bdx - bdy) / cell
        bt = base + (lit > 0.1) * 1.0 - (lit < -0.2) * 1.5
        shadow = np.zeros_like(inside)
        shadow[1:, 1:] = inside[:-1, :-1]
        t = np.where(shadow & ~inside, np.minimum(t, 2.0), t)
        t = np.where(inside, bt, t)
    tone[y0:y1, x0:x1][sub] = t[sub]
    # cushion plants and a little lichen on the stones
    dens = np.zeros(mask.shape, np.float32)
    dens[y0:y1, x0:x1] = np.where(coarse < 0.5, 0.3, 0.1)
    dots(7, dens, 770, mask, cushions)
    ly, lx, _ = F.scatter(hh, ww, 6, 0.12, s + 771, sub & (Nm > 0.5))
    over[y0 + ly, x0 + lx] = colors["lichen_o"]
    over_m[y0 + ly, x0 + lx] = True
