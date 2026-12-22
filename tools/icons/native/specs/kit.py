"""Shapes many icons share: leaves, berries, bowls, cups, pages, shoes..."""
import math

from painter import C, D, E, G, L, R, S  # noqa: F401


def leaf(cx, cy, rx, ry, angle=0, mat="leaf", vein=True):
    a = math.radians(angle)
    c, s = math.cos(a), math.sin(a)
    pts = []
    for i in range(16):
        t = i / 16 * math.tau
        u = math.cos(t) * rx
        v = math.sin(t) * ry * (1 - 0.25 * max(0, math.cos(t)) ** 3)
        pts.append((cx + u * c - v * s, cy + u * s + v * c))
    out = [G(pts, mat, "ball")]
    if vein:
        out.append(S((mat, 3), (cx - rx * .7 * c, cy - rx * .7 * s), (cx + rx * .6 * c, cy + rx * .6 * s)))
    return out


def berry(cx, cy, r, mat="red", shine=True):
    out = [E(cx, cy, r, r, mat)]
    if shine:
        out.append(D((mat, 3), (cx - r * .4, cy - r * .5)))
        out.append(D("snow", (cx - r * .45, cy - r * .45)))
    return out


def bowl(food, rim="wood", y=16):
    """A shallow bowl; [food] is heaped behind its front lip."""
    return ([E(16, y + 1, 12.5, 4.5, rim, "flat")]
            + food
            + [G([(3.5, y + 1), (8, y + 3.6), (16, y + 5), (24, y + 3.6), (28.5, y + 1), (26, y + 8), (21, y + 11), (11, y + 11), (6, y + 8)], rim, "ball"),
               S((rim, 3), (5, y + 3), (10, y + 5), (16, y + 6))])


def cup(mat="white", drink="brown", band=None, steam=True):
    out = [L([(22, 14), (27, 15), (27, 21), (22, 23)], 2.4, mat),
           R(7, 11, 23, 28, mat, "cyl", c=2),
           E(15, 11.5, 8, 2.6, mat, "flat"), E(15, 11.8, 6, 1.6, drink, "base", line=False)]
    if band:
        out.append(R(7, 17, 23, 21, band, "cyl", line=False))
    if steam:
        out += [S("granite4", (11, 8), (10, 6), (11, 4), free=True), S("granite4", (18, 8), (19, 6), (18, 3), free=True)]
    return out


def page(emblem=(), mat="paper", lines=(19, 22, 25)):
    """A sheet with a turned corner, an emblem in the top half and writing."""
    out = [G([(7, 3), (21, 3), (26, 8), (26, 29), (7, 29)], mat),
           G([(21, 3), (26, 8), (21, 8)], "cream", "dark")]
    out += list(emblem)
    for i, y in enumerate(lines):
        out.append(S("granite2", (10, y), (23 - (i % 3 == 2) * 6, y)))
    return out


def card(mat="paper"):
    return [R(3, 7, 29, 26, mat, c=1)]


def book(mat, emblem=()):
    return [R(8, 5, 27, 29, "paper", "flat", c=1), S("granite2", (25, 8), (25, 27)),
            R(5, 3, 23, 27, mat, c=1), R(5, 3, 8, 27, mat, "dark"),
            S((mat, 3), (9, 4), (21, 4))] + list(emblem)


def sack(mat="khaki", tie="red", body=()):
    return [G([(11, 9), (10, 4), (15, 6), (18, 3), (22, 5), (21, 9)], mat, "flat"),
            E(16, 19.5, 11.5, 9.5, mat), R(9, 25, 23, 28.5, mat, "dark", c=2, line=False),
            L([(10.5, 10), (21.5, 10)], 2.2, tie)] + list(body)


def shoe(mat, sole="ink", lace="white", toe_cap=None, low=False):
    """A shoe side on, toe to the left."""
    out = [G([(3, 22), (5, 18), (13, 15), (17, 8 if not low else 11), (27, 9 if not low else 12), (29, 20), (29, 24), (3, 24)], mat, "ball"),
           G([(3, 23), (29, 23), (29, 26), (26, 27), (6, 27), (3, 25)], sole),
           E(22.5, 10.5 if not low else 13, 4.6, 1.7, "ink", "dark")]
    if toe_cap:
        out.append(G([(3, 22), (5, 18), (10, 17), (10, 22)], toe_cap, "ball"))
    for i in range(3):
        x, y = 13 + i * 2.2, 15.5 - i * 1.9
        out.append(S((lace, 3), (x, y), (x + 3, y + 2)))
    out.append(S((mat, 3), (19, 14), (26, 15)))
    return out


def fly(body, hackle=None, wing=None, tail=None):
    """A trout fly on a bare hook."""
    out = [L([(21, 15), (25, 16), (26, 22), (23, 26), (19, 25), (19, 22)], 1.8, "metal"),
           E(3.8 + 1.5, 15, 1.8, 1.8, "metal", "flat")]
    if tail:
        out += [L([(22, 15), (29, 9)], 1.4, tail), L([(22, 16), (28, 14)], 1.2, tail)]
    out.append(L([(7, 15), (22, 15)], 4.6, body, "roll"))
    if wing:
        out += [E(10.5, 8.5, 3, 6, wing, angle=-20), E(15, 8, 3, 6.4, wing, angle=18)]
    if hackle:
        for dx, dy in ((-5, -6), (-2, -7), (2, -6), (-6, 4), (-3, 7), (1, 6), (4, -5), (4, 5)):
            out.append(L([(12, 15), (12 + dx, 15 + dy)], 1.0, hackle, line=False))
    out.append(S((body, 3), (8, 14), (20, 14)))
    for x in (11, 15, 19):
        out.append(S((body, 1), (x, 14), (x, 16)))
    return out


def hat_brim(crown, band=None, brim_rx=13.5, top=7, wide=True):
    out = [E(16, 22, brim_rx, 5.5, crown, "flat"),
           G([(8, 21), (9.5, top + 4), (12, top), (20, top), (22.5, top + 4), (24, 21), (20, 23.5), (12, 23.5)], crown, "ball")]
    if band:
        out.append(G([(8.4, 17), (23.6, 17), (24, 21), (20, 23), (12, 23), (8, 21)], band, "cyl"))
    out.append(S((crown, 3), (11, top + 2), (15, top + 1)))
    return out


def cap(mat, bill=None, button=True):
    out = [E(15, 17.5, 11, 10, mat), R(4, 19, 27, 28.6, mat, "flat", line=False)]
    out = [G([(4, 22), (5, 15), (9, 9), (15, 7.5), (21, 9), (25, 15), (26, 22)], mat, "ball"),
           G([(14, 21), (26, 20), (29.5, 23), (29, 25), (18, 25.5), (13, 24)], bill or mat, "flat"),
           S((mat, 1), (15, 8), (13, 14), (13, 21))]
    if button:
        out.append(E(15, 7.5, 2, 1.4, mat, "light"))
    return out


def beanie(mat, cuff, pom=None, stripes=None):
    out = [G([(5, 24), (6, 15), (10, 9), (16, 7), (22, 9), (26, 15), (27, 24)], mat, "ball")]
    if stripes:
        out += [R(6, 15, 26, 18, stripes, "cyl", line=False), R(9, 10, 23, 12, stripes, "cyl", line=False)]
    out.append(R(4, 20, 28, 28, cuff, "cyl", c=2))
    for x in range(7, 27, 3):
        out.append(S((cuff, 1), (x, 22), (x, 26)))
    if pom:
        out += [E(16, 6, 4.4, 3.6, pom), D((pom, 1), (15, 6), (18, 7))]
    return out
