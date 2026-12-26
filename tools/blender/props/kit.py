"""The list of props, and how one is made into a picture."""
from __future__ import annotations

import io
import os
import subprocess
import zlib

import numpy as np
from PIL import Image

import studio

ROOT = studio.ROOT
SPRITES = "assets/sprites/"
# the drawings these models replace: each keeps its picture size and its place
SOURCE_REV = "1c7ee302"

PROPS: dict[str, tuple] = {}
# where the old drawing stood in its picture, for models of the whole picture
BOX: dict = {}


def prop(*names, frames=1, rim=1, whole=False, fit=True, view=None, **kw):
    """Register a model f(w, h, **kw) for these pictures. w and h are the room
    inside the old drawing's outline; the model stands on y = 0, z = 0. With
    [whole] they are the whole picture. [view] goes to studio.picture()."""
    def add(f):
        for n in names:
            PROPS[n] = (f, frames, rim, whole, fit and frames == 1, view or {}, kw)
        return f
    return add


# Season pictures that had no old drawing: they take the room of the plain one.
NEW_SEASONS = {f"ahwahnee/seasons/garden_urn_{k}_winter": f"ahwahnee/garden_urn_{k}" for k in "ab"}

# Pictures that never had an old drawing: their size, which the model fills.
NEW_SIZE = {
    "high_sierra/festival/christmas_tree": (70, 96),
    "high_sierra/festival/christmas_presents": (76, 28),
    "high_sierra/festival/christmas_socks": (150, 46),
}


def old(name: str) -> np.ndarray:
    if name in NEW_SIZE:
        w, h = NEW_SIZE[name]
        return np.full((h, w, 4), 255, np.uint8)
    name = NEW_SEASONS.get(name, name)
    data = subprocess.run(["git", "show", f"{SOURCE_REV}:{SPRITES}{name}.png"], cwd=ROOT,
                          capture_output=True, check=True).stdout
    return np.array(Image.open(io.BytesIO(data)).convert("RGBA"))


def bounds(al):
    ys, xs = np.where(al)
    return int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1


def paint(name: str) -> Image.Image:
    f, frames, rim, whole, fit, view, kw = PROPS[name]
    a = old(name)
    H, W = a.shape[:2]
    fw = W // frames
    al = a[..., 3] > 128
    if frames > 1:
        al = np.any([al[:, i * fw:(i + 1) * fw] for i in range(frames)], axis=0)
    if not al.any():
        whole = True
    x0, y0, x1, y1 = (0, 0, fw, H) if whole else bounds(al)
    r = 0 if whole else rim
    w, h = x1 - x0 - 2 * r, y1 - y0 - 2 * r
    BOX.update(x=x0, y=y0, w=x1 - x0, h=y1 - y0, W=fw, H=H, old=a)
    out = Image.new("RGBA", (W, H))
    for i in range(frames):
        studio.fresh(zlib.crc32(name.encode()) % 9973)
        f(w, h, **({"frame": i} if frames > 1 else {}), **kw)
        if whole:
            pic = studio.picture(fw, H, **{"outline": True, **view})
            out.paste(pic.image(), (i * fw, 0))
            continue
        pad = 6
        if fit:
            fill(w, h, view.get("depth", studio.DEPTH))
        shift(pad)
        cv = studio.picture(w + 2 * pad, h + 2 * pad, **view)
        # the foot and the middle stay where the old drawing had them
        got = bounds(cv.a[..., 3] > 128)
        want = (x1 - x0, y1 - y0)
        if abs(got[2] - got[0] - want[0]) > 2 or abs(got[3] - got[1] - want[1]) > 2:
            print("  %s is %dx%d, was %dx%d" % (name, got[2] - got[0], got[3] - got[1], *want))
        dx = i * fw + (x0 + x1) // 2 - (got[0] + got[2]) // 2 if frames == 1 else i * fw + x0 + r - pad
        dy = y1 - got[3] if frames == 1 else y1 - r - h - pad
        cell = Image.new("RGBA", (W, H))
        cell.paste(cv.image(), (dx, dy))
        out.alpha_composite(cell)
    # the see-through shadow on the ground stays as it was
    new = np.array(out)
    soft = (a[..., 3] > 0) & (a[..., 3] < 128) & (new[..., 3] == 0)
    if soft.any():
        new[soft] = a[soft]
        out = Image.fromarray(new)
    return out


def fill(w, h, depth):
    """Stretch the model the little it needs to fill w x h as seen."""
    import bpy  # noqa: PLC0415
    obs = [ob for ob in bpy.context.scene.objects if ob.type == "MESH"]
    n = [len(ob.data.vertices) for ob in obs]
    co = np.zeros((sum(n), 3), np.float32)
    ends = np.cumsum([0] + n)
    for ob, a, b in zip(obs, ends, ends[1:]):
        v = np.zeros((b - a) * 3, np.float32)
        ob.data.vertices.foreach_get("co", v)
        co[a:b] = v.reshape(-1, 3)
    x, y, z = co.T
    x -= x.min()
    x *= w / x.max()
    z -= (z + depth * y).min()
    for _ in range(8):
        z *= 1 + (h / (z + depth * y).max() - 1) * 0.9
    co = np.stack([x, y, z], 1).astype(np.float32)
    for ob, a, b in zip(obs, ends, ends[1:]):
        ob.data.vertices.foreach_set("co", co[a:b].ravel())
        ob.data.update()


def shift(pad):
    import bpy  # noqa: PLC0415
    from mathutils import Matrix  # noqa: PLC0415
    for ob in bpy.context.scene.objects:
        if ob.type == "MESH":
            ob.data.transform(Matrix.Translation((pad, 0, pad)))
    after = studio.S.after
    studio.S.after = [lambda cv, g=g: g(_Moved(cv, pad)) for g in after]


class _Moved:
    """The canvas as the model sees it: (0, 0) is the old drawing's corner
    inside its outline, y down."""

    def __init__(self, cv, pad):
        self.cv, self.pad = cv, pad
        self.w, self.h, self.a, self.seed = cv.w - 2 * pad, cv.h - 2 * pad, cv.a, cv.seed

    def px(self, x, y, c):
        self.cv.px(x + self.pad, y + self.pad, c)

    def rect(self, x, y, w, h, c):
        self.cv.rect(x + self.pad, y + self.pad, w, h, c)

    def hl(self, x, y, w, c):
        self.rect(x, y, w, 1, c)

    def vl(self, x, y, h, c):
        self.rect(x, y, 1, h, c)

    def line(self, x0, y0, x1, y1, c, width=1):
        self.cv.line(x0 + self.pad, y0 + self.pad, x1 + self.pad, y1 + self.pad, c, width)

    def ellipse(self, cx, cy, rx, ry, c):
        self.cv.ellipse(cx + self.pad, cy + self.pad, rx, ry, c)

    def box(self, x, y, w, h, ramp, base=3, edge=True):
        self.cv.box(x + self.pad, y + self.pad, w, h, ramp, base, edge)

    def poly(self, pts, c):
        self.cv.poly([(x + self.pad, y + self.pad) for x, y in pts], c)

    def under(self, x, y, d=-1):
        """Darken what is already there, for a routed edge."""
        m = np.zeros(self.a.shape[:2], bool)
        m[int(y) + self.pad, int(x) + self.pad] = True
        self.cv.shade(m, d)
