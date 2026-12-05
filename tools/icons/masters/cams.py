"""Cams and nut sets. A cam's size reads two ways, as climbers read a rack:
the sling's colour (Black Diamond's, on the palette) and the head's width,
which steps from 5 px (#0.3) to 12 px (#4), so the two blues and the two
greys still differ by size."""
from masters._px import Canvas

# key -> head width, sling (light, base, dark)
CAMS = {
    "cam_03": (5, ("merced5", "merced4", "merced3")),
    "cam_04": (6, ("granite5", "granite4", "granite3")),
    "cam_05": (7, ("accent1", "accent0", "night1")),
    "cam_075": (8, ("meadow1", "meadow0", "pine3")),
    "cam": (9, ("amber1", "accent2", "amber0")),
    "cam_2": (10, ("oak3", "oak2", "oak1")),
    "cam_3": (11, ("merced2", "merced1", "merced0")),
    "cam_4": (12, ("granite3", "granite2", "granite1")),
}


def cam(width: int, sling: tuple[str, str, str]):
    def paint():
        c = Canvas(12, 12)
        x0 = (12 - width) // 2
        d = (width + 1) // 2
        head = 4 if width < 9 else 5
        # the lobes: two toothed discs either side of the stem
        for side in (0, 1):
            left = x0 if side == 0 else x0 + width - d
            for y in range(head):
                for x in range(d):
                    outer = x == 0 if side == 0 else x == d - 1
                    if y in (0, head - 1) and outer:
                        continue          # round off the corner
                    if y == 0 and x % 2 == 1:
                        continue          # teeth along the top arc
                    if outer and 0 < y < head - 1 and y % 2 == 0 and d > 2:
                        continue          # teeth down the outer edge
                    tone = "granite3"
                    if y <= 1 or (x == 0 and side == 0):
                        tone = "granite4"
                    if y == head - 1 or (x == d - 1 and side == 1):
                        tone = "granite2"
                    c.px(left + x, y, tone)
        # stem rises between the lobes; axle dot on the stem
        c.vline(5, 2, head - 1, "granite1")
        c.vline(6, 2, head - 1, "granite1")
        c.vline(5, head, head + 2, "granite3")
        c.vline(6, head, head + 2, "granite2")
        c.px(5, 1, "granite1")
        c.px(6, 1, "granite1")
        # trigger bar
        c.hline(2, 9, head + 1, "granite4")
        c.hline(5, 6, head + 1, "granite3")
        c.px(9, head + 1, "granite3")
        # the sling: a sewn loop (ring with a hole) in the size's colour
        top = head + 3
        light, base, dark = sling
        c.rect(4, top, 4, 12 - top, base)
        c.vline(4, top, 11, light)
        c.vline(7, top, 11, dark)
        c.hline(4, 7, top, light)
        c.hline(4, 7, 11, dark)
        c.rect(5, top + 1, 2, 12 - top - 2, None)
        return c.done()
    return paint


# nut sets: three nuts on a racking biner, smallest to biggest wedge
NUTS = {
    "nut_small": (2, ["granite4", "accent1", "merced3"]),
    "nut_mid": (3, ["amber1", "accent2", "meadow1"]),
    "nut_big": (4, ["meadow0", "merced2", "accent0"]),
}


def nut_set(size: int, colours: list[str]):
    def paint():
        c = Canvas(12, 12)
        # the biner: an oval loop across the top
        c.hline(2, 9, 0, "granite4")
        c.vline(1, 1, 2, "granite4")
        c.vline(10, 1, 2, "granite2")
        c.hline(2, 9, 3, "granite2")
        c.px(2, 1, "granite5")
        for i, col in enumerate(colours):
            x = 1 + i * 4 if size < 4 else i * 4
            cx = x + 1
            # the wire
            c.vline(cx, 4, 4, "granite3")
            # the wedge, wider at the top, in the nut's anodized colour
            ramp = col.rstrip("0123456789")
            top = 5
            for y in range(size + 2):
                w = size + 1 if y < 2 else size if y < size + 1 else size - 1
                for xx in range(w):
                    tone = col
                    if xx == 0:
                        tone = col  # lit side keeps the base
                    if xx == w - 1 or y == size + 1:
                        tone = _dark(col)
                    c.px(cx - size // 2 + xx, top + y, tone)
            c.px(cx - size // 2, top, _light(col))
        return c.done()
    return paint


def _step(name: str, d: int) -> str:
    from masters._px import P
    ramp = name.rstrip("0123456789")
    step = int(name[len(ramp):])
    n = len(P.RAMPS[ramp])
    return "%s%d" % (ramp, max(0, min(n - 1, step + d)))


def _dark(name: str) -> str:
    return _step(name, -1)


def _light(name: str) -> str:
    return _step(name, 1)


MASTERS = {key: cam(w, s) for key, (w, s) in CAMS.items()}
MASTERS.update({key: nut_set(s, cols) for key, (s, cols) in NUTS.items()})
