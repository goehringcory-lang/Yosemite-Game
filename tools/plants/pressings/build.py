"""Draws the press book's pressed specimens.

  python3 tools/plants/pressings/build.py            # every plant -> sheets
  python3 tools/plants/pressings/build.py --preview /tmp/p.png [ids...]

Writes assets/sprites/pressings.png (one W x H specimen per plant, in
Herbarium order, 8 to a row) and assets/sprites/pressing_details.png (one
D x D magnified detail each). Then run Godot's --import.
"""

import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image  # noqa: E402

from draw import Canvas  # noqa: E402
import species  # noqa: E402
from species import D, DETAILS, H, SHEETS, W  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
COLUMNS = 8
PAPER = (236, 226, 200)


def plant_ids():
    text = open(os.path.join(ROOT, "scripts/story/herbarium.gd")).read()
    block = text[text.index("const PLANTS"):text.index("const CLUES")]
    return re.findall(r'\{"id": "(\w+)"', block)


def render(pid):
    c = Canvas(W, H)
    if pid in SHEETS:
        SHEETS[pid](c)
    img = c.image()
    d = Canvas(D, D)
    if pid in DETAILS:
        DETAILS[pid](d)
    return img, d.image()


def preview(ids, out, scale=2):
    tiles = []
    for pid in ids:
        img, det = render(pid)
        tile = Image.new("RGB", (W + D + 12, H + 8), PAPER)
        tile.paste(img, (4, 4), img)
        tile.paste(det, (W + 8, 4), det)
        tiles.append(tile)
    cols = min(len(tiles), 6)
    rows = (len(tiles) + cols - 1) // cols
    tw, th = tiles[0].size
    sheet = Image.new("RGB", (cols * tw, rows * th), (200, 190, 165))
    for i, t in enumerate(tiles):
        sheet.paste(t, (i % cols * tw, i // cols * th))
    sheet = sheet.resize((sheet.width * scale, sheet.height * scale), Image.NEAREST)
    sheet.save(out)
    print("preview", out, len(ids))


def lens(det):
    """A detail drawing set in a round magnifier: paper inside, a brass ring."""
    import numpy as np
    d = np.array(det).astype(np.float32)
    n = det.width
    out = np.zeros((n, n, 4), dtype=np.float32)
    yy, xx = np.mgrid[0:n, 0:n] + 0.5
    r = np.hypot(xx - n / 2, yy - n / 2)
    inside = r <= n / 2 - 3
    ring = (r <= n / 2) & ~inside
    out[inside] = (244, 236, 214, 255)
    a = d[..., 3:4] / 255.0
    out[..., :3] = out[..., :3] * (1 - a) + d[..., :3] * a
    out[inside & (r > n / 2 - 5), :3] *= 0.93  # a soft shadow inside the rim
    out[ring] = (150, 112, 52, 255)
    out[ring & (r > n / 2 - 1)] = (58, 38, 20, 255)
    out[ring & (r < n / 2 - 2.2)] = (214, 176, 96, 255)
    out[~inside & ~ring] = 0
    return Image.fromarray(out.astype("uint8"), "RGBA")


def build_all():
    ids = plant_ids()
    rows = (len(ids) + COLUMNS - 1) // COLUMNS
    big = Image.new("RGBA", (COLUMNS * W, rows * H), (0, 0, 0, 0))
    small = Image.new("RGBA", (COLUMNS * D, rows * D), (0, 0, 0, 0))
    missing = []
    for i, pid in enumerate(ids):
        if pid not in SHEETS:
            missing.append(pid)
        img, det = render(pid)
        big.paste(img, (i % COLUMNS * W, i // COLUMNS * H))
        small.paste(lens(det), (i % COLUMNS * D, i // COLUMNS * D))
    big.save(os.path.join(ROOT, "assets/sprites/pressings.png"))
    small.save(os.path.join(ROOT, "assets/sprites/pressing_details.png"))
    print("drew %d pressings" % len(ids))
    if missing:
        print("no sheet yet for:", " ".join(missing))


if __name__ == "__main__":
    args = sys.argv[1:]
    if args and args[0] == "--preview":
        out = args[1]
        ids = args[2:] or [p for p in plant_ids() if p in SHEETS]
        preview(ids, out)
    else:
        build_all()
