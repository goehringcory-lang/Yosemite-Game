"""Fences, hitch rails, gates, bells, lamps, flags and other things on posts."""
from __future__ import annotations

import numpy as np

from draw import noise, rgba
from paint import prop

# One hitch rail for the whole park: this tall, with posts this thick.
RAIL_H = 28
RAIL_POST = 8


def _hitch(cv, x0, y0, w, h, ramp="wood", trough=False):
    foot = y0 + h
    top = foot - min(RAIL_H, h)
    span = w - RAIL_POST - 4
    n = max(1, round(span / 56))
    for i in range(n + 1):
        px = x0 + 2 + round(i * span / n)
        cv.pole(px, top, RAIL_POST, foot - top, ramp)
    cv.rail(x0, top + 5, w, 5, ramp, ends=True)
    for i in range(n + 1):                       # the lashing at each post
        px = x0 + 2 + round(i * span / n)
        for k in (2, 5):
            cv.vl(px + k, top + 5, 5, "canvas2")


@prop("may_lake/hitch_rail", "merced_lake/hitch_rail", "tuolumne/sunrise_hitch_rail",
      "wawona/hitching_rail", "vogelsang/hitch_rail", "tuolumne/glen_aulin_hitch_rail")
def hitch(cv, x0, y0, w, h):
    _hitch(cv, x0, y0, w, h)


