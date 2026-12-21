"""The buildings' parts at full size: one art pixel is one game pixel.

The first pass painted on a half-size grid and doubled it. This keeps the
same specs (still written in those cells, so every door, window and lamp
stays where it was) but paints the picture at full size: 1px outlines,
grooves and highlights, smaller shingles, round logs, glazed sashes.

`install()` swaps kit.py's canvas and parts (and the tent painters') for the
ones here; paint.py calls it, so every painter that uses kit draws this way.

Painters may still call cv.put/rect/h_/v_ in cells for one-off details. At
the end those are tidied (`Canvas.finish`): their diagonals become 1px
stairs and their ink lines 1px wide. New detail should use cv.P / cv.R,
which take game pixels.
"""
from __future__ import annotations

import numpy as np

import kit as T

INK = T.INK
ID = T.ID
h2 = T.h2


class _Cells:
    """cv.a and cv.roof as the cell-based painters expect to index them."""

    def __init__(self, arr: np.ndarray):
        self.arr = arr

    @staticmethod
    def _one(k, n):
        if isinstance(k, slice):
            a, b, _ = k.indices(n)
            return slice(a * 2, max(a, b) * 2)
        if isinstance(k, np.ndarray):
            return np.stack([k * 2, k * 2 + 1], 1).ravel()
        k = int(k) + (n if k < 0 else 0)
        return slice(k * 2, k * 2 + 2)

    def any(self) -> bool:
        return bool(self.arr.any())

    def __getitem__(self, key):
        cells = self.arr[0::2, 0::2]
        return cells[key]

    def __setitem__(self, key, val):
        h, w = self.arr.shape[0] // 2, self.arr.shape[1] // 2
        if not isinstance(key, tuple):
            key = (key, slice(None))
        ky, kx = self._one(key[0], h), self._one(key[1], w)
        if isinstance(ky, np.ndarray) and isinstance(kx, np.ndarray):
            self.arr[np.ix_(ky, kx)] = val
        else:
            self.arr[ky, kx] = val


class Canvas:
    """A building. `w` and `h` are in cells, `W` and `H` in game pixels."""

    def __init__(self, w: int, h: int):
        self.w, self.h = w, h
        self.W, self.H = w * 2, h * 2
        self.A = np.zeros((self.H, self.W), np.int32)
        self.G = np.zeros((self.H, self.W, 4), np.uint8)
        self.RF = np.zeros((self.H, self.W), bool)
        self.coarse = np.zeros((self.H, self.W), bool)    # painted in cells
        self.a = _Cells(self.A)
        self.roof = _Cells(self.RF)
        self.smoke = None

    # -------------------------------------------------------- game pixels
    def R(self, x, y, w, h, c) -> None:
        x0, y0, x1, y1 = max(x, 0), max(y, 0), min(x + w, self.W), min(y + h, self.H)
        if x1 > x0 and y1 > y0:
            s = (slice(y0, y1), slice(x0, x1))
            self.A[s] = ID[c]
            self.RF[s] = False
            self.G[s] = 0
            self.coarse[s] = False

    def P(self, x, y, c) -> None:
        self.R(x, y, 1, 1, c)

    def H_(self, x, y, w, c) -> None:
        self.R(x, y, w, 1, c)

    def V_(self, x, y, h, c) -> None:
        self.R(x, y, 1, h, c)

    def Shade(self, x, y, w, h, d) -> None:
        s = (slice(max(y, 0), max(y + h, 0)), slice(max(x, 0), max(x + w, 0)))
        self.A[s] = T._STEP[d][self.A[s]]

    def Light(self, x, y, w, h, mid) -> None:
        for gy, col in ((slice(max(y, 0), max(min(mid, y + h), 0)), T.GLOW[0]),
                        (slice(max(mid, y, 0), max(y + h, 0)), T.GLOW[1])):
            self.G[gy, max(x, 0):max(x + w, 0)] = col

    def Roof(self, x, y, w) -> None:
        if 0 <= y < self.H:
            self.RF[y, max(x, 0):max(x + w, 0)] = True

    # ------------------------------------------------------------- cells
    def rect(self, x, y, w, h, c) -> None:
        self.R(x * 2, y * 2, w * 2, h * 2, c)
        self.coarse[max(y * 2, 0):max((y + h) * 2, 0), max(x * 2, 0):max((x + w) * 2, 0)] = True

    def put(self, x, y, c) -> None:
        self.rect(x, y, 1, 1, c)

    def h_(self, x, y, w, c) -> None:
        self.rect(x, y, w, 1, c)

    def v_(self, x, y, h, c) -> None:
        self.rect(x, y, 1, h, c)

    def box(self, x, y, w, h, c, edge=INK) -> None:
        self.R(x * 2, y * 2, w * 2, h * 2, edge)
        self.R(x * 2 + 1, y * 2 + 1, w * 2 - 2, h * 2 - 2, c)

    def shade(self, x, y, w, h, d) -> None:
        self.Shade(x * 2, y * 2, w * 2, h * 2, d)

    def light(self, x, y, w, h, mid) -> None:
        self.Light(x * 2, y * 2, w * 2, h * 2, mid * 2)

    # ------------------------------------------------------------ finish
    def _smooth(self) -> None:
        """Scale2x over what was painted in cells: 1px stairs on diagonals."""
        c = self.A[0::2, 0::2]
        p = np.pad(c, 1, mode="edge")
        up, dn, lf, rt = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
        out = self.A.copy()
        for (oy, ox, a, b, na, nb) in ((0, 0, up, lf, dn, rt), (0, 1, up, rt, dn, lf),
                                       (1, 0, dn, lf, up, rt), (1, 1, dn, rt, up, lf)):
            m = (a == b) & (a != nb) & (b != na) & self.coarse[oy::2, ox::2]
            out[oy::2, ox::2][m] = a[m]
        self.A[:] = out

    def _thin_ink(self) -> None:
        """An ink line painted in cells is 2px: give one row of it back."""
        ink = ID[INK]
        block = (self.A == ink) & self.coarse
        cell = block[0::2, 0::2] & block[0::2, 1::2] & block[1::2, 0::2] & block[1::2, 1::2]
        c = self.A[0::2, 0::2]
        p = np.pad(c, 1)
        up, dn, lf, rt = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
        dark = T._STEP[-1]
        for y, x in zip(*np.where(cell)):
            if up[y, x] not in (ink, 0) and dn[y, x] != 0:
                self.A[y * 2, x * 2:x * 2 + 2] = dark[up[y, x]]
            elif lf[y, x] not in (ink, 0) and rt[y, x] != 0:
                self.A[y * 2:y * 2 + 2, x * 2] = dark[lf[y, x]]

    def finish(self) -> None:
        self._thin_ink()
        self._smooth()
        m = self.A > 0
        p = np.pad(m, 1)
        n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        self.A[~m & n] = ID[INK]

    outline = finish

    # ---------------------------------------------------------- pictures
    def picture(self, a=None) -> np.ndarray:
        return T._LUT[self.A if a is None else a]

    def glow_picture(self) -> np.ndarray:
        g = self.G.astype(np.int16)
        under = (T._LUT[self.A].astype(np.float32) * T.NIGHT).astype(np.int16)
        lit = g[..., 3] > 0
        g[lit, :3] = np.clip(g[lit, :3] - under[lit, :3], 0, 255)
        p = np.pad(lit, 1)                          # 1px of shade inside the frame
        rim = lit & ~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:])
        g[rim, :3] = g[rim, :3] * 3 // 4
        return g.astype(np.uint8)

    def snow_picture(self) -> np.ndarray:
        """Deep snow on the roof: quiet planes that keep the shingle courses
        as soft shadows, a bright crest and a lip with drips over the eave."""
        a, r = self.A.copy(), self.RF
        ids = np.array([0] + [i for _r, i in T.IDS])
        t = ids[a]
        a[r] = np.where(t[r] <= 0, ID[("snow", 2)], ID[("snow", 3)])
        top = r & ~np.pad(r, ((2, 0), (0, 0)))[:-2]
        a[top] = ID[("snow", 4)]
        low = r & ~np.pad(r, ((0, 3), (0, 0)))[3:]
        a[low] = ID[("snow", 2)]
        lip = r & ~np.pad(r, ((0, 1), (0, 0)))[1:]
        for y, x in zip(*np.where(lip)):
            a[y, x] = ID[("snow", 1)]
            d = (0, 0, 0, 1, 2, 3, 3, 2, 1, 0, 0, 0, 0, 1, 1, 0, 0)[x % 17]
            for k in range(1, d + 1):
                if y + k < self.H and a[y + k, x] > 0:
                    a[y + k, x] = ID[("snow", 1 if k == d else 2)]
        return self.picture(a)


