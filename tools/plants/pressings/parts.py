"""Plant parts for the pressed specimens: leaves, stems, needles, cones,
flowers, fruits and roots, each drawn the way a botanical illustrator would
show it (lit half and shaded half, ink edge, veins, the diagnostic bits).

Angles are degrees, 0 = up, 90 = right. Sizes are final pixels.
"""

import math

import numpy as np

from draw import (Canvas, along, arc, bezier, ink_of, length_of, mix, polar,
                  rgb, rng, shade, v)


# ---------------------------------------------------------------- fills

def axis_fill(base, angle, length, c0, c1, side=None, side_k=0.0):
    """Colour that runs from c0 at base to c1 along the leaf's axis, optionally
    darker on one side of it (side = +1 right, -1 left)."""
    d = polar((0, 0), angle, 1.0)
    n = v(d[1] * -1, d[0]) * -1  # right-hand normal
    n = v(-d[1], d[0])
    a0, a1 = rgb(c0), rgb(c1)

    def f(xs, ys):
        rx, ry = xs - base[0], ys - base[1]
        t = np.clip((rx * d[0] + ry * d[1]) / max(length, 1e-3), 0, 1)[..., None]
        col = a0 * (1 - t) + a1 * t
        if side is not None and side_k:
            s = (rx * n[0] + ry * n[1]) * side
            k = np.clip(s / 6.0, 0, 1)[..., None] * side_k
            col = col * (1 - k) + col * 0.72 * k
        return col
    return f


def radial_fill(center, r, c0, c1):
    a0, a1 = rgb(c0), rgb(c1)

    def f(xs, ys):
        t = np.clip(np.hypot(xs - center[0], ys - center[1]) / max(r, 1e-3), 0, 1)[..., None]
        return a0 * (1 - t) + a1 * t
    return f


# ---------------------------------------------------------------- leaf profiles

def profile(shape, t):
    t = min(max(t, 0.0), 1.0)
    if shape == "lanceolate":
        return math.sin(math.pi * t ** 0.62) ** 0.9
    if shape == "elliptic":
        return math.sin(math.pi * t) ** 0.62
    if shape == "ovate":
        return math.sin(math.pi * t ** 0.72) ** 0.6
    if shape == "obovate":
        return math.sin(math.pi * t ** 1.45) ** 0.6
    if shape == "oblong":
        return min(1.0, (math.sin(math.pi * t) ** 0.3) * 1.05)
    if shape == "linear":
        return min(1.0, t * 8) * min(1.0, (1 - t) * 3.2)
    if shape == "round":
        return math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2))
    if shape == "spatulate":
        return 0.28 + 0.72 * math.sin(math.pi * t ** 2.2) ** 0.6 if t < 0.97 else (1 - t) * 10
    if shape == "awl":
        return (1 - t) ** 0.8
    if shape == "deltoid":
        return min(1.0, t * 6) * (1 - t) ** 0.9
    if shape == "kidney":
        return math.sqrt(max(0.0, 1 - (2 * t - 1) ** 2)) ** 0.7
    return math.sin(math.pi * t) ** 0.7


def leaf(c, base, angle, length, width, color, shape="elliptic", bend=0.0,
         teeth=0, tooth_depth=0.12, lobes=0, lobe_depth=0.0, lobe_sharp=0.6,
         bristle=0.0, veins=6, vein_angle=48, vein_color=None, midrib=None,
         petiole=0.0, petiole_color=None, under=None, light=0.18, dark=0.22,
         ink=True, sheen=0.0, wavy=0.0, seed=1, vein_alpha=0.9, tip_drop=0.0,
         flip=False, base_lobes=0.0):
    """A simple leaf from base (where the blade starts), pointing angle.

    teeth: number of teeth per side; lobes: number of lobes per side.
    under: if set, the right half shows the paler underside (a leaf half
    turned over, as pressed leaves often are).
    Returns the tip point and the lobe tips.
    """
    r = rng(seed)
    if petiole > 0:
        pc = petiole_color if petiole_color is not None else shade(color, -0.25)
        pp = arc(base, angle + 180, petiole, 0)
        c.stroke(pp[::-1], max(0.9, width * 0.08), max(0.7, width * 0.06), pc)
    mid = arc(base, angle, length, bend, n=48)
    n = len(mid)
    left, right, tips_l, tips_r = [], [], [], []
    phase_l, phase_r = r.uniform(0, 0.15), r.uniform(0, 0.15)
    for i, p in enumerate(mid):
        t = i / (n - 1)
        hw = width / 2 * profile(shape, t)
        if base_lobes and t < 0.3:
            hw += width * base_lobes * math.sin(math.pi * (0.3 - t) / 0.3) * (1 - t)
        d = mid[min(i + 1, n - 1)] - mid[max(i - 1, 0)]
        ln = np.linalg.norm(d) or 1.0
        nr = v(-d[1] / ln, d[0] / ln)  # right normal (screen)
        wl, wr = hw, hw
        if lobes:
            for side, ph in ((0, phase_l), (1, phase_r)):
                s = abs(math.sin(math.pi * (lobes * (t - 0.08 - ph) / 0.9)))
                f = 1 - lobe_depth * (s ** lobe_sharp) if 0.06 < t < 0.97 else 1.0
                if side == 0:
                    wl *= f
                else:
                    wr *= f
        if teeth and 0.06 < t < 0.97:
            for side in (0, 1):
                fr = (t * teeth + (0.5 if side else 0.0)) % 1.0
                f = 1 - max(tooth_depth, min(0.5, 1.4 / max(hw, 0.1))) * fr
                if side == 0:
                    wl *= f
                else:
                    wr *= f
        if wavy:
            wl *= 1 + wavy * math.sin(t * 31 + seed)
            wr *= 1 + wavy * math.sin(t * 29 + seed * 2)
        if flip:
            wl, wr = wr, wl
        left.append(p - nr * wl)
        right.append(p + nr * wr)
    # lobe tips (local maxima of width on each side)
    if lobes and bristle:
        for pts, sgn in ((left, -1), (right, 1)):
            ws = [np.linalg.norm(pts[i] - mid[i]) for i in range(n)]
            for i in range(2, n - 2):
                if ws[i] >= ws[i - 1] and ws[i] > ws[i + 1] and ws[i] > width * 0.12:
                    (tips_l if sgn < 0 else tips_r).append((pts[i], i))
    if tip_drop:
        pass
    col = rgb(color)
    lit0, lit1 = shade(col, -0.06), shade(col, light)
    drk0, drk1 = shade(col, -dark - 0.08), shade(col, -dark * 0.5)
    upoly = mid + left[::-1]
    rpoly = mid + right[::-1]
    c.poly(upoly, axis_fill(base, angle, length, lit0, lit1))
    if under is not None:
        uc = rgb(under)
        c.poly(rpoly, axis_fill(base, angle, length, shade(uc, -0.12), shade(uc, 0.05)))
    else:
        c.poly(rpoly, axis_fill(base, angle, length, drk0, drk1))
    if sheen:
        # a glossy streak on the lit half
        hl = [mid[i] * 0.55 + left[i] * 0.45 for i in range(int(n * 0.15), int(n * 0.8))]
        c.stroke(hl, width * 0.08, width * 0.02, shade(col, 0.55), alpha=sheen)
    # veins
    vc = vein_color if vein_color is not None else shade(col, -0.32)
    if veins and width >= 5:
        for k in range(veins):
            t = 0.1 + 0.8 * (k + 0.6) / (veins + 0.2)
            i = int(t * (n - 1))
            p = mid[i]
            heading = angle + bend * t
            for side, edge in ((-1, left), (1, right)):
                j = min(n - 1, int(i + (n - 1) * 0.09))
                target = edge[j]
                end = p + (target - p) * 0.86
                ctrl = p + (end - p) * 0.4 + polar((0, 0), heading, 1.0) * 0.6
                c.line(bezier(p, ctrl, end, n=8), 0.45, vc, alpha=vein_alpha * (0.85 if side < 0 else 1.0))
    mc = midrib if midrib is not None else shade(col, 0.32)
    c.stroke(mid[:int(n * 0.94)], max(0.5, width * 0.07), 0.3, mc)
    if ink:
        c.outline(left + right[::-1], ink_of(col), 0.55)
    if bristle:
        for p, i in tips_l + tips_r:
            out = p - mid[i]
            out = out / (np.linalg.norm(out) or 1)
            fwd = polar((0, 0), angle + bend * i / n, 1.0)
            d = out * 0.6 + fwd * 0.4
            c.line([p, p + d * bristle], 0.4, shade(col, -0.5))
    return mid[-1], [p for p, _ in tips_l + tips_r]


