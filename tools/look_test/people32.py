"""Candidate C's people: the player and three visitors drawn natively at 32px.

The game's people are drawn at 16px and doubled (FigurePainter, then
PersonPass), so their pixels are twice the size of the ground's and the
trees'. These are drawn on the same 32x48 frame, one screen pixel per art
pixel of the world's 32px grain, with:

- taller proportions (a head about a third of the height instead of half),
  a figure 42 px from hat to boot;
- a face that reads: two-pixel eyes with a blink, brows, cheeks, a mouth
  that opens to talk;
- hue-shifted three-tone ramps lit from the upper left (vivid.py's colours),
  a selective outline (each part's own darkest tone) so the silhouette holds
  on any ground;
- a soft contact shadow under the boots.

Each sheet keeps the game's layout (CharacterSheet: 27 columns of 32x48,
rows down/up/left/right), so it drops in for the old one. Drawn here: stand,
the two steps, blink, run (the steps), talk and breathe; the acted columns
(sit, wave, chop, ...) are left as the standing pose for this look test.

    python3 tools/look_test/people32.py OUT_DIR     # writes the four sheets under OUT_DIR/assets/sprites/
"""
from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import vivid  # noqa: E402

FW, FH = 32, 48
COLUMNS = 27
STAND, STEP_A, STEP_B, BLINK, RUN_A, RUN_B = 0, 1, 2, 3, 4, 5
TALK, BREATHE = 12, 13
DOWN, UP, LEFT, RIGHT = 0, 1, 2, 3


def _hx(h: str) -> np.ndarray:
    return np.array([int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)], dtype=np.float64) / 255.0


def ramp(base: str, vivid_on: bool = True) -> list[tuple[int, int, int]]:
    """outline, shadow, base, light: a hue-shifted ramp round one colour."""
    lab = vivid.srgb_to_oklab(_hx(base)[None])[0]
    if vivid_on:
        lab = vivid.vivid_lab(lab[None])[0]
    L, a, b = lab
    C = np.hypot(a, b)
    h = np.arctan2(b, a)

    def at(dL: float, dh_cool: float, kC: float) -> tuple[int, int, int]:
        cool, warm = np.radians(262.0), np.radians(85.0)
        hh = h
        if dh_cool > 0:
            hh = h + ((cool - h + np.pi) % (2 * np.pi) - np.pi) * dh_cool
        elif dh_cool < 0:
            hh = h + ((warm - h + np.pi) % (2 * np.pi) - np.pi) * -dh_cool
        c = max(C * kC, 0.012 if dh_cool > 0 else 0.0)
        lab2 = np.array([[max(0.08, L + dL), c * np.cos(hh), c * np.sin(hh)]])
        rgb = vivid.oklab_to_srgb(lab2)[0]
        return tuple(int(round(v * 255)) for v in rgb)
    lift = 0.09 + max(0.0, 0.3 - L) * 1.1   # very dark hair and boots still get a readable light
    return [at(-0.36, 0.45, 0.75), at(-0.11, 0.12, 1.0), at(0.0, 0.0, 1.0), at(lift, -0.3, 0.92)]


OUTLINE_DARK = (42, 28, 38)   # 2a1c26
EYE = (36, 28, 40)


