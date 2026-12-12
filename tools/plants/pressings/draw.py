"""Drawing kit for the press book's pressed specimens.

Everything is drawn as smooth shapes on a canvas four times the final size,
then shrunk, given hard edges, a thin ink line round the outside and a
limited palette, so each sheet reads as crisp pixel art at 1:1 in the game.

Coordinates are final pixels (floats), y down. Colors are "#rrggbb" or RGB
tuples 0-255. Shapes are drawn in order: later ones cover earlier ones.
"""

import math
import zlib

import numpy as np
from PIL import Image, ImageDraw

SS = 4  # supersampling


# ---------------------------------------------------------------- colour

def rgb(c):
    if isinstance(c, str):
        c = c.lstrip("#")
        return np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32)
    return np.array(c[:3], dtype=np.float32)


def mix(a, b, t):
    return rgb(a) * (1.0 - t) + rgb(b) * t


def shade(c, k):
    """k < 0 darkens toward a cool deep tone, k > 0 lightens toward warm light."""
    c = rgb(c)
    if k < 0:
        deep = np.array([28, 30, 52], dtype=np.float32)
        return c * (1 + k) + deep * (-k) * 0.35
    light = np.array([255, 250, 225], dtype=np.float32)
    return c * (1 - k) + light * k


def ink_of(c):
    """The ink line for a shape of colour c: its own hue, much darker."""
    c = rgb(c)
    return np.clip(c * 0.38 + np.array([12, 8, 14]), 0, 255)


# ---------------------------------------------------------------- geometry

def v(x, y):
    return np.array([x, y], dtype=np.float64)


def polar(at, angle, r):
    """A point r away from at, angle in degrees (0 = up, 90 = right)."""
    a = math.radians(angle)
    return v(at[0] + math.sin(a) * r, at[1] - math.cos(a) * r)