def _fence(cv, x0, y0, w, h, ramp, posts, rails, pw=8):
    """Rails run edge to edge so the pictures tile; posts at `posts`."""
    for ry in rails:
        cv.rail(x0 - 2, ry, w + 4, 5, ramp)
    for px in posts:
        cv.pole(px, y0, pw, h, ramp)
        for ry in rails:
            cv.rect(px + pw // 2 - 1, ry + 1, 2, 2, rgba(ramp, 0))


@prop("curry/fence_h", ramp="wood")
def curry_fence_h(cv, x0, y0, w, h, ramp):
    _fence(cv, 0, y0, cv.w, h, ramp, [x0], [y0 + 4, y0 + 13], 7)


@prop("wawona/fence_h", ramp="oldwood")
def wawona_fence_h(cv, x0, y0, w, h, ramp):
    _fence(cv, 0, y0, cv.w, h, ramp, [0, cv.w // 2], [y0 + 7, y0 + 19], 8)


@prop("curry/fence_v", ramp="wood")
@prop("wawona/fence_v", ramp="oldwood")
def fence_v(cv, x0, y0, w, h, ramp):
    """A run seen end on: the rail going away, one capped post per picture."""
    cx = x0 + w // 2
    cv.rect(cx - 4, 0, 8, cv.h, "ink")
    for i, k in enumerate((4, 4, 3, 3, 2, 1)):
        cv.vl(cx - 3 + i, 0, cv.h, rgba(ramp, k))
    for yy in range(5, cv.h, 11):
        cv.vl(cx - 1, yy, 4, rgba(ramp, 2))
    cv.pole(cx - min(7, w // 2), y0 + 2, min(14, w), 16, ramp)
    cv.hl(cx - 4, y0 + 8, 8, rgba(ramp, 1))


@prop("merced_lake/pole_fence")
def pole_fence(cv, x0, y0, w, h):
    _fence(cv, x0 + 2, y0, w - 4, h, "wood", [x0, x0 + w // 2 - 4, x0 + w - 8], [y0 + 7, y0 + 20])


@prop("merced_lake/cattle_gate")
def cattle_gate(cv, x0, y0, w, h):
    third = w // 3
    for ry in (y0 + 8, y0 + 23):
        cv.rail(x0, ry, w, 5, "wood")
    cv.rail(x0 + third, y0 + 16, third, 4, "oldwood")
    cv.line(x0 + third + 3, y0 + 27, x0 + third * 2 - 5, y0 + 9, "ink", 5)
    cv.line(x0 + third + 3, y0 + 28, x0 + third * 2 - 5, y0 + 10, "oldwood4", 3)
    for px in (x0, x0 + third - 4, x0 + third * 2 - 4, x0 + w - 8):
        cv.pole(px, y0, 8, h, "wood")
    cv.box(x0 + third * 2 - 9, y0 + 13, 6, 6, "iron", 3)


@prop("crane_flat/gate")
def barrier_gate(cv, x0, y0, w, h):
    for px in (x0, x0 + w - 8):
        cv.pole(px, y0, 8, h, "darkwood")
    cv.box(x0 + 6, y0 + 4, w - 12, 8, "gold", 4)
    cv.box(x0 + 6, y0 + 18, w - 12, 8, "gold", 3)
    for xx in range(x0 + 14, x0 + w - 16, 18):
        cv.box(xx, y0 + 11, 5, 8, "gold", 2)


@prop("badger_pass/road_gate")
def road_gate(cv, x0, y0, w, h):
    cv.pole(x0, y0, 9, h, "oldwood")
    cv.box(x0 + 7, y0 + 5, w - 16, 8, "gold", 4)
    for xx in range(x0 + 12, x0 + w - 16, 14):
        cv.poly([(xx, y0 + 6), (xx + 6, y0 + 6), (xx + 3, y0 + 11), (xx - 3, y0 + 11)], "iron1")
    cv.box(x0 + w - 12, y0 + 2, 12, 13, "red", 3)
    cv.rect(x0 + w - 9, y0 + 5, 4, 3, "red5")


@prop("curry/rope_fence")
def rope_fence(cv, x0, y0, w, h):
    for px in (x0, x0 + w - 8):
        cv.pole(px, y0, 8, h, "white")
    for i in range(w - 16):
        sag = int(round(5 * np.sin(np.pi * i / max(1, w - 17))))
        cv.vl(x0 + 8 + i, y0 + 5 + sag, 4, "ink")
        cv.px(x0 + 8 + i, y0 + 6 + sag, "red4")
        cv.px(x0 + 8 + i, y0 + 7 + sag, "red2" if i % 3 else "red4")


# ------------------------------------------------------------- dinner bells
def _triangle(cv, cx, y):
    pts = [(cx, y), (cx + 8, y + 15), (cx - 8, y + 15)]
    for i in range(3):
        a, b = pts[i], pts[(i + 1) % 3]
        cv.line(a[0] - 1, a[1] - 1, b[0] - 1, b[1] - 1, "ink", 4)
    for i in range(3):
        a, b = pts[i], pts[(i + 1) % 3]
        cv.line(a[0], a[1], b[0], b[1], "steel4" if i == 2 else "steel3", 2)
    cv.line(cx + 4, y + 9, cx + 8, y + 2, "iron4", 2)       # the striker


@prop("may_lake/dinner_triangle", "tuolumne/glen_aulin_bell", "tuolumne/sunrise_triangle")
def triangle_post(cv, x0, y0, w, h):
    cv.pole(x0, y0, 9, h, "wood")
    cv.rail(x0 + 5, y0 + 3, w - 6, 4, "wood", ends=True)
    cv.line(x0 + 8, y0 + 14, x0 + 16, y0 + 7, "ink", 3)
    cv.line(x0 + 8, y0 + 14, x0 + 16, y0 + 7, "wood2")
    cx = x0 + w - 9
    cv.vl(cx, y0 + 8, 6, "canvas3")
    _triangle(cv, cx, y0 + 14)


@prop("merced_lake/camp_bell")
def camp_bell(cv, x0, y0, w, h):
    for px in (x0, x0 + w - 8):
        cv.pole(px, y0 + 2, 8, h - 2, "wood")
    cv.rail(x0, y0 + 2, w, 5, "wood", ends=True)
    cx = x0 + w // 2
    cv.vl(cx, y0 + 8, 7, "canvas3")
    _triangle(cv, cx, y0 + 15)


# ------------------------------------------------------------- lamps
@prop("ahwahnee/lamp_wrought")
def lamp_wrought(cv, x0, y0, w, h):
    cx = x0 + w // 2
    cv.box(cx - 7, y0 + h - 7, 14, 7, "stone", 3)
    cv.box(cx - 3, y0 + 30, 6, h - 36, "iron", 2)
    for yy in (y0 + 32, y0 + h - 14):
        cv.box(cx - 5, yy, 10, 4, "gold", 1)
    for s in (-1, 1):                              # scrolls
        cv.line(cx + s * 3, y0 + 40, cx + s * 8, y0 + 34, "ink", 2)
        cv.rect(cx + s * 7 - 1, y0 + 33, 3, 3, "iron3")
    _lamp_head(cv, cx, y0, 16)


def _lamp_head(cv, cx, y0, w):
    cv.rect(cx - 2, y0, 4, 3, "ink")
    cv.box(cx - w // 2, y0 + 3, w, 5, "iron", 3)
    cv.box(cx - w // 2 + 2, y0 + 7, w - 4, 19, "iron", 1)
    cv.rect(cx - w // 2 + 4, y0 + 9, w - 8, 15, "glow3")
    cv.rect(cx - 2, y0 + 14, 4, 8, "glow5")
    cv.vl(cx, y0 + 9, 15, "iron1")
    cv.box(cx - w // 2 + 1, y0 + 25, w - 2, 5, "iron", 2)


@prop("curry/lamp_post")
def lamp_post(cv, x0, y0, w, h):
    cx = x0 + w // 2
    cv.box(cx - 9, y0 + h - 6, 18, 6, "iron", 2)
    cv.box(cx - 6, y0 + h - 12, 12, 8, "iron", 3)
    cv.box(cx - 3, y0 + 28, 6, h - 38, "iron", 2)
    _lamp_head(cv, cx, y0, min(w, 20))


@prop("tuolumne/lamp_post")
def lamp_log(cv, x0, y0, w, h):
    """A peeled log with a kerosene lamp hung from its arm."""
    cv.pole(x0, y0, 9, h, "wood")
    cv.rail(x0 + 5, y0 + 3, w - 6, 4, "wood", ends=True)
    cx = x0 + w - 6
    cv.vl(cx, y0 + 8, 5, "iron3")
    cv.box(cx - 5, y0 + 13, 11, 4, "iron", 2)
    cv.box(cx - 4, y0 + 16, 9, 10, "glow", 3)
    cv.rect(cx - 1, y0 + 19, 3, 5, "glow5")
    cv.box(cx - 5, y0 + 25, 11, 4, "iron", 2)


# ------------------------------------------------------------- flags and poles
def _flag(cv, x, y, w, h, phase=None):
    # phase runs the ripple out along the cloth, still where it's tied on
    wave = [int(round(1.6 * np.sin(i / 4.5 - (phase or 0.0)) * (min(1.0, i / 6) if phase is not None else 1.0))) for i in range(w)]
    for i in range(w):
        t = y + wave[i]
        cv.vl(x + i, t - 1, h + 2, "ink")
        for j in range(h):
            stripe = (j * 7 // h) % 2
            cv.px(x + i, t + j, "white4" if stripe else "red3")
        if i < w * 2 // 5:
            cv.vl(x + i, t, h // 2 + 1, "blue2")
            for j in range(1, h // 2, 3):
                if (i + j // 3) % 3 == 1:
                    cv.px(x + i, t + j, "white5")
        if wave[i] > wave[i - 1] if i else False:
            cv.shade(np.pad(np.ones((h + 2, 1), bool), ((max(t - 1, 0), cv.h - max(t - 1, 0) - h - 2),
                                                         (x + i, cv.w - x - i - 1))), -1)
    cv.vl(x + w, y + wave[-1] - 1, h + 2, "ink")


def _mast(cv, x, y, h):
    cv.ellipse(x + 2, y + 2, 3.4, 3.4, "ink")
    cv.ellipse(x + 2, y + 2, 2.4, 2.4, "gold4")
    cv.pole(x, y + 4, 6, h - 8, "steel", cap=False)
    cv.box(x - 4, y + h - 6, 14, 6, "stone", 3)


@prop("el_portal/flagpole")
def flagpole(cv, x0, y0, w, h):
    _mast(cv, x0 + 4, y0, h)
    _flag(cv, x0 + 10, y0 + 8, w - 12, 26)


@prop("curry/flagpole")
def flagpoles(cv, x0, y0, w, h):
    step = 48  # one frame's cell: the pole stands at the same spot in each
    for i in range(3):
        x = x0 + 4 + i * step
        _mast(cv, x, y0, h)
        _flag(cv, x + 6, y0 + 9, 34, 24, i * 2 * np.pi / 3)


@prop("wawona/golf_flag")
def golf_flag(cv, x0, y0, w, h):
    cv.pole(x0, y0, 5, h - 3, "white", cap=False)
    cv.ellipse(x0 + 2, y0 + h - 2, 4, 2, "ink")
    cv.poly([(x0 + 5, y0 + 1), (x0 + w - 1, y0 + 4), (x0 + w - 5, y0 + 15), (x0 + 5, y0 + 17)], "ink")
    cv.poly([(x0 + 5, y0 + 2), (x0 + w - 3, y0 + 5), (x0 + w - 6, y0 + 14), (x0 + 5, y0 + 15)], "red3")
    cv.line(x0 + 5, y0 + 3, x0 + w - 5, y0 + 5, "red5")
    cv.ellipse(x0 + 11, y0 + 9, 2.5, 2.5, "white4")


@prop("crane_flat/windsock")
def windsock(cv, x0, y0, w, h):
    cv.pole(x0, y0, 6, h, "iron", cap=False)
    n = w - 7
    for i in range(n):
        t = i / n
        half = 11 - t * 6
        mid = y0 + 14 + t * 6
        ramp = "orange" if (i * 5 // n) % 2 == 0 else "white"
        cv.vl(x0 + 6 + i, int(mid - half) - 1, int(half * 2) + 2, "ink")
        cv.vl(x0 + 6 + i, int(mid - half), int(half * 2), rgba(ramp, 3))
        cv.vl(x0 + 6 + i, int(mid - half), 3, rgba(ramp, 4))
        cv.vl(x0 + 6 + i, int(mid + half) - 3, 3, rgba(ramp, 2))
    cv.vl(x0 + w - 1, y0 + 14, 12, "ink")


@prop("buildings/shuttle_stop")
def shuttle_stop(cv, x0, y0, w, h):
    cx = x0 + w // 2
    cv.pole(cx - 4, y0 + 20, 8, h - 24, "iron", cap=False)
    cv.box(cx - 8, y0 + h - 6, 16, 6, "stone", 3)
    cv.box(x0, y0, w, 24, "green", 3)
    cv.rect(x0 + 3, y0 + 3, w - 6, 18, "green2")
    # a little shuttle
    cv.rect(cx - 9, y0 + 6, 18, 10, "white4")
    for i in range(3):
        cv.rect(cx - 7 + i * 5, y0 + 8, 4, 3, "blue2")
    cv.hl(cx - 9, y0 + 13, 18, "green3")
    for sx in (cx - 7, cx + 3):
        cv.rect(sx, y0 + 15, 4, 3, "ink")
    cv.hl(cx - 6, y0 + 19, 12, "white3")


@prop("badger_pass/ski_rack")
def ski_rack(cv, x0, y0, w, h):
    cv.rail(x0, y0 + 16, w, 5, "darkwood")
    for px in (x0 + 2, x0 + w - 9):
        cv.pole(px, y0 + 12, 7, h - 12, "darkwood")
    cols = ["red", "blue", "gold", "green", "white", "orange", "purple", "teal"]
    n = (w - 16) // 6
    for i in range(n):
        sx = x0 + 10 + i * 6
        ramp = cols[(i // 2 * 3 + cv.seed) % len(cols)]
        top = y0 + (i // 2 % 2) * 3
        cv.rect(sx, top, 5, h - 6 - (top - y0), "ink")
        cv.vl(sx + 1, top + 2, h - 9 - (top - y0), rgba(ramp, 4))
        cv.vl(sx + 2, top + 2, h - 9 - (top - y0), rgba(ramp, 3))
        cv.vl(sx + 3, top + 2, h - 9 - (top - y0), rgba(ramp, 2))
        cv.px(sx + 2, top + 1, rgba(ramp, 5))
        cv.rect(sx + 1, y0 + h // 2 + 4, 3, 4, "iron2")
    cv.rail(x0, y0 + h - 9, w, 5, "darkwood")


@prop("buildings/stables_hitch")
def stables_hitch(cv, x0, y0, w, h):
    _hitch(cv, x0, y0, w, h)


@prop("tuolumne/sunrise_corral")
def corral(cv, x0, y0, w, h):
    n = 5
    for ry in (y0 + 8, y0 + 24):
        cv.rail(x0, ry, w, 5, "wood")
    for i in range(n + 1):
        px = x0 + round(i * (w - 8) / n)
        full = i in (0, n)
        cv.pole(px, y0 + 2, 8, h - 2 if full else 36, "wood")
    cv.box(x0 + w // 2 - 24, y0 + 46, 48, 10, "steel", 3)
    cv.rect(x0 + w // 2 - 22, y0 + 48, 44, 5, "blue3")
    cv.hl(x0 + w // 2 - 18, y0 + 49, 12, "blue5")