class Fig:
    """A label canvas: each pixel a part name and a tone (-1 shade, 0, +1 light)."""

    def __init__(self) -> None:
        self.part = np.full((FH, FW), "", dtype=object)
        self.tone = np.zeros((FH, FW), dtype=np.int32)
        self.fixed: dict[tuple[int, int], tuple[int, int, int, int]] = {}

    def rect(self, part: str, x0: int, y0: int, x1: int, y1: int, tone: int = 0) -> None:
        for y in range(max(0, y0), min(FH, y1 + 1)):
            for x in range(max(0, x0), min(FW, x1 + 1)):
                self.part[y, x] = part
                self.tone[y, x] = tone

    def px(self, part: str, x: int, y: int, tone: int = 0) -> None:
        if 0 <= x < FW and 0 <= y < FH:
            self.part[y, x] = part
            self.tone[y, x] = tone

    def tone_at(self, x: int, y: int, tone: int) -> None:
        if 0 <= x < FW and 0 <= y < FH and self.part[y, x]:
            self.tone[y, x] = tone

    def color(self, x: int, y: int, rgba: tuple[int, int, int, int]) -> None:
        if 0 <= x < FW and 0 <= y < FH:
            self.fixed[(x, y)] = rgba

    def row(self, part: str, y: int, x0: int, x1: int, tone: int = 0) -> None:
        self.rect(part, x0, y, x1, y, tone)

    def render(self, ramps: dict[str, list[tuple[int, int, int]]], shade_parts: set[str]) -> np.ndarray:
        out = np.zeros((FH, FW, 4), dtype=np.uint8)
        P = self.part
        for y in range(FH):
            for x in range(FW):
                p = P[y, x]
                if not p:
                    continue
                t = self.tone[y, x]
                # light from the upper left, by the part's extent on this row
                # (straps and pockets on a shirt don't break it up)
                if p in shade_parts and t == 0:
                    xs = np.nonzero(P[y] == p)[0]
                    x0, x1 = xs.min(), xs.max()
                    top_open = y == 0 or P[y - 1, x] != p
                    if x1 - x0 >= 3 and x1 - x <= (1 if x1 - x0 < 8 else 2):
                        t = -1
                    elif x - x0 == 0 and x1 - x0 >= 2:
                        t = 1
                    elif top_open and x - x0 < (x1 - x0) * 0.6:
                        t = 1
                r = ramps[p]
                out[y, x, :3] = r[{-2: 0, -1: 1, 0: 2, 1: 3}[max(-2, min(1, t))]]
                out[y, x, 3] = 255
        for (x, y), c in self.fixed.items():
            out[y, x] = c
        # selective outline: an empty pixel touching the figure takes the
        # darkest tone of what it touches (a cool near-black below and right)
        filled = out[..., 3] > 0
        res = out.copy()
        for y in range(FH):
            for x in range(FW):
                if filled[y, x]:
                    continue
                touch = []
                for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                    xx, yy = x + dx, y + dy
                    if 0 <= xx < FW and 0 <= yy < FH and filled[yy, xx] and P[yy, xx]:
                        touch.append((dx, dy, P[yy, xx]))
                if not touch:
                    continue
                below_right = any(dy == -1 or dx == -1 for dx, dy, _p in touch)
                c = OUTLINE_DARK
                res[y, x, :3] = c
                res[y, x, 3] = 255
        return res


# ------------------------------------------------------------------ looks --

LOOKS = {
    # the player wears the creator's Poppy shirt (an option it already has):
    # a warm red no meadow, river or forest uses, so you are found at a glance
    "player": {"skin": "e0ac7e", "hair": "5a3a22", "hat": "7a5232", "hat_style": "wide", "band": "47301f",
               "top": "d8502e", "bottom": "3b4660", "boots": "47301f", "pack": "8a5a30", "hair_style": "short"},
    "traveler_day_hiker": {"skin": "7e4c2a", "hair": "1a1410", "hat": "c8a860", "hat_style": "wide", "band": "86694b",
                           "top": "e0a93a", "bottom": "6b5a44", "socks": "b3362b", "boots": "47301f", "pack": "2c7a4a",
                           "hair_style": "short", "stick": "6b4829"},
    "traveler_ranger": {"skin": "a8703f", "hair": "1a1410", "hat": "b89a68", "hat_style": "campaign", "band": "5e4a38",
                        "top": "cbb88e", "bottom": "3d5a32", "boots": "2a1b14", "badge": "f1cf6a", "hair_style": "short",
                        "patch": "2c5c37"},
    "traveler_hotel_guest": {"skin": "f0c8a0", "hair": "6b4829", "hat": "e8d49a", "hat_style": "boater", "band": "3a6fb0",
                             "top": "8fb4e0", "bottom": "5a78b8", "boots": "47301f", "hair_style": "long",
                             "dress": True, "parasol": "f08aa8"},
}

# rows of the figure (frame 32x48, feet on row 44)
HAT_TOP, HEAD_TOP, HEAD_BOT = 1, 7, 20
TORSO_TOP, TORSO_BOT = 22, 32
LEG_TOP, BOOT_TOP, FOOT = 33, 41, 44


def _hat(f: Fig, look: dict, facing: int, bob: int) -> None:
    st = look["hat_style"]
    y = HAT_TOP + bob
    side = facing in (LEFT, RIGHT)
    if st == "wide":
        f.rect("hat", 10, y + 1, 21, y + 4)
        f.row("hat", y, 11, 20)
        f.row("hat", y, 11, 17, 1)
        f.row("band", y + 4, 10, 21)
        f.rect("hat", 5 if not side else 4, y + 5, 26, y + 6)
        f.row("hat", y + 5, 6, 25, 1)
    elif st == "campaign":
        f.rect("hat", 11, y + 1, 20, y + 4)
        f.rect("hat", 14, y, 17, y, 1)
        if not side:
            f.px("hat", 15, y + 2, -1)
            f.px("hat", 16, y + 2, -1)
        f.row("band", y + 4, 11, 20)
        f.row("hat", y + 5, 5, 26)
        f.row("hat", y + 6, 6, 25, -1)
    elif st == "boater":
        f.rect("hat", 10, y + 1, 21, y + 4)
        f.row("hat", y + 1, 11, 20, 1)
        f.rect("band", 10, y + 3, 21, y + 4)
        f.rect("hat", 6, y + 5, 25, y + 6)
        f.row("hat", y + 5, 7, 24, 1)


