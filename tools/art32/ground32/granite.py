"""Glaciated Sierra granite for the 32px ground painter: the bare rock of the
domes, lake basins and rims.

The first slabs were three greys in camouflage blotches with wandering lines.
This paints what the ice left, in tone steps of the painter's granite ramp
(the light is from the upper left, as everywhere on the ground):

- broad swells of rock, lit on the side toward the light and shaded on the
  far side, so a slab reads as rounded (roches moutonnees) and not as a floor;
- exfoliation shells: the rock peels in curved sheets, here and there one
  ending in a short ledge that is bright where it faces the light and throws a
  thin shadow where it faces away;
- two sets of joints crossing the whole slab in straight, nearly parallel
  lines (the master joints that set the grain of the park), some of them
  filled with grus and a line of sedge;
- glacial polish in patches a step paler than the rock round them, with
  striations along the way the ice ran;
- a pale aplite dike now and then, straight across everything else;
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
    wide = drawn & (roll > 0.94)
    return drawn & (d < 0.75), wide & (d < 2.6)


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
    R = p.R[y0:y1, x0:x1]
    Nl = p.Nl[y0:y1, x0:x1]
    Nm = p.Nm[y0:y1, x0:x1]
    Np = p.Np[y0:y1, x0:x1]
    Ns = p.Ns[y0:y1, x0:x1]
    rnd = F.rng(s + 700)
    st = steep[y0:y1, x0:x1] if steep is not None else np.zeros((hh, ww), bool)

    # ---- the swell of the rock
    h = F.fbm(p.H, p.W, 192, s + 701, 2)[y0:y1, x0:x1]
    gy, gx = np.gradient(F.blur(h, 8))
    mag = np.sqrt(gx * gx + gy * gy) + 1e-6
    lit = gx + gy
    scale = np.percentile(np.abs(lit), 80) + 1e-6
    lit = lit / scale + (Ns - 0.5) * 0.12
    t = np.full((hh, ww), 6.0, np.float32)
    t += (lit > 0.7)
    t -= (lit < -0.8)
    # weathered, lichen-grey rock in broad patches against the cleaner rock
    t -= ((Nl * 0.8 + Nm * 0.2) < 0.3) & (lit > -0.8)
    if relief is not None:
        rise = relief[y0:y1, x0:x1] + (h - 0.5) * 34.0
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
    grus = np.zeros((hh, ww), bool)
    for k, (ang, spacing, keep, run) in enumerate(((master, 68.0, 0.55, 80.0), (cross, 122.0, 0.42, 60.0))):
        thin, wide = _joints(hh, ww, x0, y0, ang, spacing, keep, run, s + 710 + k * 10, warp if k == 0 else -warp * 0.6)
        if relief is not None:
            thin, wide = thin & ~st, wide & ~st  # (the joints run out where the rock curves away)
        t = np.where(thin, np.minimum(t - 2.0, 4.0), t)
        grus |= wide

    # ---- an aplite dike, now and then, straight across the lot
    n_dikes = int(np.clip(round(sub.sum() / 700000.0 + rnd.uniform(-0.4, 0.5)), 0, 3))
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

    tone[y0:y1, x0:x1][sub] = t[sub]

    # ---- inclusions, pans, grus in the joints, lichen (the overlay)
    g = ramps["granite"]

    def put(mask_local: np.ndarray, color) -> None:
        m = mask_local & sub
        o = over[y0:y1, x0:x1]
        o[m] = color
        over_m[y0:y1, x0:x1] |= m

    # dark inclusions: little ovals
    iy, ix, pick = F.scatter(hh, ww, 88, 0.3, s + 730, sub)
    inc = np.zeros((hh, ww), bool)
    for yv, xv, pk in zip(iy, ix, pick):
        rx = 2 + int(pk * 6)
        ry = 2 + int((pk * 7) % 1 * 3)
        ya, yb, xa, xb = max(yv - ry, 0), min(yv + ry + 1, hh), max(xv - rx, 0), min(xv + rx + 1, ww)
        ly, lx = np.mgrid[ya:yb, xa:xb]
        inc[ya:yb, xa:xb] |= ((lx - xv) / (rx + 0.3)) ** 2 + ((ly - yv) / (ry + 0.3)) ** 2 <= 1.0
    put(inc, g[3])
    hi = np.zeros_like(inc)
    hi[:-1, :] = inc[1:, :] & ~inc[:-1, :]
    put(hi & (R > 0.5), g[8])

    # weathering pans: shallow ovals, shadowed under the near rim, some wet
    py_, px_, pick = F.scatter(hh, ww, 152, 0.3, s + 740, sub & ~polish & ~st)
    # Rainwater in a pan: dark wet rock with the sky on it. Not the river's
    # teal, which the water shader would take for a pond and mirror.
    pool, pool_dk, pool_hi = (np.array(c, np.uint8) for c in ((62, 66, 76), (48, 51, 60), (150, 157, 167)))
    for yv, xv, pk in zip(py_, px_, pick):
        rx = 7.0 + pk * 8.0
        ry = 4.0 + ((pk * 5) % 1) * 4.0
        ya, yb = max(int(yv - ry - 5), 0), min(int(yv + ry + 6), hh)
        xa, xb = max(int(xv - rx - 5), 0), min(int(xv + rx + 6), ww)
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
        rim = (e > 1.0) & (e <= 1.0 + 4.4 / min(rx, ry)) & (side > 0.3)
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
    R = p.R[y0:y1, x0:x1]
    Ns = p.Ns[y0:y1, x0:x1]
    Nm = p.Nm[y0:y1, x0:x1]
    Nl = p.Nl[y0:y1, x0:x1]
    # grit, a step darker in the hollows
    t = 4.0 + (Nl > 0.45) + (Ns > 0.6) * 1.0 - (R < 0.06) + (R > 0.95)
    # sorted ground: where the coarse field runs high the stones are big
    coarse = F.fbm(p.H, p.W, 44, s + 760, 2)[y0:y1, x0:x1]
    for cell, seed, keep_lo, keep_hi in ((18, 761, 0.12, 0.7), (10, 765, 0.2, 0.55)):
        bid, d1, gap, bdx, bdy = F.voronoi(hh, ww, cell, s + seed)
        keep = keep_lo + (keep_hi - keep_lo) * np.clip((coarse - 0.35) * 3.0, 0.0, 1.0)
        on = F.hash2(bid, bid * 7, s + seed + 1) < keep
        size = 0.26 + F.hash2(bid, bid * 3, s + seed + 2) * 0.14
        # flat, platy stones: wider than they are tall
        inside = on & (np.maximum(np.abs(bdx) * 0.8, np.abs(bdy) * 1.25) * 0.6 + d1 * 0.4 < cell * size)
        base = 5.0 + np.floor(F.hash2(bid, bid * 5, s + seed + 3) * 2.6)
        lit = (-bdx - bdy) / cell
        bt = base + (lit > 0.1) * 1.0 - (lit < -0.2) * 1.5
        bt = bt + (R > 0.955) - (R < 0.035)
        shadow = np.zeros_like(inside)
        shadow[2:, 2:] = inside[:-2, :-2]
        t = np.where(shadow & ~inside, np.minimum(t, 2.0), t)
        t = np.where(inside, bt, t)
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