def palm_leaf(c, at, angle, radius, color, lobes=5, spread=150, depth=0.45,
              sharp=1.0, teeth=0, tooth_depth=0.06, cordate=0.0, petiole=0.0,
              veins=True, vein_color=None, light=0.18, dark=0.2, seed=1,
              squash=1.0, under=None, peltate=False, round_lobes=False):
    """A leaf whose veins spread from one point (maple, grape, thimbleberry,
    ginger, violet-like hearts). Drawn as a polar outline round 'at', the
    petiole's top. spread: degrees between the outermost lobe tips."""
    r = rng(seed)
    if petiole > 0:
        pp = arc(at, angle + 180, petiole, r.uniform(-8, 8))
        c.stroke(pp[::-1], max(1.0, radius * 0.07), max(0.8, radius * 0.05), shade(color, -0.2))
    tips = [angle - spread / 2 + spread * k / max(1, lobes - 1) for k in range(lobes)] if lobes > 1 else [angle]
    pts, rads = [], []
    N = 180
    for i in range(N):
        th = angle - 180 + 360 * i / N  # all round
        rel = ((th - angle + 180) % 360) - 180
        # distance to nearest lobe tip (degrees)
        dmin = min(abs(((th - tp + 180) % 360) - 180) for tp in tips)
        gap = spread / max(1, lobes - 1) if lobes > 1 else 180
        x = min(1.0, dmin / (gap / 2))
        if round_lobes:
            rr = 1 - depth * (x ** 2.2)
        else:
            rr = 1 - depth * (x ** sharp)
        # fall off toward the base
        back = abs(rel)
        edge = spread / 2 + gap * 0.35
        if back > edge:
            fall = min(1.0, (back - edge) / max(1.0, 180 - edge))
            rr *= (1 - fall) ** 0.6 * (1 - cordate) + (1 - fall * 0.85) * cordate
            if cordate and back > 165:
                rr *= max(0.0, (180 - back) / 15) * 0.9 + 0.1
        if teeth:
            rr *= 1 - tooth_depth * ((i * teeth / N) % 1.0)
        rr *= 1 + r.uniform(-0.015, 0.015)
        rad = radius * rr
        p = polar(at, th, rad)
        p = v(at[0] + (p[0] - at[0]), at[1] + (p[1] - at[1]) * squash)
        pts.append(p)
        rads.append(rad)
    col = rgb(color)
    c.poly(pts, radial_fill(at, radius, shade(col, -0.12), shade(col, light)))
    # the shaded half: right of the main vein
    half = [at] + [pts[i] for i in range(N) if 0 <= ((angle - 180 + 360 * i / N - angle + 360) % 360) <= 180]
    if under is not None:
        c.poly([at] + [pts[i] for i in range(N // 2, N)], radial_fill(at, radius, shade(under, -0.1), shade(under, 0.08)))
    else:
        c.poly([at] + [pts[i] for i in range(N // 2, N)] + [pts[0]], fill=shade(col, -dark), alpha=0.45)
    if veins:
        vc = vein_color if vein_color is not None else shade(col, 0.3)
        for tp in tips:
            end = polar(at, tp, radius * (1 - 0.1))
            end = v(at[0] + (end[0] - at[0]), at[1] + (end[1] - at[1]) * squash)
            c.stroke([at, end], max(0.5, radius * 0.06), 0.3, vc)
            # side veins off each main vein
            for k in range(1, 4):
                p = at + (end - at) * (k / 4.2)
                for s in (-1, 1):
                    q = polar(p, tp + s * 50, radius * 0.22 * (1.1 - k / 4))
                    q = v(p[0] + (q[0] - p[0]), p[1] + (q[1] - p[1]) * squash)
                    c.line([p, q], 0.3, shade(col, -0.3), alpha=0.6)
    c.outline(pts, ink_of(col), 0.55)
    return pts


# ---------------------------------------------------------------- compound leaves

def pinnate(c, base, angle, length, pairs, leaflet_len, leaflet_w, color,
            terminal=True, shape="elliptic", rachis=None, spread=62, bend=0.0,
            shrink=0.35, teeth=0, tooth_depth=0.12, veins=3, seed=1, alternate=0.0,
            petiole=0.0, under=None, leaflet_bend=0.0, start=0.12):
    """A pinnately compound leaf: leaflets in pairs along a rachis."""
    rc = rachis if rachis is not None else shade(color, -0.2)
    if petiole:
        base2 = polar(base, angle, petiole)
        c.stroke([base, base2], max(0.8, leaflet_w * 0.12), None, rc)
        base = base2
    axis = arc(base, angle, length, bend, n=32)
    c.stroke(axis, max(0.8, leaflet_w * 0.12), 0.5, rc)
    for k in range(pairs):
        t = start + (1 - start - 0.08) * k / max(1, pairs - (0 if terminal else 1))
        f = 1 - shrink * t
        for s in (-1, 1):
            tt = min(0.98, t + (alternate * 0.5 / pairs if s > 0 else 0))
            p, hd = along(axis, tt)
            leaf(c, p, hd + s * spread, leaflet_len * f, leaflet_w * f, color, shape=shape,
                 bend=s * leaflet_bend, teeth=teeth, tooth_depth=tooth_depth, veins=veins,
                 seed=seed + k * 2 + (s > 0), under=under if s > 0 else None)
    if terminal:
        p, hd = along(axis, 0.99)
        leaf(c, p, hd, leaflet_len * (1 - shrink * 0.9) * 1.1, leaflet_w * (1 - shrink * 0.9), color,
             shape=shape, teeth=teeth, tooth_depth=tooth_depth, veins=veins, seed=seed + 99)
    return axis


def palmate(c, at, angle, n, leaflet_len, leaflet_w, color, spread=300, petiole=0.0,
            shape="lanceolate", teeth=0, veins=0, seed=1, under=None, fold=0.0, vary=0.12,
            midrib=None):
    """A palmately compound leaf: leaflets from one point, like a hand."""
    if petiole:
        top = polar(at, angle, petiole)
        c.stroke(arc(at, angle, petiole, 6), max(0.9, leaflet_w * 0.16), max(0.7, leaflet_w * 0.12), shade(color, -0.18))
        at = top
    r = rng(seed)
    for k in range(n):
        a = angle - spread / 2 + spread * (k + 0.5) / n if spread < 360 else angle + 360 * k / n
        l = leaflet_len * (1 - vary * abs(k - (n - 1) / 2) / max(1, n / 2)) * r.uniform(0.94, 1.04)
        leaf(c, at, a, l, leaflet_w, color, shape=shape, teeth=teeth, veins=veins, seed=seed + k,
             under=under if k % 2 else None, midrib=midrib, bend=r.uniform(-8, 8))
    c.dot(at, max(0.8, leaflet_w * 0.18), shade(color, -0.25))


# ---------------------------------------------------------------- stems, twigs, roots

def stem(c, pts, w0, w1, color, ink=True, bark=None, nodes=None, hairs=0.0, seed=1):
    """A stem or twig along pts. bark: draw lengthwise streaks; nodes: list of
    t positions for little rings (leaf scars, joints)."""
    col = rgb(color)
    c.stroke(pts, w0, w1, col, ink=ink_of(col) if ink and w0 >= 1.6 else None, ink_w=0.5)
    if w0 >= 2.0:
        # lit edge
        lit = [v(*p) + v(-0.25 * w0, 0) for p in pts]
        c.stroke(lit, w0 * 0.28, w1 * 0.2, shade(col, 0.28), alpha=0.8)
    if bark is not None:
        r = rng(seed)
        for _ in range(int(length_of(pts) / 5)):
            t = r.uniform(0.02, 0.95)
            p, hd = along(pts, t)
            w = w0 + (w1 - w0) * t
            off = r.uniform(-0.3, 0.3) * w
            q = polar(p, hd + 90, off)
            c.line([q, polar(q, hd, r.uniform(2, 5))], 0.35, bark, alpha=0.8)
    if nodes:
        for t in nodes:
            p, hd = along(pts, t)
            w = w0 + (w1 - w0) * t
            a, b = polar(p, hd + 90, w * 0.6), polar(p, hd - 90, w * 0.6)
            c.line([a, b], 0.45, shade(col, -0.4))
    if hairs:
        r = rng(seed + 7)
        for _ in range(int(length_of(pts) * hairs)):
            t = r.uniform(0, 1)
            p, hd = along(pts, t)
            w = w0 + (w1 - w0) * t
            s = r.choice([-1, 1])
            q = polar(p, hd + 90 * s, w * 0.5)
            c.line([q, polar(q, hd + 60 * s, 1.4)], 0.25, shade(col, 0.4), alpha=0.7)


def roots(c, at, spread=14, depth=14, color="#a3876a", n=7, seed=1, fine=True):
    """Fibrous roots fanning down from at, as on a pressed herb."""
    r = rng(seed)
    for k in range(n):
        a = 180 + r.uniform(-spread, spread) * 2.2
        pts = arc(at, a, depth * r.uniform(0.6, 1.1), r.uniform(-40, 40), n=16)
        c.stroke(pts, 0.9, 0.3, color)
        if fine:
            for j in range(3):
                p, hd = along(pts, r.uniform(0.3, 0.9))
                c.line(arc(p, hd + r.choice([-50, 50]), r.uniform(2, 4), r.uniform(-30, 30), n=6), 0.3, shade(color, -0.1), alpha=0.8)


def bulb(c, at, w, h, color="#d8c9a8", tunic=None, roots_color="#b49a78", seed=1):
    """A bulb or corm at the base of the stem, with its roots."""
    roots(c, (at[0], at[1] + h * 0.45), spread=10, depth=8, color=roots_color, n=8, seed=seed)
    pts = []
    for i in range(40):
        t = 2 * math.pi * i / 40
        x = math.sin(t) * w / 2
        y = -math.cos(t) * h / 2
        if y < 0:
            x *= (1 + y / (h / 2)) ** 0.7 if t < 2 * math.pi else 1
        pts.append((at[0] + x, at[1] + y))
    c.poly(pts, radial_fill((at[0] - w * 0.2, at[1]), w, shade(color, 0.2), shade(color, -0.2)), ink=ink_of(color))
    if tunic:
        for k in range(4):
            x = at[0] - w * 0.3 + k * w * 0.2
            c.line(bezier((x, at[1] + h * 0.4), (x - 1, at[1]), (at[0], at[1] - h * 0.55)), 0.35, tunic, alpha=0.8)


# ---------------------------------------------------------------- conifers

def needle_tuft(c, at, angle, n, length, color, spread=40, droop=0.0, sheath="#6b4a30",
                w=0.42, seed=1, curve=0.0):
    """A pine fascicle: n needles from one papery sheath."""
    r = rng(seed)
    cols = [shade(color, 0.1), rgb(color), shade(color, -0.2)]
    for k in range(n):
        a = angle - spread / 2 + spread * (k + 0.5) / n + r.uniform(-4, 4)
        L = length * r.uniform(0.9, 1.05)
        bend = droop * (1 if a > angle else -1) + curve
        c.line(arc(at, a, L, bend, n=14), w * 2, cols[k % 3])
    c.stroke([at, polar(at, angle, max(1.2, length * 0.06))], 1.1, 0.8, sheath)


def pine_branch(c, pts, n_bundles, needles, length, color, spread=46, droop=24,
                twig="#7a5638", w0=2.6, w1=1.2, seed=1, bare=0.25, side=140, needle_w=0.42):
    stem(c, pts, w0, w1, twig, bark=shade(twig, -0.3), seed=seed)
    r = rng(seed)
    for k in range(n_bundles):
        t = bare + (1 - bare) * (k / max(1, n_bundles - 1)) ** 0.9
        p, hd = along(pts, min(0.99, t))
        a = hd + r.uniform(-side / 2, side / 2)
        needle_tuft(c, p, a, needles, length * r.uniform(0.85, 1.05), color, spread=spread,
                    droop=droop, seed=seed + k, w=needle_w)


def flat_needles(c, pts, length, color, every=1.3, angle=70, upturn=0.0, w=0.55,
                 twig="#8a6a44", w0=1.8, w1=0.9, seed=1, tip=0.97, stomata=None, start=0.05):
    """Needles in two flat ranks along a twig (firs, hemlock, Douglas-fir)."""
    stem(c, pts, w0, w1, twig, seed=seed)
    L = length_of(pts)
    n = int(L / every)
    r = rng(seed)
    for k in range(n):
        t = start + (tip - start) * k / max(1, n - 1)
        p, hd = along(pts, t)
        for s in (-1, 1):
            a = hd + s * (angle + r.uniform(-8, 8))
            ln = length * r.uniform(0.85, 1.05) * (0.6 + 0.4 * min(1, t * 4)) * (1 - 0.35 * max(0, t - 0.85) / 0.15)
            col = shade(color, 0.12) if s < 0 else rgb(color)
            c.stroke(arc(p, a, ln, upturn * (-s), n=8), w * 2, w * 1.3, col)
            if stomata is not None and ln > 4:
                c.line(arc(p, a, ln * 0.85, upturn * (-s), n=8), 0.25, stomata, alpha=0.5)


def scale_spray(c, at, angle, length, color, depth=3, branch=0.36, width=2.2, seed=1, joints=True,
                fork=38):
    """Flat sprays of scale leaves, forking like a fern (incense-cedar)."""
    r = rng(seed)

    def grow(p, a, L, w, d):
        pts = arc(p, a, L, r.uniform(-10, 10), n=12)
        c.stroke(pts, w, w * 0.7, color)
        c.stroke([q + v(-w * 0.18, 0) for q in pts], w * 0.35, w * 0.2, shade(color, 0.25), alpha=0.8)
        if joints:
            seg = max(2.2, w * 1.6)
            for k in range(1, int(L / seg)):
                q, hd = along(pts, k * seg / L)
                c.line([polar(q, hd + 90, w * 0.5), polar(q, hd - 90, w * 0.5)], 0.3, shade(color, -0.35), alpha=0.7)
        if d <= 0:
            return
        for k in range(2, 6):
            t = k / 6.0
            q, hd = along(pts, t)
            s = 1 if k % 2 else -1
            grow(q, hd + s * fork, L * branch * (1.2 - t * 0.6), w * 0.78, d - 1)
    grow(at, angle, length, width, depth)


def cord_twig(c, pts, w, color, scale=1.6, seed=1):
    """Rope-like twigs covered with overlapping awl scales (sequoia, juniper)."""
    c.stroke(pts, w, w * 0.8, color, ink=ink_of(color), ink_w=0.4)
    L = length_of(pts)
    for k in range(int(L / scale)):
        p, hd = along(pts, k * scale / L)
        s = 1 if k % 2 else -1
        a = polar(p, hd + 90 * s, w * 0.45)
        c.line([a, polar(a, hd + 30 * s, scale * 0.9)], 0.4, shade(color, -0.3), alpha=0.85)
        c.line([polar(p, hd + 90 * s, w * 0.15), polar(polar(p, hd + 90 * s, w * 0.15), hd, scale * 0.6)], 0.3, shade(color, 0.3), alpha=0.7)


def cone(c, center, angle, length, width, color, rows=7, kind="pine", bracts=None,
         seed=1, prickle=False, open_=0.4, stalk=0.0, stalk_color="#6e5038"):
    """A seed cone: scales in spiral rows. kind 'pine' (woody, umbo on each
    scale), 'fir' (smooth, tight), 'sequoia' (shields), 'alder' (tiny)."""
    col = rgb(color)
    d = polar((0, 0), angle, 1.0)
    nrm = v(-d[1], d[0])
    if stalk:
        base = center - d * length / 2
        c.stroke([base, base - d * stalk], 1.4, 1.1, stalk_color)
    # body outline
    pts = []
    for i in range(48):
        t = 2 * math.pi * i / 48
        y = -math.cos(t)
        x = math.sin(t)
        # egg: wider toward the base for pines, cylinder for firs
        if kind == "fir":
            prof = (abs(x) ** 0.6) * np.sign(x)
            wx = width / 2 * prof
        else:
            wx = width / 2 * x * (1 - 0.25 * y)
        p = center + d * (y * length / 2) + nrm * wx
        pts.append(p)
    c.poly(pts, axis_fill(center - d * length / 2, angle, length, shade(col, -0.2), shade(col, 0.1)), ink=ink_of(col), ink_w=0.6)
    r = rng(seed)
    # scales from base to tip in rows; each row offset by half
    n_rows = rows
    for i in range(n_rows):
        ty = -0.92 + 1.84 * (i + 0.5) / n_rows  # base .. tip along axis
        wrow = math.sqrt(max(0.05, 1 - ty * ty)) * (1 - 0.25 * ty) if kind != "fir" else 0.95
        per = 3 if width < 10 else 4
        for j in range(per):
            off = (j + 0.5 * (i % 2)) / per * 2 - 1 + 1 / per
            if abs(off) > 0.95:
                continue
            sx = off * width / 2 * wrow
            p = center + d * (ty * length / 2) + nrm * sx
            sw = width / per * 0.9 * wrow
            sh = length / n_rows * 1.15
            shp = []
            for k in range(12):
                tt = 2 * math.pi * k / 12
                shp.append(p + d * (-math.cos(tt) * sh * 0.55) + nrm * (math.sin(tt) * sw * 0.55))
            lightness = 0.12 - 0.3 * abs(off) + (0.08 if off < 0 else -0.05)
            if kind == "pine":
                c.poly(shp, shade(col, lightness), ink=ink_of(col), ink_w=0.4)
                c.dot(p + d * (-sh * 0.25), max(0.45, sw * 0.13), shade(col, -0.45))
                if prickle:
                    q = p + d * (-sh * 0.25)
                    c.line([q, q - d * 1.2], 0.35, shade(col, -0.5))
            elif kind == "sequoia":
                c.poly(shp, shade(col, lightness), ink=ink_of(col), ink_w=0.4)
                c.line([p + nrm * (-sw * 0.3), p + nrm * (sw * 0.3)], 0.35, shade(col, -0.45))
            else:
                c.poly(shp, shade(col, lightness * 0.7), alpha=0.9)
                c.outline(shp[6:] + shp[:1], shade(col, -0.3), 0.35, closed=False)
            if bracts and kind != "pine":
                # three-pointed bract poking out from under the scale
                q = p - d * (sh * 0.45)
                for a2 in (-22, 0, 22):
                    c.line([q, polar(q, angle + 180 + a2, 2.1 if a2 == 0 else 1.5)], 0.42, bracts)
            elif bracts:
                q = p - d * (sh * 0.5)
                for a2 in (-25, 0, 25):
                    c.line([q, polar(q, angle + 180 + a2, 2.4 if a2 == 0 else 1.6)], 0.45, bracts)


# ---------------------------------------------------------------- flowers

def petal(c, base, angle, length, width, color, tip_color=None, base_color=None,
          shape="obovate", notch=0.0, veins=0, vein_color=None, ink=True, bend=0.0,
          teeth=0, seed=1, alpha=1.0, point=False):
    """One petal from base pointing angle."""
    col = rgb(color)
    mid = arc(base, angle, length, bend, n=24)
    n = len(mid)
    left, right = [], []
    for i, p in enumerate(mid):
        t = i / (n - 1)
        hw = width / 2 * profile(shape, t)
        if notch and t > 0.8:
            hw *= 1.0
        d = mid[min(i + 1, n - 1)] - mid[max(i - 1, 0)]
        ln = np.linalg.norm(d) or 1.0
        nr = v(-d[1] / ln, d[0] / ln)
        left.append(p - nr * hw)
        right.append(p + nr * hw)
    outline = left + right[::-1]
    if notch:
        tip = mid[-1]
        outline = left + [mid[-1] - (mid[-1] - mid[-4]) * notch * 3] + right[::-1]
    if point:
        outline = left[:-1] + [polar(mid[-1], angle + bend, length * 0.1)] + right[::-1][1:]
    c0 = rgb(base_color) if base_color is not None else shade(col, -0.18)
    c1 = rgb(tip_color) if tip_color is not None else shade(col, 0.15)
    c.poly(outline, axis_fill(base, angle, length, c0, c1), alpha=alpha)
    # shaded half
    c.poly(mid + right[::-1], fill=shade(col, -0.25), alpha=0.28 * alpha)
    if veins:
        vc = vein_color if vein_color is not None else shade(col, -0.3)
        for k in range(veins):
            f = (k + 0.5) / veins * 2 - 1
            pts = [mid[i] + (right[i] - mid[i]) * f * 0.7 if f > 0 else mid[i] + (left[i] - mid[i]) * (-f) * 0.7
                   for i in range(0, int(n * 0.75))]
            c.line(pts, 0.3, vc, alpha=0.7)
    if ink:
        c.outline(outline, ink_of(col), 0.5, alpha=alpha)
    return mid[-1]


def flower_face(c, center, r, n, color, eye=None, center_color="#e8c040", petal_shape="obovate",
                petal_w=None, angle=0.0, veins=0, vein_color=None, stamens=0, stamen_color="#f0d060",
                tilt=1.0, notch=0.0, tip_color=None, center_r=None, seed=1, base_color=None,
                gap=0.0, point=False):
    """An open flower seen from the front: n petals round a centre.
    tilt < 1 squashes it into a three-quarter view."""
    pw = petal_w if petal_w is not None else 2 * math.pi * r / n * 0.62
    order = sorted(range(n), key=lambda k: -math.cos(math.radians(angle + 360 * k / n)))
    for k in order:
        a = angle + 360 * k / n
        base = polar(center, a, gap)
        L = r - gap
        if tilt != 1.0:
            # squash vertically
            end = polar(center, a, r)
            end = v(end[0], center[1] + (end[1] - center[1]) * tilt)
            dx, dy = end - base
            a2 = math.degrees(math.atan2(dx, -dy))
            L = math.hypot(dx, dy)
            petal(c, base, a2, L, pw * (0.75 + 0.25 * tilt), color, tip_color=tip_color, base_color=eye or base_color,
                  shape=petal_shape, veins=veins, vein_color=vein_color, notch=notch, seed=seed + k, point=point)
        else:
            petal(c, base, a, L, pw, color, tip_color=tip_color, base_color=eye or base_color, shape=petal_shape,
                  veins=veins, vein_color=vein_color, notch=notch, seed=seed + k, point=point)
    cr = center_r if center_r is not None else r * 0.24
    if center_color:
        c.ellipse(center, cr, cr * tilt, radial_fill(center, cr, shade(center_color, 0.2), shade(center_color, -0.25)),
                  ink=ink_of(center_color), ink_w=0.4)
    if stamens:
        rr = rng(seed)
        for k in range(stamens):
            a = 360 * k / stamens + rr.uniform(-8, 8)
            e = polar(center, a, cr * 1.6)
            e = v(e[0], center[1] + (e[1] - center[1]) * tilt)
            c.line([center, e], 0.3, shade(stamen_color, -0.2))
            c.dot(e, 0.55, stamen_color)


def tube(c, base, angle, length, width, color, flare=1.6, lobes=5, lip=0.3, bend=0.0,
         throat=None, mouth=True, seed=1, shape="trumpet", tip_color=None, spots=None):
    """A tubular or bell flower seen from the side, mouth at the far end.
    shape: 'trumpet' (narrow then flaring), 'bell' (wide, open), 'urn'
    (swollen, narrow mouth), 'funnel'."""
    col = rgb(color)
    mid = arc(base, angle, length, bend, n=30)
    n = len(mid)
    left, right = [], []
    for i, p in enumerate(mid):
        t = i / (n - 1)
        if shape == "trumpet":
            hw = width / 2 * (0.45 + 0.55 * t ** 3 * flare)
        elif shape == "bell":
            hw = width / 2 * (0.55 + 0.45 * math.sin(math.pi * t * 0.5) + 0.25 * max(0, t - 0.8) / 0.2 * flare)
        elif shape == "urn":
            hw = width / 2 * (0.7 + 0.3 * math.sin(math.pi * t) - 0.35 * max(0, t - 0.75) / 0.25)
        elif shape == "funnel":
            hw = width / 2 * (0.3 + 0.7 * t ** 1.2 * flare)
        else:
            hw = width / 2
        d = mid[min(i + 1, n - 1)] - mid[max(i - 1, 0)]
        ln = np.linalg.norm(d) or 1.0
        nr = v(-d[1] / ln, d[0] / ln)
        left.append(p - nr * hw)
        right.append(p + nr * hw)
    # lobed mouth: points
    tipc = tip_color if tip_color is not None else shade(col, 0.15)
    out = left + right[::-1]
    c.poly(out, axis_fill(base, angle, length, shade(col, -0.2), tipc))
    c.poly(mid + right[::-1], fill=shade(col, -0.3), alpha=0.3)
    if lobes and mouth:
        L = left[-1]
        R = right[-1]
        mouthw = np.linalg.norm(R - L)
        hd = along(mid, 1.0)[1]
        for k in range(lobes):
            f = (k + 0.5) / lobes
            p = L + (R - L) * f
            petal(c, p, hd + (f - 0.5) * 70, mouthw * lip, mouthw / lobes * 1.3, tipc, shape="round",
                  base_color=col, seed=seed + k)
        if throat is not None:
            c.ellipse(L * 0.5 + R * 0.5, mouthw * 0.22, mouthw * 0.35, throat, angle=hd)
    if spots is not None:
        rr = rng(seed)
        for _ in range(int(length / 2)):
            t = rr.uniform(0.4, 0.95)
            i = int(t * (n - 1))
            p = left[i] + (right[i] - left[i]) * rr.uniform(0.2, 0.8)
            c.dot(p, 0.45, spots)
    c.outline(out, ink_of(col), 0.5)
    return mid[-1]


def pea(c, at, angle, size, color, banner=None, keel=None, spot=None, seed=1):
    """A pea flower in side view, pointing angle (the way the keel points):
    the round banner standing up behind (with its pale spot), a wing in
    front, and the boat-shaped keel curving up to a point."""
    col = rgb(color)
    bc = rgb(banner) if banner is not None else shade(col, 0.12)
    kc = rgb(keel) if keel is not None else shade(col, -0.15)
    up = angle - 80
    # calyx
    c.ellipse(polar(at, angle + 180, size * 0.02), size * 0.15, size * 0.2, shade("#6a8a46", -0.1), ink="#2a3a1a", ink_w=0.4, angle=angle)
    # banner (standard): upright behind, its sides bent back
    bt = polar(polar(at, up, size * 0.42), angle, size * 0.06)
    c.ellipse(bt, size * 0.3, size * 0.4, radial_fill(polar(bt, up + 180, size * 0.25), size * 0.8, shade(bc, 0.2), shade(bc, -0.18)),
              ink=ink_of(bc), ink_w=0.5, angle=up + 12)
    c.ellipse(polar(bt, angle, size * 0.14), size * 0.1, size * 0.32, shade(bc, -0.3), alpha=0.55, angle=up + 12)
    if spot is not None:
        c.ellipse(polar(bt, up + 180, size * 0.06), size * 0.1, size * 0.16, spot, angle=up + 12)
    # keel tip curving up out of the wings
    kt0 = polar(at, angle, size * 0.62)
    kp = bezier(kt0, polar(kt0, angle, size * 0.22), polar(kt0, angle - 60, size * 0.3), n=10)
    c.stroke(kp, size * 0.18, size * 0.03, kc, ink=ink_of(kc), ink_w=0.4)
    # wings: a rounded pillow over the keel
    wc = polar(polar(at, angle, size * 0.4), angle + 90, size * 0.04)
    c.ellipse(wc, size * 0.4, size * 0.24, axis_fill(at, angle - 90, size * 0.5, shade(col, 0.22), shade(col, -0.15)),
              ink=ink_of(col), ink_w=0.5, angle=angle - 90)
    c.line(arc(polar(wc, angle + 180, size * 0.25), angle - 6, size * 0.45, 8, n=8), 0.35, shade(col, -0.35), alpha=0.7)


def composite(c, center, r, n_rays, ray_color, disk_color, disk_r=None, reflex=0.0, tilt=1.0,
              ray_w=None, ray_tip=None, notch=0.0, angle=0.0, seed=1, disk_dome=0.0, rays_len=None,
              disk_dots="#000000"):
    """A daisy-type head: a ring of ray flowers round a disk of tiny florets.
    reflex: rays swept down (0..1), tilt: squash for a side-ish view."""
    dr = disk_r if disk_r is not None else r * 0.38
    rl = rays_len if rays_len is not None else r - dr * 0.6
    rw = ray_w if ray_w is not None else max(1.2, 2 * math.pi * dr / n_rays * 1.05)
    rr = rng(seed)
    order = sorted(range(n_rays), key=lambda k: -math.cos(math.radians(angle + 360 * k / n_rays)))
    for k in order:
        a = angle + 360 * k / n_rays + rr.uniform(-4, 4)
        base = polar(center, a, dr * 0.75)
        base = v(base[0], center[1] + (base[1] - center[1]) * tilt)
        end = polar(center, a, dr * 0.75 + rl)
        end = v(end[0], center[1] + (end[1] - center[1]) * tilt + reflex * rl * 0.9)
        dx, dy = end - base
        a2 = math.degrees(math.atan2(dx, -dy))
        petal(c, base, a2, math.hypot(dx, dy), rw, ray_color, tip_color=ray_tip, shape="oblong", notch=notch,
              veins=2 if rw > 2.5 else 0, seed=seed + k)
    if disk_dome:
        c.ellipse(v(center[0], center[1] - dr * disk_dome * 0.4), dr, dr * (tilt * 0.5 + disk_dome * 0.6),
                  radial_fill(v(center[0] - dr * 0.3, center[1] - dr * 0.5), dr * 1.4, shade(disk_color, 0.25), shade(disk_color, -0.3)),
                  ink=ink_of(disk_color), ink_w=0.45)
    else:
        c.ellipse(center, dr, dr * tilt, radial_fill(v(center[0] - dr * 0.3, center[1] - dr * 0.3), dr * 1.4,
                                                    shade(disk_color, 0.25), shade(disk_color, -0.3)), ink=ink_of(disk_color), ink_w=0.45)
    # florets: a spiral of dots (the parastichies a naturalist counts)
    if dr >= 2.2:
        golden = math.pi * (3 - math.sqrt(5))
        nflo = int(dr * dr * 1.1)
        for i in range(nflo):
            rad = dr * 0.85 * math.sqrt((i + 0.5) / nflo)
            th = i * golden
            p = v(center[0] + math.cos(th) * rad, center[1] + math.sin(th) * rad * tilt - disk_dome * dr * 0.4 * (1 - rad / dr))
            c.dot(p, 0.32, shade(disk_color, -0.4 if i % 2 else 0.35), alpha=0.85)


def umbel(c, top, n, radius, flower_fn, angle=0.0, depth=0.5, stalk_color="#6f8a4a", dome=0.4, seed=1,
          rays_w=0.35):
    """Flower stalks from one point (onion, milkweed, yarrow-like corymbs):
    flower_fn(canvas, point, heading, index) draws each flower."""
    r = rng(seed)
    pts = []
    for k in range(n):
        a = angle - 70 + 140 * r.uniform(0, 1)
        rad = radius * math.sqrt(r.uniform(0.15, 1.0))
        end = polar(top, a, rad)
        end = v(end[0], top[1] - abs(end[1] - top[1]) * 0 - radius * dome * math.cos(math.radians(a - angle)) * 0.9 - rad * 0.1)
        pts.append((end, a))
    pts.sort(key=lambda e: e[0][1])
    for end, a in pts:
        c.line(bezier(top, polar(top, angle, radius * 0.3), end, n=10), rays_w * 2, stalk_color)
    for i, (end, a) in enumerate(pts):
        flower_fn(c, end, a, i)
    return [e for e, _ in pts]


def berry(c, at, r, color, bloom=None, calyx=None, shine=True):
    col = rgb(color)
    c.ellipse(at, r, r, radial_fill(v(at[0] - r * 0.35, at[1] - r * 0.35), r * 1.6, shade(col, 0.25), shade(col, -0.35)),
              ink=ink_of(col), ink_w=0.4)
    if bloom is not None:
        c.ellipse(at, r * 0.9, r * 0.9, bloom, alpha=0.35)
    if shine and r >= 1.2:
        c.dot(v(at[0] - r * 0.35, at[1] - r * 0.35), max(0.4, r * 0.22), shade(col, 0.7))
    if calyx is not None:
        for k in range(5):
            c.line([at + v(0, -r * 0.1), polar(at + v(0, -r * 0.9), 72 * k, r * 0.35)], 0.3, calyx)


def spike(c, pts, n, fn, start=0.0, end=1.0, sides=True, seed=1):
    """Flowers set along a stem from start to end (racemes, spikes):
    fn(canvas, point, heading, side, t) draws each one."""
    order = list(range(n))
    for k in order:
        t = start + (end - start) * k / max(1, n - 1)
        p, hd = along(pts, t)
        s = (1 if k % 2 else -1) if sides else 0
        fn(c, p, hd, s, t)


def catkin(c, at, angle, length, width, color, seed=1, droop=30, scale=None):
    pts = arc(at, angle, length, droop, n=16)
    col = rgb(color)
    c.stroke(pts, width * 0.7, width, col, ink=ink_of(col), ink_w=0.4)
    L = length_of(pts)
    for k in range(int(L / 1.4)):
        p, hd = along(pts, k * 1.4 / L)
        s = 1 if k % 2 else -1
        c.dot(polar(p, hd + 90 * s, width * 0.22), width * 0.28, shade(col, 0.2 if s < 0 else -0.2))


# ---------------------------------------------------------------- shaped leaves (union outlines)

def _blade(base, angle, length, width, shape="lanceolate", bend=0.0, n=24):
    mid = arc(base, angle, length, bend, n=n)
    left, right = [], []
    for i, p in enumerate(mid):
        t = i / (len(mid) - 1)
        hw = width / 2 * profile(shape, t)
        d = mid[min(i + 1, len(mid) - 1)] - mid[max(i - 1, 0)]
        ln = np.linalg.norm(d) or 1.0
        nr = v(-d[1] / ln, d[0] / ln)
        left.append(p - nr * hw)
        right.append(p + nr * hw)
    return mid, left + right[::-1]


def _right_side(mid, big=400):
    """A polygon covering everything to the right of the polyline mid."""
    a, b = mid[0], mid[-1]
    d = b - a
    ln = np.linalg.norm(d) or 1.0
    nr = v(-d[1] / ln, d[0] / ln)
    return [a - d / ln * big] + list(mid) + [b + d / ln * big, b + d / ln * big + nr * big, a - d / ln * big + nr * big]


def shaded_union(c, polys, mid, base, angle, length, color, light=0.18, dark=0.24, under=None, ink=True):
    """Fills polys as one leaf: lit half, shaded half right of mid, inked."""
    col = rgb(color)
    res = c.blob(polys, axis_fill(base, angle, length, shade(col, -0.05), shade(col, light)))
    if res is None:
        return
    m, x0, y0 = res
    side = c.poly_mask(_right_side(mid), x0, y0, m.shape)
    if under is not None:
        c.masked(m, x0, y0, axis_fill(base, angle, length, shade(under, -0.1), shade(under, 0.06)), inside=side)
    else:
        c.masked(m, x0, y0, axis_fill(base, angle, length, shade(col, -dark - 0.06), shade(col, -dark * 0.45)), inside=side)
    if ink:
        _ink_only(c, polys, ink_of(col))


def _ink_only(c, polys, ink, w=0.55):
    allp = [p for poly in polys for p in poly]
    from draw import SS
    xs = [p[0] for p in allp]
    ys = [p[1] for p in allp]
    pad = w + 2
    x0 = max(0, int((min(xs) - pad) * SS))
    y0 = max(0, int((min(ys) - pad) * SS))
    x1 = min(c.w * SS, int((max(xs) + pad) * SS) + 1)
    y1 = min(c.h * SS, int((max(ys) + pad) * SS) + 1)
    if x1 <= x0 or y1 <= y0:
        return
    m = np.zeros((y1 - y0, x1 - x0), dtype=np.float32)
    for poly in polys:
        m = np.maximum(m, c.poly_mask(poly, x0, y0, m.shape))
    k = max(1, int(round(w * SS)))
    er = m.copy()
    for _ in range(k):
        e = er.copy()
        e[1:, :] = np.minimum(e[1:, :], er[:-1, :])
        e[:-1, :] = np.minimum(e[:-1, :], er[1:, :])
        e[:, 1:] = np.minimum(e[:, 1:], er[:, :-1])
        e[:, :-1] = np.minimum(e[:, :-1], er[:, 1:])
        er = e
    c._over(np.clip(m - er, 0, 1), ink, 1.0, x0, y0)


def lobed_leaf(c, base, angle, length, width, color, lobes=3, envelope="obovate", core=0.22,
               lobe_w=0.42, forward=35, teeth=1, bristle=0.0, bend=0.0, petiole=0.0, seed=1,
               under=None, round_tips=False, vein_color=None, terminal=1.0, start=0.16, stop=0.86,
               tooth_len=0.32, light=0.18, dark=0.24):
    """A leaf with distinct lobes off a central blade (oaks, maples seen as
    pinnate lobes, mugwort, thimbleberry-like edges). Each lobe can carry a
    few teeth, and bristles on every point (black oak)."""
    r = rng(seed)
    if petiole > 0:
        pp = arc(base, angle + 180, petiole, r.uniform(-10, 10))
        c.stroke(pp[::-1], max(1.0, width * 0.06), max(0.8, width * 0.045), shade(color, -0.25))
    mid, core_poly = _blade(base, angle, length, width * core, shape="elliptic", bend=bend, n=40)
    polys = [core_poly]
    tips = []
    veins = []
    for side in (-1, 1):
        for i in range(lobes):
            t = start + (stop - start) * (i + 0.5 + (0.18 if side > 0 else -0.05)) / lobes
            p, hd = along(mid, t)
            env = profile(envelope, t) * r.uniform(0.9, 1.08)
            L = width / 2 * env
            a = hd + side * (90 - forward) + r.uniform(-6, 6)
            sub_mid, sub = _blade(p, a, L, L * lobe_w * 2 if not round_tips else L * lobe_w * 2.4,
                                  shape="round" if round_tips else "lanceolate", bend=-side * 8)
            polys.append(sub)
            tip = sub_mid[-1]
            tips.append((tip, a))
            veins.append(sub_mid[:int(len(sub_mid) * 0.85)])
            for j in range(teeth):
                tp, th = along(sub_mid, 0.45 + 0.25 * j)
                for s2 in ([1] if j % 2 == 0 else [-1]):
                    ta = th + s2 * 55 * (1 if side > 0 else -1) * -1
                    tm, tpoly = _blade(tp, a - side * 50 * s2, L * tooth_len, L * tooth_len * 0.8, shape="lanceolate")
                    polys.append(tpoly)
                    tips.append((tm[-1], a - side * 50 * s2))
    if terminal:
        p, hd = along(mid, stop - 0.02)
        L = length * (1 - stop + 0.1) * terminal
        tm, tpoly = _blade(p, hd, L, L * 0.55, shape="lanceolate")
        polys.append(tpoly)
        tips.append((tm[-1], hd))
        if teeth:
            for s2 in (-1, 1):
                q, th = along(tm, 0.45)
                tm2, tp2 = _blade(q, hd + s2 * 50, L * tooth_len, L * tooth_len * 0.8, shape="lanceolate")
                polys.append(tp2)
                tips.append((tm2[-1], hd + s2 * 50))
    shaded_union(c, polys, mid, base, angle, length, color, under=under, light=light, dark=dark)
    vc = vein_color if vein_color is not None else shade(color, 0.3)
    c.stroke(mid[:int(len(mid) * 0.96)], max(0.6, width * 0.05), 0.35, vc)
    for vp in veins:
        c.stroke(vp, 0.55, 0.3, vc, alpha=0.9)
    if bristle:
        for tp, a in tips:
            c.line([tp, polar(tp, a, bristle)], 0.4, shade(color, -0.55))
    return mid[-1]


def umbel2(c, top, n, radius, height, flower_fn, stalk_color="#6f8a4a", seed=1, rays_w=0.35, flat=0.25,
           order="back"):
    """A corymb or umbel: flower stalks from 'top' rising to a dome 'height'
    above it, 'radius' wide; flat=0 is a round ball, 1 a flat top."""
    r = rng(seed)
    pts = []
    for k in range(n):
        x = r.uniform(-1, 1)
        x = math.copysign(abs(x) ** 0.8, x)
        y = top[1] - height * (1 - (1 - flat) * x * x) - r.uniform(0, height * 0.18)
        pts.append(v(top[0] + x * radius, y))
    pts.sort(key=lambda p: -p[1] if order == "back" else p[1])
    for p in pts:
        ctrl = v(top[0] + (p[0] - top[0]) * 0.2, top[1] - height * 0.5)
        c.line(bezier(top, ctrl, p, n=10), rays_w * 2, stalk_color)
    for i, p in enumerate(pts):
        flower_fn(c, p, math.degrees(math.atan2(p[0] - top[0], top[1] - p[1])), i)
    return pts