def _round_head(f: Fig, x0: int, x1: int, y0: int, y1: int) -> None:
    f.rect("skin", x0, y0, x1, y1)
    for x, y in ((x0, y1), (x1, y1), (x0, y1 - 1), (x1, y1 - 1), (x0 + 1, y1)):
        f.part[y, x] = ""
    f.part[y1, x1 - 1] = ""


def _eyes(f: Fig, xs: list[int], ey: int, col: int) -> None:
    for x in xs:
        if col == BLINK:
            f.color(x, ey + 1, (*EYE, 255))
        else:
            f.color(x, ey, (*EYE, 255))
            f.color(x, ey + 1, (*EYE, 255))


def _head_front(f: Fig, look: dict, col: int, bob: int, back: bool) -> None:
    y0, y1 = HEAD_TOP + bob, HEAD_BOT + bob
    _round_head(f, 8, 23, y0, y1)
    f.rect("skin", 14, y1 + 1, 17, y1 + 1, -1)  # neck
    long_ = look["hair_style"] == "long"
    if back:
        f.rect("hair", 8, y0, 23, y1 - (0 if long_ else 3))
        f.row("hair", y0 + 1, 9, 22, 1)
        f.rect("hair", 9, y0 + 2, 13, y0 + 3, 1)
        f.rect("hair", 11, y0 + 5, 12, y0 + 7, 1)
        for x in (8, 23):
            f.part[y1, x] = ""
        if long_:
            f.rect("hair", 9, y1 + 1, 22, y1 + 3)
        return
    f.rect("hair", 8, y0, 23, y0 + 1)
    f.rect("hair", 8, y0 + 2, 10, y0 + 2)
    f.rect("hair", 21, y0 + 2, 23, y0 + 2)
    f.px("hair", 8, y0 + 3, -1)
    f.px("hair", 23, y0 + 3, -1)
    if long_:
        f.rect("hair", 7, y0 + 1, 8, y1 + 2)
        f.rect("hair", 23, y0 + 1, 24, y1 + 2)
    ey = y0 + 6
    _eyes(f, [13, 18], ey, col)
    blush = (232, 132, 120, 255)
    f.color(11, ey + 3, blush)
    f.color(20, ey + 3, blush)
    if col == TALK:
        f.color(15, ey + 4, (130, 46, 48, 255))
        f.color(16, ey + 4, (130, 46, 48, 255))


def _head_side(f: Fig, look: dict, col: int, bob: int) -> None:
    """Facing left."""
    y0, y1 = HEAD_TOP + bob, HEAD_BOT + bob
    _round_head(f, 9, 23, y0, y1)
    f.px("skin", 8, y0 + 7)           # nose
    f.rect("skin", 14, y1 + 1, 18, y1 + 1, -1)
    long_ = look["hair_style"] == "long"
    f.rect("hair", 9, y0, 23, y0 + 1)
    f.rect("hair", 18, y0 + 2, 23, y0 + 3)
    f.rect("hair", 20, y0 + 4, 23, y1 - (0 if long_ else 4))
    if long_:
        f.rect("hair", 19, y0 + 4, 23, y1 + 3)
    f.px("skin", 18, y0 + 6, -1)      # ear
    f.px("skin", 18, y0 + 7, -1)
    ey = y0 + 6
    _eyes(f, [11], ey, col)
    f.color(13, ey + 3, (232, 132, 120, 255))
    if col == TALK:
        f.color(10, ey + 4, (130, 46, 48, 255))