def bezier(p0, p1, p2, p3=None, n=24):
    p0, p1, p2 = v(*p0), v(*p1), v(*p2)
    pts = []
    for i in range(n + 1):
        t = i / n
        if p3 is None:
            p = (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t * t * p2
        else:
            q3 = v(*p3)
            p = (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t * t * p2 + t ** 3 * q3
        pts.append(p)
    return pts


def arc(at, angle, length, bend=0.0, n=24):
    """A curve from at, leaving at angle, length long; bend (degrees) turns
    it gradually right (positive) or left as it goes."""
    pts = [v(*at)]
    p = v(*at)
    step = length / n
    for i in range(n):
        a = angle + bend * (i + 0.5) / n
        p = polar(p, a, step)
        pts.append(p)
    return pts


def along(pts, t):
    """The point t (0..1) of the way along a polyline, and its heading (deg)."""
    pts = [v(*p) for p in pts]
    seg = [np.linalg.norm(pts[i + 1] - pts[i]) for i in range(len(pts) - 1)]
    total = sum(seg) or 1.0
    want = t * total
    for i, s in enumerate(seg):
        if want <= s or i == len(seg) - 1:
            f = 0.0 if s == 0 else min(1.0, want / s)
            p = pts[i] + (pts[i + 1] - pts[i]) * f
            d = pts[i + 1] - pts[i]
            return p, math.degrees(math.atan2(d[0], -d[1]))
        want -= s
    return pts[-1], 0.0


def length_of(pts):
    return sum(float(np.linalg.norm(v(*pts[i + 1]) - v(*pts[i]))) for i in range(len(pts) - 1))


def rng(seed):
    """A repeatable random source (same drawing every run)."""
    return np.random.default_rng(zlib.crc32(repr(seed).encode()))


# ---------------------------------------------------------------- canvas

class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = np.zeros((h * SS, w * SS, 4), dtype=np.float32)  # premultiplied

    # -- compositing -------------------------------------------------
    def _mask(self, draw_fn):
        """Draws with draw_fn(ImageDraw, offset) into a mask over the bbox it
        returns. Returns (mask float, x0, y0) or None."""
        img = Image.new("L", (self.w * SS, self.h * SS), 0)
        draw_fn(ImageDraw.Draw(img))
        m = np.asarray(img, dtype=np.float32) / 255.0
        return m

    def _over(self, mask, color, alpha=1.0, x0=0, y0=0):
        if mask is None:
            return
        h, w = mask.shape
        sub = self.px[y0:y0 + h, x0:x0 + w]
        a = (mask * alpha)[..., None]
        if callable(color):
            ys, xs = np.mgrid[y0:y0 + h, x0:x0 + w].astype(np.float32) / SS
            col = color(xs, ys)
        else:
            col = rgb(color)[None, None, :]
        sub[..., :3] = sub[..., :3] * (1 - a) + col * a
        sub[..., 3:] = sub[..., 3:] * (1 - a) + a

    def _bbox_mask(self, pts, pad=2.0, draw=None):
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0 = max(0, int((min(xs) - pad) * SS))
        y0 = max(0, int((min(ys) - pad) * SS))
        x1 = min(self.w * SS, int((max(xs) + pad) * SS) + 1)
        y1 = min(self.h * SS, int((max(ys) + pad) * SS) + 1)
        if x1 <= x0 or y1 <= y0:
            return None, 0, 0
        img = Image.new("L", (x1 - x0, y1 - y0), 0)
        d = ImageDraw.Draw(img)
        local = [((p[0]) * SS - x0, (p[1]) * SS - y0) for p in pts]
        draw(d, local)
        return np.asarray(img, dtype=np.float32) / 255.0, x0, y0

    # -- shapes ------------------------------------------------------
    def poly(self, pts, fill, ink=None, ink_w=0.75, alpha=1.0):
        pts = [tuple(map(float, p)) for p in pts]
        if len(pts) < 3:
            return
        m, x0, y0 = self._bbox_mask(pts, draw=lambda d, l: d.polygon(l, fill=255))
        self._over(m, fill, alpha, x0, y0)
        if ink is not None:
            self.outline(pts, ink, ink_w, alpha)

    def outline(self, pts, color, w=0.75, alpha=1.0, closed=True):
        pts = [tuple(map(float, p)) for p in pts]
        ring = pts + [pts[0]] if closed else pts
        m, x0, y0 = self._bbox_mask(ring, pad=w + 2, draw=lambda d, l: d.line(l, fill=255, width=max(1, int(round(w * SS))), joint="curve"))
        self._over(m, color, alpha, x0, y0)

    def ellipse(self, c, rx, ry, fill, ink=None, ink_w=0.75, angle=0.0, alpha=1.0):
        pts = []
        a = math.radians(angle)
        for i in range(40):
            t = 2 * math.pi * i / 40
            x, y = math.cos(t) * rx, math.sin(t) * ry
            pts.append((c[0] + x * math.cos(a) - y * math.sin(a), c[1] + x * math.sin(a) + y * math.cos(a)))
        self.poly(pts, fill, ink, ink_w, alpha)

    def dot(self, c, r, fill, alpha=1.0):
        self.ellipse(c, r, r, fill, alpha=alpha)

    def stroke(self, pts, w0, w1=None, fill="#000000", ink=None, ink_w=0.6, alpha=1.0):
        """A tapering line along pts, w0 wide at the start, w1 at the end."""
        w1 = w0 if w1 is None else w1
        pts = [v(*p) for p in pts]
        if len(pts) < 2:
            return
        if max(w0, w1) <= 0.45 and ink is None:
            # hairline: a plain line
            m, x0, y0 = self._bbox_mask(pts, pad=2, draw=lambda d, l: d.line(l, fill=255, width=max(1, int(round(max(w0, w1) * 2 * SS))), joint="curve"))
            self._over(m, fill, alpha, x0, y0)
            return
        left, right = [], []
        n = len(pts)
        for i, p in enumerate(pts):
            d = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
            ln = np.linalg.norm(d) or 1.0
            nrm = v(-d[1] / ln, d[0] / ln)
            w = (w0 + (w1 - w0) * i / (n - 1)) / 2
            left.append(p + nrm * w)
            right.append(p - nrm * w)
        self.poly(left + right[::-1], fill, ink, ink_w, alpha)

    def line(self, pts, w, fill, alpha=1.0):
        pts = [tuple(map(float, p)) for p in pts]
        m, x0, y0 = self._bbox_mask(pts, pad=w + 2, draw=lambda d, l: d.line(l, fill=255, width=max(1, int(round(w * SS))), joint="curve"))
        self._over(m, fill, alpha, x0, y0)

    def blob(self, polys, fill, ink=None, ink_w=0.6, alpha=1.0, extra=None):
        """Several polygons filled as one shape, inked only round the outside
        of their union (a leaf with lobes, a corolla with its tube)."""
        allp = [tuple(map(float, p)) for poly in polys for p in poly]
        xs = [p[0] for p in allp]
        ys = [p[1] for p in allp]
        pad = ink_w + 2
        x0 = max(0, int((min(xs) - pad) * SS))
        y0 = max(0, int((min(ys) - pad) * SS))
        x1 = min(self.w * SS, int((max(xs) + pad) * SS) + 1)
        y1 = min(self.h * SS, int((max(ys) + pad) * SS) + 1)
        if x1 <= x0 or y1 <= y0:
            return None
        img = Image.new("L", (x1 - x0, y1 - y0), 0)
        d = ImageDraw.Draw(img)
        for poly in polys:
            if len(poly) >= 3:
                d.polygon([(p[0] * SS - x0, p[1] * SS - y0) for p in poly], fill=255)
        m = np.asarray(img, dtype=np.float32) / 255.0
        self._over(m, fill, alpha, x0, y0)
        if extra is not None:
            extra(m, x0, y0)
        if ink is not None:
            k = max(1, int(round(ink_w * SS)))
            er = m.copy()
            for _ in range(k):
                e = er.copy()
                e[1:, :] = np.minimum(e[1:, :], er[:-1, :])
                e[:-1, :] = np.minimum(e[:-1, :], er[1:, :])
                e[:, 1:] = np.minimum(e[:, 1:], er[:, :-1])
                e[:, :-1] = np.minimum(e[:, :-1], er[:, 1:])
                er = e
            self._over(np.clip(m - er, 0, 1), ink, alpha, x0, y0)
        return m, x0, y0

    def masked(self, m, x0, y0, fill, alpha=1.0, inside=None):
        """Paint fill over an existing mask region (e.g. a shaded half that
        must stay inside the leaf)."""
        mm = m if inside is None else m * inside
        self._over(mm, fill, alpha, x0, y0)

    def poly_mask(self, pts, x0, y0, shape):
        img = Image.new("L", (shape[1], shape[0]), 0)
        ImageDraw.Draw(img).polygon([(p[0] * SS - x0, p[1] * SS - y0) for p in pts], fill=255)
        return np.asarray(img, dtype=np.float32) / 255.0

    # -- output ------------------------------------------------------
    def image(self, outline=True, colors=64):
        """The finished pixel art: shrunk, hard-edged, inked round the
        outside, and cut to a limited palette."""
        h, w = self.h, self.w
        px = self.px.reshape(h, SS, w, SS, 4).mean(axis=(1, 3))
        a = px[..., 3]
        solid = a > 0.42
        col = np.zeros((h, w, 3), dtype=np.float32)
        nz = a > 1e-4
        col[nz] = px[nz][:, :3] / a[nz][:, None]
        out = np.zeros((h, w, 4), dtype=np.uint8)
        out[..., :3] = np.clip(col, 0, 255).astype(np.uint8)
        out[..., 3] = np.where(solid, 255, 0)
        if outline:
            # an ink pixel on every empty pixel touching the shape (4-way),
            # darker than its neighbour.
            s = solid
            edge = np.zeros_like(s)
            nb = np.zeros((h, w, 3), dtype=np.float32)
            cnt = np.zeros((h, w), dtype=np.float32)
            for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                sh = np.roll(np.roll(s, dy, 0), dx, 1)
                shc = np.roll(np.roll(col, dy, 0), dx, 1)
                if dy == 1: sh[0, :] = False
                if dy == -1: sh[-1, :] = False
                if dx == 1: sh[:, 0] = False
                if dx == -1: sh[:, -1] = False
                hit = sh & ~s
                edge |= hit
                nb[hit] += shc[hit]
                cnt[hit] += 1
            nb[edge] /= cnt[edge][:, None]
            inkc = np.clip(nb * 0.34 + np.array([10, 6, 12]), 0, 255)
            out[edge, :3] = inkc[edge].astype(np.uint8)
            out[edge, 3] = 255
        img = Image.fromarray(out, "RGBA")
        if colors:
            rgbimg = img.convert("RGB").quantize(colors=colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
            q = np.array(rgbimg)
            out[..., :3] = q
            img = Image.fromarray(out, "RGBA")
        return img