# ================================================================== roofs
def _course(cv, ramp, x0, x1, y, eave_y, seed, course=6, tile=8):
    """One game-pixel row of shingles from x0 to x1."""
    up = eave_y - y
    row, r = divmod(up, course)
    off = (row % 2) * (tile // 2) + (row * 5 + seed) % 3
    top = len(T.RAMPS[ramp]) - 1
    for x in range(x0, x1 + 1):
        col, cx = divmod(x + off, tile)
        n = h2(col, row, seed)
        c = 2 - (n < 0.14) + (n > 0.86)
        if r == 0:
            c = 1                                   # under the course above
        elif r == 1:
            c = c + 1                               # the lit butt edge
        elif r == course - 1:
            c = c - 1 if cx > tile - 4 else c
        if cx == 0 and r:
            c = 1
        elif cx == 1 and r > 1:
            c = c + 1 if n > 0.5 else c
        cv.P(x, y, (ramp, max(0, min(c, top))))


def shingle(ramp, x, up, seed, course=4, tile=6):
    """For painters that still lay shingles cell by cell."""
    row, r = divmod(up, course)
    col, cx = divmod(x + (row % 2) * (tile // 2), tile)
    c = 1 if r == 0 or cx == 0 else 3 if r == 1 else 2
    return ramp, c


def roof(cv, x0, x1, ridge, eave, ramp, seed, slope=3, plain=False):
    X0, X1, top, bot = x0 * 2, x1 * 2 + 1, ridge * 2, eave * 2 + 1
    for y in range(top, bot + 1):
        inset = (bot - y) // slope
        a, b = X0 + inset, X1 - inset
        if plain:                                   # standing-seam metal
            cv.H_(a, y, b - a + 1, (ramp, 2))
            for x in range(a + (-(a - X0) % 10), b, 10):
                cv.P(x, y, (ramp, 4))
                cv.P(x + 1, y, (ramp, 3))
                cv.P(x + 2, y, (ramp, 1))
        else:
            _course(cv, ramp, a, b, y, bot, seed)
        cv.H_(a, y, 2, (ramp, 3))
        cv.H_(b - 3, y, 4, (ramp, 1))
    a, b = X0 + (bot - top) // slope, X1 - (bot - top) // slope
    for dy, c in enumerate((4, 4, 3, 1)):           # the ridge cap
        cv.H_(a, top + dy, b - a + 1, (ramp, c))
    for x in range(a + 6, b - 2, 9):
        cv.V_(x, top, 3, (ramp, 2))
    for y in range(top, bot + 1):
        inset = (bot - y) // slope
        cv.Roof(X0 + inset, y, X1 - inset - (X0 + inset) + 1)


def canvas_roof(cv, x0, x1, ridge, eave, ramp="canvas", inset=6, panel=9, bow=True):
    X0, X1, top, bot = x0 * 2, x1 * 2 + 1, ridge * 2, eave * 2 + 1
    mid, n, pw, ins = (X0 + X1) / 2, bot - top, panel * 2, inset * 2
    for y in range(top, bot + 1):
        t = (y - top) / max(1, n)
        cut = round(ins * (1 - (t ** 0.75 if bow else t)))
        a, b = X0 + cut, X1 - cut
        fan = (ins / max(1, mid - X0 - ins)) * (1 - t)
        for x in range(a, b + 1):
            u = (x - mid) * (1 + fan) if bow else x - mid
            k = int(round(u + (X1 - X0) * 2)) % pw
            c = 3
            if k == 0:
                c = 1                               # the seam
            elif k <= 2:
                c = 4
            elif k >= pw - 3 and t > 0.28:
                c = 2                               # the fold by the next seam
            elif k >= pw - 6 and t > 0.7:
                c = 2
            elif k <= 5 and t < 0.55:
                c = 4
            if k == pw - 1:
                c = 4                               # stitching
                if y % 4 < 2:
                    c = 2
            if x - a < 8:
                c = 4 if x - a < 4 else 3
            elif b - x < 10:
                c = 2 if b - x < 8 else 3
            cv.P(x, y, (ramp, c))
        cv.P(b, y, (ramp, 1))
        cv.Roof(a, y, b - a + 1)
    a, b = X0 + ins, X1 - ins
    for dy, c in enumerate((4, 4, 4, 3, 2)):
        cv.H_(a + (dy > 3), top + dy, b - a + 1 - 2 * (dy > 3), (ramp, c))


def canvas_wall(cv, x, y, w, h, ramp="canvas", panel=9):
    X, Y, W, H, pw = x * 2, y * 2, w * 2, h * 2, panel * 2
    for i in range(W):
        k = i % pw
        c = 1 if k == 0 else 4 if k <= 2 else 3
        cv.V_(X + i, Y, H, (ramp, c))
        if k >= pw - 3:
            cv.V_(X + i, Y + H // 2 + (pw - 1 - k) * 3, H - H // 2 - (pw - 1 - k) * 3, (ramp, 2))
    cv.Shade(X, Y, W, 4, -1)
    cv.Shade(X, Y + 4, W, 2, -1)
    cv.Shade(X + W - 6, Y, 6, H, -1)
    cv.H_(X, Y + H - 2, W, (ramp, 2))
    cv.H_(X, Y + H - 1, W, (ramp, 1))
    for i in range(X + 5, X + W - 3, pw // 2):      # lacing eyelets
        cv.P(i, Y + H - 4, ("iron", 2))


def moss(cv, spots, x0, x1, y0, y1, seed):
    for i in range(spots):
        cx = (x0 + int(h2(i, 1, seed) * (x1 - x0))) * 2
        cy = (y0 + int(h2(i, 2, seed) * (y1 - y0))) * 2
        cy -= cy % 6
        w = 7 + int(h2(i, 3, seed) * 8)
        for dy, (lo, n, c) in enumerate([(3, w - 7, 3), (1, w - 2, 2), (0, w, 2), (1, w - 1, 1), (3, w - 5, 1)]):
            for x in range(cx + lo, cx + lo + n):
                if 0 <= x < cv.W and cy + dy < cv.H and cv.RF[cy + dy, x]:
                    lit = 3 if dy < 3 and h2(x, dy, seed) > 0.86 else c
                    cv.P(x, cy + dy, ("leaf", lit))
                    cv.RF[cy + dy, x] = True


def eave_trim(cv, x0, x1, y, trim, rafters=True):
    X, W, Y = x0 * 2, (x1 - x0 + 1) * 2, y * 2
    cv.H_(X, Y, W, (trim, 4 if len(T.RAMPS[trim]) > 4 else 3))
    cv.R(X, Y + 1, W, 2, (trim, 2))
    cv.H_(X, Y + 3, W, INK)
    if rafters:
        for x in range(X + 8, X + W - 8, 12):
            cv.R(x, Y + 3, 5, 5, INK)
            cv.R(x + 1, Y + 3, 3, 4, (trim, 2))
            cv.V_(x + 1, Y + 3, 4, (trim, 3))
            cv.H_(x + 1, Y + 3, 3, (trim, 1))


def chimney(cv, cx, top, bottom, w=10, ramp="stone", seed=0):
    x = cx - w // 2
    cv.smoke = (cx, top)
    X, Y, W, H = x * 2, (top + 3) * 2, w * 2, (bottom - top - 2) * 2
    cv.R(X - 1, Y, W + 2, H, INK)
    _masonry(cv, X, Y, W, H, seed, ramp, course=6, light=1)
    cv.Shade(X + W - 5, Y, 5, H, -1)
    T2 = len(T.RAMPS[ramp]) - 1
    cy = top * 2
    cv.R(X - 5, cy, W + 10, 9, INK)
    cv.R(X - 4, cy + 1, W + 8, 2, (ramp, T2))
    cv.R(X - 4, cy + 3, W + 8, 3, (ramp, T2 - 2))
    cv.H_(X - 4, cy + 6, W + 8, (ramp, 1))
    cv.R(X + 4, cy - 2, W - 8, 3, INK)              # the flue pot
    cv.H_(X + 5, cy - 1, W - 10, ("iron", 2))
    for y in range(Y + 2, (bottom + 1) * 2):
        for k in range(5):
            xx = X + W + 1 + k
            if xx < cv.W and y < cv.H and cv.RF[y, xx]:
                cv.Shade(xx, y, 1, 1, -1)


def stovepipe(cv, cx, top, bottom):
    cv.smoke = (cx, top)
    X, Y, B = cx * 2, top * 2, (bottom + 1) * 2
    cv.R(X - 4, Y + 4, 10, B - Y - 4, INK)
    for i, c in enumerate((2, 3, 3, 2, 2, 1, 1, 0)):
        cv.V_(X - 3 + i, Y + 4, B - Y - 4, ("iron", c))
    for y in range(Y + 10, B - 4, 8):
        cv.H_(X - 3, y, 8, ("iron", 1))
    cv.R(X - 6, Y, 14, 6, INK)
    cv.H_(X - 5, Y + 1, 12, ("iron", 3))
    cv.R(X - 5, Y + 2, 12, 2, ("iron", 2))


def gable(cv, cx, base, height, roof_ramp, wall, trim, seed, window=True, run=1, lit=False):
    top = base - height + 1
    X, Y0, H = cx * 2 + 1, top * 2, height * 2
    for i in range(H):
        y = Y0 + i
        half = i * run + run + 1
        if y >= cv.H:
            break
        # shingled verge, ink, bargeboard, ink, wall
        for s in (-1, 1):
            for x in range(half - 6, half + 1):
                if x >= 0:
                    _v = (roof_ramp, 1 if (y % 6 == 0) else 3 if s < 0 else 2)
                    cv.P(X + s * x, y, _v)
            cv.P(X + s * half, y, (roof_ramp, 4 if s < 0 else 1))
        inner = half - 6
        if inner >= 0:
            cv.H_(X - inner, y, inner * 2 + 1, INK)
        if inner >= 1:
            cv.H_(X - inner + 1, y, inner * 2 - 1, (trim, 3 if len(T.RAMPS[trim]) > 4 else 2))
            cv.H_(X, y, inner, (trim, 2))
        core = inner - 3 - max(1, run)
        if core + 3 >= 0:
            c3 = inner - 5 * max(1, run) // 2 - 2
            if c3 >= 0:
                cv.H_(X - c3 - 1, y, c3 * 2 + 3, INK)
                for x in range(X - c3, X + c3 + 1):
                    k = (x - X) % 8
                    cv.P(x, y, (wall, 1 if k == 0 else 3 if k == 1 else 2))
        cv.Roof(X - half, y, half * 2 + 1)
    for i in range(6, H):                           # its shadow on the roof
        y = Y0 + i
        x = X + i * run + run + 2
        for k in range(5):
            if 0 <= x + k < cv.W and y < cv.H and cv.RF[y, x + k]:
                cv.Shade(x + k, y, 1, 1, -1)
    if window and height * run >= 14:
        wy = base - 7 if run == 1 else base - max(8, height // 2 + 3)
        pane(cv, cx - 3, wy, 7, 6, trim, lit)


# ================================================================== walls
def boards(cv, x, y, w, h, ramp, seed, plank=5):
    X, Y, W, H, pw = x * 2, y * 2, w * 2, h * 2, plank * 2 - 1
    for p in range(W // pw + 1):
        px = X + p * pw
        pwid = min(pw, X + W - px)
        if pwid <= 0:
            break
        n = h2(p, 7, seed)
        base = 3 if n > 0.88 else 1 if n > 0.76 and ramp != "cream" else 2
        if ramp == "cream":
            base = 3 if n > 0.6 else 2
        cv.R(px, Y, pwid, H, (ramp, base))
        cv.V_(px, Y, H, (ramp, 0 if ramp != "cream" else 1))
        if pwid > 2:
            cv.V_(px + 1, Y, H, (ramp, min(base + 1, 4)))
        for k in range(H // 14):                    # grain
            gy = Y + 3 + int(h2(p, 20 + k, seed) * max(1, H - 12))
            gx = px + 3 + int(h2(p, 40 + k, seed) * max(1, pw - 5))
            if gx < px + pwid:
                cv.V_(gx, gy, 3 + int(h2(p, k, seed + 2) * 5), (ramp, max(0, base - 1)))
        if h2(p, 11, seed) < 0.3 and pwid > 6 and H > 14:
            ky = Y + 6 + int(h2(p, 12, seed) * (H - 12))
            cv.R(px + 3, ky, 3, 2, (ramp, max(0, base - 1)))
            cv.P(px + 4, ky, (ramp, 0 if ramp != "cream" else 1))
        cv.P(px + pwid // 2, Y + H - 4, (ramp, 0 if ramp != "cream" else 1))   # nail


def logs(cv, x, y, w, h, ramp, seed):
    X, Y, W, H, d = x * 2, y * 2, w * 2, h * 2, 9
    tones = (0, 1, 1, 2, 2, 2, 3, 3, 2)             # foot to crown
    for j in range(H):
        cv.H_(X, Y + H - 1 - j, W, (ramp, tones[j % d]))
    for j in range(H // d + 1):
        for i in range(W // 22):
            yy = Y + H - 1 - j * d - 5 + int(h2(i, j, seed + 1) * 3)
            if h2(i, j, seed) < 0.6 and yy > Y:
                lx = X + 10 + int(h2(i, j, seed + 3) * (W - 30))
                ln = 4 + int(h2(i, j, seed + 4) * 7)
                cv.H_(lx, yy, ln, (ramp, 1))
                cv.H_(lx + 1, yy - 1, ln - 2, (ramp, 3))
    for j in range(H // d + 1):                     # sawn ends at the corners
        by = Y + H - d - j * d
        if by < Y - 2:
            break
        for ex in (X, X + W - 8):
            cv.R(ex + 1, by, 6, 9, INK)
            cv.R(ex, by + 1, 8, 7, INK)
            cv.R(ex + 1, by + 2, 6, 5, (ramp, 3))
            cv.R(ex + 2, by + 1, 4, 7, (ramp, 3))
            cv.R(ex + 2, by + 2, 4, 5, (ramp, 4))
            cv.R(ex + 3, by + 3, 2, 3, (ramp, 2))
            cv.P(ex + 3, by + 4, (ramp, 4))


def _masonry(cv, X, Y, W, H, seed, ramp="stone", course=9, light=0, grain=(8, 9)):
    """Fitted blocks, 1px joints, each lit along its top and left."""
    top = len(T.RAMPS[ramp]) - 1
    cv.R(X, Y, W, H, (ramp, 1))
    yy, j = Y, 0
    while yy < Y + H:
        rh = min(course, Y + H - yy)
        if Y + H - yy - rh < 3:
            rh = Y + H - yy
        xx = X - int(h2(j, 3, seed) * 7)
        i = 0
        while xx < X + W:
            bw = grain[0] + int(h2(i, j, seed) * grain[1])
            n = h2(i, j, seed + 5)
            c = 3 + (light if n > 0.45 else 0) - (1 if n < 0.2 else 0)
            x0, x1 = max(xx, X), min(xx + bw - 1, X + W)
            if x1 - x0 > 1 and rh > 2:
                cv.R(x0, yy, x1 - x0, rh - 1, (ramp, min(c, top)))
                cv.H_(x0 + 1, yy, x1 - x0 - 2, (ramp, min(c + 1, top)))
                cv.V_(x0, yy + 1, rh - 3, (ramp, min(c + 1, top)))
                cv.H_(x0 + 1, yy + rh - 2, x1 - x0 - 1, (ramp, c - 1))
                for px, py in ((x0, yy), (x1 - 1, yy), (x0, yy + rh - 2), (x1 - 1, yy + rh - 2)):
                    cv.P(px, py, (ramp, 2))
                if h2(i, j, seed + 9) < 0.45 and x1 - x0 > 5 and rh > 5:
                    fx = x0 + 2 + int(h2(i, j, seed + 11) * (x1 - x0 - 5))
                    cv.H_(fx, yy + 2 + int(h2(i, j, seed + 13) * (rh - 5)), 2, (ramp, c - 1))
            xx += bw
            i += 1
        yy += rh
        j += 1


def stones(cv, x, y, w, h, seed, rows=5, light=0, ramp="stone"):
    _masonry(cv, x * 2, y * 2, w * 2, h * 2, seed, ramp, course=max(6, rows * 2 - 1), light=light)


def clapboard(cv, x, y, w, h, ramp="cream"):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    for j in range(H):
        cv.H_(X, Y + j, W, (ramp, (4, 3, 3, 3, 2, 1)[j % 6]))
    for j in range(H // 6):                         # where the boards butt
        for i in range(W // 46 + 1):
            jx = X + int(h2(i, j, 5) * 46) + i * 46
            if jx < X + W:
                cv.V_(jx, Y + j * 6 + 1, 4, (ramp, 2))


def plaster(cv, x, y, w, h, seed):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    cv.R(X, Y, W, H, ("stucco", 3))
    for i in range(W * H // 90):
        px, py = X + int(h2(i, 1, seed) * (W - 4)), Y + 1 + int(h2(i, 2, seed) * (H - 3))
        cv.H_(px, py, 2 + i % 2, ("stucco", 2 if i % 3 else 4))
    cv.R(X, Y + H - 3, W, 3, ("stucco", 2))


def foundation(cv, x, y, w, h, seed, tufts=True):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    _masonry(cv, X, Y, W, H, seed + 77, course=max(H // 2, 7) if H > 9 else H, light=1)
    cv.H_(X, Y, W, ("stone", 4))
    if tufts:
        for i in range(W // 13):
            if h2(i, 5, seed) < 0.6:
                gx = X + i * 13 + int(h2(i, 6, seed) * 8)
                if gx + 8 > X + W:
                    continue
                for dx, ht, c in ((0, 2, 1), (1, 4, 2), (2, 3, 1), (3, 6, 2), (4, 3, 1), (5, 5, 3), (6, 2, 1), (7, 3, 2)):
                    cv.V_(gx + dx, Y + H - ht, ht, ("leaf", c))


def corner_posts(cv, x, y, w, h, trim):
    for px in (x * 2, (x + w) * 2 - 6):
        cv.R(px, y * 2, 6, h * 2, (trim, 3))
        cv.V_(px, y * 2, h * 2, (trim, 4 if len(T.RAMPS[trim]) > 4 else 3))
        cv.R(px + 4, y * 2, 2, h * 2, (trim, 1))
        cv.V_(px - 1, y * 2, h * 2, INK)


# =============================================================== openings
def pane(cv, x, y, w, h, trim, lit, curtain=None):
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    hi = len(T.RAMPS[trim]) - 1
    cv.R(X - 1, Y - 1, W + 2, H + 2, INK)
    cv.R(X, Y, W, H, (trim, min(3, hi)))
    cv.H_(X, Y, W, (trim, hi))
    cv.V_(X + W - 1, Y, H, (trim, 1))
    cv.H_(X, Y + H - 1, W, (trim, 1))
    gx, gy, gw, gh = X + 2, Y + 2, W - 4, H - 4
    cv.R(gx, gy, gw, gh, ("glass", 1))
    for j in range(gh):
        for i in range(gw):
            s = i + j * 1
            c = 2 if j < gh // 2 else 1
            if s % (gw + gh) in range(4, 7) or s % (gw + gh) == 9:
                c += 1
            if j == 0 or i == 0:
                c -= 1                              # the frame's shadow
            cv.P(gx + i, gy + j, ("glass", c))
    if curtain and gh > 7:
        for side, x0 in ((1, gx), (-1, gx + gw - 1)):
            for j in range(gh):
                wide = 4 if j < gh // 2 else 2 if j == gh // 2 else 3
                for i in range(wide):
                    cv.P(x0 + side * i, gy + j, (curtain, 3 if i == 1 else 2 if i < wide - 1 else 1))
        for i in range(gw):
            cv.V_(gx + i, gy, 2 + (i % 4 < 2), (curtain, 3 if i % 4 < 2 else 2))
    if lit:
        cv.Light(gx, gy, gw, gh, gy + (gh + 1) // 2)
    mid = gx + gw // 2 - 1
    if gw >= 8:
        cv.V_(mid, gy, gh, (trim, min(3, hi)))
        cv.V_(mid + 1, gy, gh, (trim, 1))
    if gh >= 8:
        cv.H_(gx, gy + gh // 2 - 1, gw, (trim, min(3, hi)))
        cv.H_(gx, gy + gh // 2, gw, (trim, 1))


def window(cv, cx, y, h, trim, lit, seed, w=9, curtain=None, box=False, shutter=None):
    x = cx - w // 2
    if shutter:
        for sx in (x - 4, x + w + 1):
            X, Y = sx * 2, y * 2
            cv.R(X - 1, Y - 1, 8, h * 2 + 2, INK)
            cv.R(X, Y, 6, h * 2, (shutter, 2))
            cv.V_(X, Y, h * 2, (shutter, 3))
            for j in range(3, h * 2 - 3, 3):
                cv.H_(X + 1, Y + j, 4, (shutter, 1))
    pane(cv, x, y, w, h, trim, lit, curtain)
    X, Y, W = (x - 1) * 2, (y + h) * 2, (w + 2) * 2   # the sill
    hi = len(T.RAMPS[trim]) - 1
    cv.R(X - 1, Y, W + 2, 5, INK)
    cv.H_(X, Y, W, (trim, hi))
    cv.R(X, Y + 1, W, 2, (trim, min(2, hi)))
    cv.H_(X, Y + 3, W, (trim, 1))
    if box:
        flower_box(cv, x - 1, y + h - 1, w + 2, seed)


def flower_box(cv, x, y, w, seed):
    a = T.BLOOMS[int(h2(x, 1, seed) * 5) % 5]
    b = T.BLOOMS[int(h2(x, 2, seed) * 5) % 5]
    X, Y, W = x * 2, y * 2, w * 2
    for i in range(W):
        ht = 3 + int(h2(i // 2, 3, seed) * 3)
        cv.V_(X + i, Y + 4 - ht, ht, ("leaf", 2 if (i // 2) % 2 else 1))
    for k, i in enumerate(range(2, W - 3, 5)):
        c = a if k % 3 else b
        fy = Y - 1 + (k % 2) * 2
        cv.R(X + i, fy, 3, 3, c)
        cv.P(X + i + 1, fy + 1, ("gold", 3))
        cv.P(X + i, fy, (c[0], min(c[1] + 1, len(T.RAMPS[c[0]]) - 1)))
    cv.R(X - 2, Y + 4, W + 4, 8, INK)
    cv.H_(X - 1, Y + 5, W + 2, ("honey", 4))
    cv.R(X - 1, Y + 6, W + 2, 3, ("honey", 2))
    cv.R(X - 1, Y + 9, W + 2, 2, ("honey", 1))


def door(cv, cx, bottom, h, color, trim, w=9, glass=True, lit=True, double=False):
    if double:
        w = max(w, 13)
    x, y = cx - w // 2, bottom - h + 1
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    hi = len(T.RAMPS[trim]) - 1
    chi = len(T.RAMPS[color]) - 1
    cv.R(X - 5, Y - 5, W + 10, H + 5, INK)
    cv.R(X - 4, Y - 4, W + 8, H + 4, (trim, min(3, hi)))
    cv.V_(X - 4, Y - 4, H + 4, (trim, hi))
    cv.R(X + W + 2, Y - 4, 2, H + 4, (trim, 1))
    cv.R(X - 6, Y - 7, W + 12, 3, (trim, hi))          # the lintel
    cv.H_(X - 6, Y - 5, W + 12, (trim, 2))
    cv.H_(X - 6, Y - 8, W + 12, INK)
    cv.R(X, Y, W, H, INK)
    leaves = [(X, W // 2), (X + W // 2 + 1, W // 2 - 1)] if double else [(X, W)]
    for lx, lw in leaves:
        cv.R(lx, Y, lw, H, (color, 2))
        cv.V_(lx, Y, H, (color, min(3, chi)))
        cv.V_(lx + lw - 1, Y, H, (color, 1))
        cv.H_(lx, Y, lw, (color, 1))
        g = max(8, H // 3)
        gx, gw = lx + 3, lw - 6
        if glass and gw > 2:
            cv.R(gx - 1, Y + 3, gw + 2, g + 2, INK)
            cv.R(gx, Y + 4, gw, g, ("glass", 1))
            cv.R(gx, Y + 4, gw, g // 2, ("glass", 2))
            for k in range(min(gw, g) - 2):
                cv.P(gx + k, Y + 4 + min(gw, g) - 3 - k, ("glass", 3))
            cv.P(gx, Y + 4, ("glass", 4))
            if lit:
                cv.Light(gx, Y + 4, gw, g, Y + 4 + g // 3)
            if gw > 7:
                cv.V_(gx + gw // 2, Y + 4, g, (color, 2))
        elif gw > 2:
            _panel(cv, gx - 1, Y + 3, gw + 2, g + 2, color)
        py = Y + g + 8
        ph = Y + H - 3 - py
        if ph >= 4 and gw > 2:
            _panel(cv, gx - 1, py, gw + 2, ph, color)
    kx = X + W - 4 if not double else X + W // 2 - 4
    for k in (kx, X + W // 2 + 3) if double else (kx,):
        cv.R(k, Y + H // 2 + 2, 2, 2, ("gold", 2))
        cv.P(k, Y + H // 2 + 2, ("gold", 3))
    if not double:
        for hy in (Y + 4, Y + H - 7):
            cv.R(X + 1, hy, 2, 3, ("iron", 2))


def _panel(cv, x, y, w, h, color):
    """A sunk door panel: shadow at its top and left, light at its foot."""
    cv.R(x, y, w, h, (color, 1))
    cv.R(x + 1, y + 1, w - 2, h - 2, (color, 2))
    cv.H_(x + 1, y + h - 1, w - 1, (color, min(3, len(T.RAMPS[color]) - 1)))
    cv.V_(x + w - 1, y + 1, h - 1, (color, min(3, len(T.RAMPS[color]) - 1)))


def lantern(cv, cx, y):
    X, Y = cx * 2, y * 2
    cv.R(X, Y - 2, 2, 3, INK)
    cv.R(X - 3, Y, 8, 2, INK)
    cv.H_(X - 2, Y + 1, 6, ("iron", 3))
    cv.R(X - 4, Y + 2, 10, 10, INK)
    cv.R(X - 3, Y + 3, 8, 8, ("gold", 2))
    cv.R(X - 2, Y + 3, 5, 6, ("gold", 3))
    cv.V_(X + 1, Y + 3, 8, ("iron", 1))
    cv.H_(X - 3, Y + 11, 8, ("iron", 2))
    cv.R(X - 1, Y + 12, 4, 2, INK)
    cv.Light(X - 3, Y + 3, 8, 8, Y + 8)


def steps(cv, cx, y, bottom, w=15, ramp="stone"):
    hi, lo = (5, 3) if ramp == "stone" else (4, 2)
    for i, yy in enumerate(range(y, bottom + 1, 2)):
        ww = (w + i * 2) * 2
        X, Y = cx * 2 - ww // 2, yy * 2
        hgt = min(4, (bottom + 1 - yy) * 2)
        cv.R(X - 1, Y, ww + 2, hgt, INK)
        cv.H_(X, Y, ww, (ramp, hi))
        if hgt > 2:
            cv.H_(X, Y + 1, ww, (ramp, hi - 1))
            cv.R(X, Y + 2, ww, hgt - 2, (ramp, lo))
            for jx in range(X + 9 + i * 5, X + ww - 4, 17):
                cv.V_(jx, Y, hgt, (ramp, lo - 1))


# ================================================================= porch
def post(cv, x, y, h, trim, brace=True):
    X, Y, H = x * 2, y * 2, h * 2
    hi = len(T.RAMPS[trim]) - 1
    cv.R(X - 3, Y, 8, H, INK)
    for i, c in enumerate((hi, hi, 3, 3, 2, 1)):
        cv.V_(X - 2 + i, Y, H, (trim, min(c, hi)))
    for dy, ht in ((0, 3), (H - 5, 5)):             # capital and foot
        cv.R(X - 4, Y + dy, 10, ht, INK)
        cv.R(X - 3, Y + dy + (dy > 0), 8, ht - 1, (trim, min(3, hi)))
    if brace:
        for s in (-1, 1):
            for k in range(8):
                xx = (X - 10 + k) if s < 0 else (X + 11 - k)
                cv.R(xx, Y + 3 + k, 1, 3, (trim, min(3 if s < 0 else 2, hi)))
                cv.P(xx, Y + 6 + k, INK)


def rail(cv, x0, x1, y, h, trim):
    if x1 < x0:
        return
    X, W, Y, H = x0 * 2, (x1 - x0 + 1) * 2, y * 2, h * 2
    hi = len(T.RAMPS[trim]) - 1
    cv.Shade(X, Y + 4, W, H - 4, -2 if trim == "cream" else -1)
    for x in range(X + 2, X + W - 3, 6):            # balusters
        cv.V_(x, Y + 3, H - 5, (trim, min(3, hi)))
        cv.V_(x + 1, Y + 3, H - 5, (trim, min(2, hi)))
        cv.V_(x + 2, Y + 3, H - 5, INK)
    cv.H_(X, Y - 1, W, INK)
    cv.H_(X, Y, W, (trim, hi))
    cv.H_(X, Y + 1, W, (trim, min(3, hi)))
    cv.H_(X, Y + 2, W, (trim, 1))
    cv.H_(X, Y + H - 2, W, (trim, min(3, hi)))
    cv.H_(X, Y + H - 1, W, (trim, 1))


def deck(cv, x, y, w, trim):
    X, Y, W = x * 2, y * 2, w * 2
    hi = len(T.RAMPS[trim]) - 1
    cv.H_(X, Y - 1, W, INK)
    cv.H_(X, Y, W, (trim, hi))
    cv.R(X, Y + 1, W, 2, (trim, min(3, hi)))
    cv.R(X, Y + 3, W, 2, (trim, min(2, hi)))
    cv.H_(X, Y + 5, W, INK)
    for i in range(X + 9, X + W, 13):
        cv.V_(i, Y, 5, (trim, 1))
        cv.P(i + 2, Y + 3, (trim, 1))


def awning(cv, x, y, w, h, a, b="cream", band=5):
    X, Y, W, H, bw = x * 2, y * 2, w * 2, h * 2, band * 2
    cv.R(X - 1, Y - 1, W + 2, H - 2, INK)
    for i in range(W):
        r = a if (i // bw) % 2 == 0 else b
        hi = len(T.RAMPS[r]) - 1
        k = i % bw
        foot = H - 1 + min(3, min(k, bw - 1 - k))    # the scalloped hem
        for j in range(foot):
            c = hi if j < 2 else hi - 1 if j < H - 5 else hi - 2
            if k >= bw - 2:
                c -= 1
            cv.P(X + i, Y + j, (r, max(0, c)))
        cv.P(X + i, Y + foot, INK)
        cv.P(X + i, Y + H - 4, (r, max(0, hi - 3)))


# ============================================================== lettering
def _bold(rows):
    """A 4x5 cell glyph at full size, its diagonals cut to 1px stairs."""
    a = np.array([[c == "#" for c in r] for r in rows])
    p = np.pad(a, 1)
    up, dn, lf, rt = p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]
    out = np.zeros((a.shape[0] * 2, a.shape[1] * 2), bool)
    for oy, ox, s, t, ns, nt in ((0, 0, up, lf, dn, rt), (0, 1, up, rt, dn, lf),
                                 (1, 0, dn, lf, up, rt), (1, 1, dn, rt, up, lf)):
        out[oy::2, ox::2] = np.where((s == t) & (s != nt) & (t != ns), s, a)
    if a[:, 0].all() and a.shape[1] > 2:            # a straight stem keeps square
        out[:, :2] = True                           # corners: D is not O
    return out


def letters(cv, x, y, text, c, narrow=False):
    for g in T.glyphs(text, narrow):
        m = _bold(g)
        for j, i in zip(*np.where(m)):
            cv.P(x * 2 + int(i), y * 2 + int(j), c)
        x += len(g[0]) + 1


def sign(cv, cx, bottom, text, ramp="bark", ink=("cream", 4), room=None):
    lines = text.split("\n")
    room = room or cv.w - 4
    narrow = max(T.text_width(t) for t in lines) + 6 > room
    tw = max(T.text_width(t, narrow) for t in lines)
    w = max(min(tw + 8, room), min(cv.w - 2, tw + 4))
    if (w - T.text_width(lines[0], narrow)) % 2:
        w += 1 if w < room else -1
    h = 6 * len(lines) + 5
    x, y = cx - w // 2, bottom - h + 1
    X, Y, W, H = x * 2, y * 2, w * 2, h * 2
    cv.R(X, Y, W, H, INK)
    cv.R(X + 1, Y + 1, W - 2, H - 2, ("honey", 3))
    cv.R(X + 3, Y + 3, W - 5, H - 5, ("honey", 1))
    cv.R(X + 4, Y + 4, W - 8, H - 8, (ramp, 2))
    for j in range(Y + 9, Y + H - 6, 7):            # the grain of the board
        for i in range(X + 6, X + W - 12, 19):
            cv.H_(i + (j * 5) % 11, j, 6, (ramp, 1))
    for px in (X + 2, X + W - 4):
        for py in (Y + 2, Y + H - 4):
            cv.R(px, py, 2, 2, ("iron", 1))
    for i, t in enumerate(lines):
        tx, ty = x + (w - T.text_width(t, narrow)) // 2, y + 3 + i * 6
        for g in T.glyphs(t, narrow):               # carved: a shadow first
            for j, k in zip(*np.where(_bold(g))):
                cv.P(tx * 2 + int(k) + 1, ty * 2 + int(j) + 1, INK)
            tx += len(g[0]) + 1
        letters(cv, x + (w - T.text_width(t, narrow)) // 2, ty, t, ink, narrow)
    return y


# ================================================================== goods
def barrel(cv, x, bottom):
    X, B = x * 2, bottom * 2 + 1
    for j in range(18):
        bulge = 0 if j in (0, 1, 16, 17) else 1 if j < 4 or j > 13 else 2
        y = B - 17 + j
        cv.H_(X + 2 - bulge, y, 12 + 2 * bulge, INK)
        for i in range(10 + 2 * bulge):
            c = 3 if i < 3 else 1 if i > 6 + bulge else 2
            if i % 4 == 3:
                c -= 1
            cv.P(X + 3 - bulge + i, y, ("honey", max(0, c)))
    for y in (B - 13, B - 4):
        cv.H_(X + 2, y, 12, ("iron", 3))
        cv.H_(X + 2, y + 1, 12, ("iron", 1))
    cv.R(X + 3, B - 18, 10, 2, INK)
    cv.H_(X + 4, B - 17, 8, ("honey", 1))


def crate(cv, x, bottom, fill="crimson"):
    """A slatted crate heaped with apples or whatever `fill` colours."""
    X, B = x * 2, bottom * 2 + 1
    hi = len(T.RAMPS[fill]) - 1
    for k, (dx, dy) in enumerate(((2, 0), (7, -1), (12, 0), (4, 3), (10, 3))):
        fx, fy = X + dx, B - 13 + dy
        cv.R(fx, fy - 1, 6, 7, INK)
        cv.R(fx + 1, fy, 4, 5, (fill, min(2, hi)))
        cv.P(fx + 2, fy + 1, (fill, hi))
    cv.R(X, B - 8, 20, 9, INK)
    cv.R(X + 1, B - 7, 18, 7, ("honey", 2))
    cv.H_(X + 1, B - 7, 18, ("honey", 4))
    cv.H_(X + 1, B - 4, 18, ("honey", 0))
    cv.H_(X + 1, B - 3, 18, ("honey", 3))
    for xx in (X + 2, X + 16):
        cv.V_(xx, B - 7, 7, ("honey", 1))


# ============================================================== installing
_PARTS = ("Canvas", "shingle", "roof", "canvas_roof", "canvas_wall", "moss", "eave_trim", "chimney", "stovepipe",
          "gable", "boards", "logs", "stones", "clapboard", "plaster", "foundation", "corner_posts", "pane", "window",
          "flower_box", "door", "lantern", "steps", "post", "rail", "deck", "awning", "letters", "sign", "barrel",
          "crate")


def install() -> None:
    for name in _PARTS:
        if hasattr(T, name):
            setattr(T, name, globals()[name])