def _body_front(f: Fig, look: dict, col: int, facing: int, bob: int) -> None:
    back = facing == UP
    lift_l = 2 if col in (STEP_A, RUN_A) else 0
    lift_r = 2 if col in (STEP_B, RUN_B) else 0
    breathe = 1 if col == BREATHE else 0
    top = TORSO_TOP + bob
    if look.get("dress"):
        for i, y in enumerate(range(LEG_TOP - 1, BOOT_TOP + 1)):
            f.row("bottom", y, 9 - i // 3, 22 + i // 3)
        f.row("bottom", BOOT_TOP + 1, 7, 24, -1)
        f.rect("boots", 11, BOOT_TOP + 2 - lift_l, 14, FOOT - lift_l)
        f.rect("boots", 17, BOOT_TOP + 2 - lift_r, 20, FOOT - lift_r)
    else:
        f.rect("bottom", 10, LEG_TOP, 21, LEG_TOP + 2)
        f.rect("bottom", 10, LEG_TOP, 14, BOOT_TOP - 1 - lift_l)
        f.rect("bottom", 17, LEG_TOP, 21, BOOT_TOP - 1 - lift_r)
        if look.get("socks"):
            f.row("socks", BOOT_TOP - 1 - lift_l, 10, 14)
            f.row("socks", BOOT_TOP - 1 - lift_r, 17, 21)
        f.rect("boots", 10, BOOT_TOP - lift_l, 14, FOOT - lift_l)
        f.rect("boots", 17, BOOT_TOP - lift_r, 21, FOOT - lift_r)
        f.row("boots", BOOT_TOP - lift_l, 10, 14, 1)
        f.row("boots", BOOT_TOP - lift_r, 17, 21, 1)
    f.rect("top", 9, top, 22, TORSO_BOT)
    f.row("belt", TORSO_BOT, 9, 22)
    if back and look.get("pack"):
        f.rect("pack", 10, top + 1, 21, TORSO_BOT - 1)
        f.row("pack", top + 1, 11, 20, 1)
        f.rect("pack", 12, top + 5, 19, top + 7, 1)
    if not back:
        if look.get("badge"):
            f.color(12, top + 3, (*ramp(look["badge"])[3], 255))
            f.color(12, top + 4, (*ramp(look["badge"])[2], 255))
        f.tone_at(15, top, -1)
        f.tone_at(16, top, -1)
    sw_l = 1 if col in (STEP_B, RUN_B) else (-1 if col in (STEP_A, RUN_A) else 0)
    sw_r = -sw_l
    f.rect("top", 6, top + 1, 8, 29 + sw_l - breathe)
    f.rect("top", 23, top + 1, 25, 29 + sw_r - breathe)
    f.rect("skin", 6, 30 + sw_l - breathe, 8, 31 + sw_l - breathe)
    f.rect("skin", 23, 30 + sw_r - breathe, 25, 31 + sw_r - breathe)


def _body_side(f: Fig, look: dict, col: int, bob: int) -> None:
    """Facing left."""
    top = TORSO_TOP + bob
    stride = {STEP_A: 3, RUN_A: 4, STEP_B: -3, RUN_B: -4}.get(col, 0)
    if look.get("dress"):
        for i, y in enumerate(range(LEG_TOP - 1, BOOT_TOP + 1)):
            f.row("bottom", y, 11 - i // 3, 21 + i // 4)
        f.row("bottom", BOOT_TOP + 1, 8, 23, -1)
        f.rect("boots", 11, BOOT_TOP + 2, 15, FOOT)
        f.rect("boots", 17, BOOT_TOP + 2, 20, FOOT, -1)
    else:
        for leg, sgn, tone in (("back", -1, -1), ("front", 1, 0)):
            sft = stride * sgn
            for y in range(LEG_TOP, BOOT_TOP):
                k = (y - LEG_TOP) / float(BOOT_TOP - LEG_TOP)
                cx = 15.5 - sft * k
                f.rect("bottom", int(round(cx - 3)), y, int(round(cx + 2)), y, tone)
            cx = 15.5 - sft
            if look.get("socks"):
                f.rect("socks", int(round(cx - 3)), BOOT_TOP - 1, int(round(cx + 2)), BOOT_TOP - 1, tone)
            f.rect("boots", int(round(cx - 4)), BOOT_TOP, int(round(cx + 2)), FOOT, tone)
    f.rect("top", 10, top, 21, TORSO_BOT)
    f.row("belt", TORSO_BOT, 10, 21)
    if look.get("pack"):
        f.rect("pack", 20, top, 25, TORSO_BOT - 1)
        f.row("pack", top, 21, 24, 1)
        f.rect("pack", 22, top + 4, 24, top + 6, 1)
    if look.get("badge"):
        f.color(12, top + 3, (*ramp(look["badge"])[3], 255))
    sw = {STEP_A: -2, RUN_A: -3, STEP_B: 2, RUN_B: 3}.get(col, 0)
    for y in range(top + 1, 30):
        k = (y - top) / 8.0
        cx = 16 + sw * k
        f.rect("arm", int(round(cx - 1)), y, int(round(cx + 1)), y)
    cx = 16 + sw
    f.rect("skin", int(round(cx - 1)), 30, int(round(cx + 1)), 31)


def _extras(f: Fig, look: dict, facing: int, col: int) -> None:
    if look.get("stick") and facing != UP:
        x = 27 if facing == DOWN else 7
        for y in range(TORSO_TOP - 2, FOOT + 1):
            f.px("stick", x, y, 1 if y < TORSO_TOP else 0)
    if look.get("parasol") and facing != UP:
        # a small parasol over the near shoulder, beside the head, inside the frame
        hx = 26 if facing == DOWN else 24
        cx = 27 if facing == DOWN else 25
        for y in range(13, 31):
            if not f.part[y, hx] or f.part[y, hx] in ("top", "arm"):
                f.px("handle", hx, y)
        for i, y in enumerate(range(8, 13)):
            w = [1, 3, 4, 4, 4][i]
            for x in range(cx - w, cx + w + 1):
                if 0 <= x < FW and not f.part[y, x]:
                    f.px("parasol", x, y, 1 if i < 2 else (-1 if i == 4 else 0))


def frame(look: dict, facing: int, col: int) -> np.ndarray:
    f = Fig()
    bob = -1 if col in (STEP_A, STEP_B, RUN_A, RUN_B) else 0
    if facing in (DOWN, UP):
        _body_front(f, look, col, facing, bob)
        _head_front(f, look, col, bob, facing == UP)
        _hat(f, look, facing, bob)
    else:
        _body_side(f, look, col, bob)
        _head_side(f, look, col, bob)
        _hat(f, look, facing, bob)
    _extras(f, look, facing, col)
    ramps = {k: ramp(look[k]) for k in ("skin", "hair", "hat", "band", "top", "bottom", "boots")}
    ramps["belt"] = ramp("47301f")
    ramps["strap"] = ramp(look.get("pack", "6b4829"))
    ramps["strap"] = [ramps["strap"][0], ramps["strap"][0], ramps["strap"][1], ramps["strap"][2]]
    ramps["pack"] = ramp(look.get("pack", "6b4829"))
    ramps["socks"] = ramp(look.get("socks", "b3362b"))
    ramps["stick"] = ramp(look.get("stick", "6b4829"))
    ramps["pocket"] = [ramps["top"][0], ramps["top"][1], ramps["top"][1], ramps["top"][2]]
    ramps["patch"] = ramp(look.get("patch", "2c5c37"))
    ramps["arm"] = ramps["top"]
    ramps["parasol"] = ramp(look.get("parasol", "f08aa8"))
    ramps["handle"] = ramp("47301f")
    img = f.render(ramps, {"top", "bottom", "boots", "skin", "hair", "hat", "pack", "arm", "parasol", "socks"})
    if facing == RIGHT:
        img = img[:, ::-1]
    return _with_shadow(img)


def _with_shadow(img: np.ndarray) -> np.ndarray:
    """A soft contact shadow under the boots, under the figure."""
    sh = np.zeros_like(img)
    cx, cy = 15.5, 45.0
    for y in range(42, 48):
        for x in range(FW):
            d = ((x - cx) / 6.5) ** 2 + ((y - cy) / 2.2) ** 2
            if d < 1.0:
                sh[y, x] = (24, 30, 48, 90)
    out = sh.copy()
    m = img[..., 3] > 0
    out[m] = img[m]
    return out


def sheet(look: dict) -> np.ndarray:
    out = np.zeros((FH * 4, FW * COLUMNS, 4), dtype=np.uint8)
    drawn = {STAND, STEP_A, STEP_B, BLINK, RUN_A, RUN_B, TALK, BREATHE}
    for facing in range(4):
        stand = frame(look, facing, STAND)
        for col in range(COLUMNS):
            img = frame(look, facing, col) if col in drawn else stand
            out[facing * FH:(facing + 1) * FH, col * FW:(col + 1) * FW] = img
    return out


PATHS = {"player": "assets/sprites/player.png",
         "traveler_day_hiker": "assets/sprites/npcs/traveler_day_hiker.png",
         "traveler_ranger": "assets/sprites/npcs/traveler_ranger.png",
         "traveler_hotel_guest": "assets/sprites/npcs/traveler_hotel_guest.png"}


def write_all(out_root: str) -> None:
    for who, rel in PATHS.items():
        dst = os.path.join(out_root, rel)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        Image.fromarray(sheet(LOOKS[who]), "RGBA").save(dst)


if __name__ == "__main__":
    write_all(sys.argv[1] if len(sys.argv) > 1 else "/tmp/people32")
