"""Bakes the granite round O'Shaughnessy Dam: the Tuolumne's gorge, looked
down into from the crest, and the rib of rock that the Wapama trail's tunnel
goes through. What each picture shows, and the dam, the river and the tunnel's
mouths, are tools/art32/walls32/dam.py's; here the rock and its trees are
modelled and lit in Blender like the other formations (bake_formations.py).

  python tools/blender/bake_hetch_hetchy.py [gorge] [rib] [--out DIR] [--renders DIR [--again]]
  godot --headless --path . --import

Writes, in assets/sprites/valley/:

  hetch_hetchy_gorge.png        and its "_sun" sheet: the sun and the snow, as
                                for the other overlooks (tools/vistas/overlooks.py)
  hetch_hetchy_tunnel_roof.png  the rib's foot, which hangs over the tunnel, and
                                its winter ones and light map
  hetch_hetchy_wall.png         the rest of the rib, in front of the wall, in its
                                winter ones and light map too: so bake this again
                                after bake_formations.py bakes hetch_hetchy

The Python is bake_formations.py's.
"""

import argparse
import math
import os
import tempfile

import numpy as np
from PIL import Image, PngImagePlugin
from scipy import ndimage as ndi

import bake_formations as B
import dam
import formation_pixels as pixels
import formation_shape as shape
import normals

WALL, ROOF = "hetch_hetchy_wall", "hetch_hetchy_tunnel_roof"
# clean slabs that glaciers left, peeling here and there, and cracked across
GORGE_ROCK = B.Rock(big=4200, tall=1.4, lean=0.20, dip=0.10, proud=3.5, small=620, small_tall=1.5, small_lean=0.12, plain=0.5, corners=0.6, roofs=0.9,
                    joints=0.8, sheets=0.5, litter=0.5, gold=0.10, streaks=0.9, broken=0.5, loose=False)
RIB_ROCK = B.Rock(big=2400, tall=1.9, lean=0.22, dip=0.10, proud=4.0, small=460, small_tall=1.9, small_lean=0.14, plain=0.45, corners=0.8, roofs=0.9,
                  joints=0.9, sheets=0.4, litter=0.5, gold=0.12, streaks=0.8, broken=0.55, loose=False)
FLANK = (30, 26.0)  # the rib turns away over its last px on either side, and by how much


def seen(v, look):
    """[v] as the picture of [look] stands, and its sun."""
    return B.from_above(v, v.dist, look.px, look.up * look.px, look.away * look.px, look.px)


def pitch(look):
    """How far [look] looks down, in radians."""
    return math.atan2(look.away, look.up)


def light_of(job, renders, again):
    """The job's renders, kept in [renders]."""
    kept = os.path.join(renders, job.name + ".npz") if renders else ""
    if again and kept and os.path.exists(kept):
        return dict(np.load(kept))
    with tempfile.TemporaryDirectory() as folder:
        a = B.model_of(job, folder)
    if kept:
        os.makedirs(renders, exist_ok=True)
        np.savez(kept, **a)
    return a


def gorge(ground, out, renders, again):
    land = dam.Gorge(ground)
    H, W = land.view.z.shape
    v, sun = seen(land.view, land.look)
    job = B.Job("gorge", "", np.ones((H, W), bool), land.view, 1.0, 1.0, np.full(W, 1e6), GORGE_ROCK, 401, None, (), woods=land.woods, tree=22.0,
                kinds=(0.0, 0.42, 0.0, 0.58), flora="foothill", grass=False, sun=sun, seen=v, talus=False, tip=pitch(land.look))
    pic = B.picture(job, light_of(job, renders, again))
    img, sheet = land.finish(pic.summer(job.yellow)[..., :3], pic.light.tree)
    B.write(os.path.join(out, "hetch_hetchy_gorge.png"), img, ("blender",))
    B.write(os.path.join(out, "hetch_hetchy_gorge_sun.png"), sheet, ())


def rib(ground, out, renders, again):
    land = dam.Rib(ground)
    H, W = land.keep.shape
    v, sun = seen(land.view, land.look)
    job = B.Job("rib", "", land.keep, land.view, 1.0, 1.0, np.full(W, 1e6), RIB_ROCK, 440, None, (), woods=land.woods, tree=25.0,
                kinds=(0.45, 0.4, 0.0, 0.15), gaps=-0.05, sun=sun, seen=v, talus=False, tip=pitch(land.look))

    def stand(z, _small):
        """Rounds the rib off on either side, and heaps blocks along its feet."""
        x = np.arange(W)[None]
        near = np.minimum(x - land.left[:, None], land.right[:, None] - x)
        z -= FLANK[1] * np.clip(1 - near / FLANK[0], 0, 1.3) ** 2
        rng = np.random.default_rng(443)
        for k, (side, line) in enumerate(((-1, land.left), (1, land.right))):
            heap = np.clip(shape.fold(H, 1, 34, 1, 446 + k)[0] * 1.6 + 0.3, 0, 1)
            y = 96.0
            while y < dam.MOUTH[0] - dam.RIB_Y - 14:
                here = heap[int(y)]
                for _ in range(rng.poisson(2.6 * here)):
                    s = min((5.0 + 5.0 * here) * (0.8 + rng.pareto(2.6)), 24.0)
                    at = line[int(y)] + side * (rng.uniform(-9, 1) + s * 0.15)
                    job.blocks.append((at, y, z[int(y), int(np.clip(at - side * 9, 3, W - 4))] + s * 0.4, s, rng.integers(0, 24), rng.uniform(-0.7, 0.7)))
                y += 5.0
    job.edit = stand
    a = light_of(job, renders, again)
    pic = B.picture(job, a)
    level = shape.normals(job.view, job.keep, 1.0, 1.5)[1]
    looks = [("", pic.summer(job.yellow)), ("_snow", pic.winter(a["z"], job.yellow, level)), ("_thaw", pic.winter(a["z"], job.yellow, level, B.THAW))]
    for tail, img in looks:
        if tail:
            pixels.edged(img)
        img[img[..., 3] == 0] = 0
        dam.mouths(img, land.left, land.right)
        lay(img, tail, out)
    lay(pic.tilts(a["z"], shape.normals(job.view, job.keep, 1.0, 2.5)[0]), "normals", out, looks[0][1][..., 3] > 0)


def lay(img, tail, out, on=None):
    """The rib in the wall's picture [tail], and its foot by itself."""
    def path(name, folder):
        if tail == "normals":
            sprite = os.path.join(dam.VALLEY, name + ".png")
            return normals.normal_path(sprite) if folder == dam.VALLEY else os.path.join(folder, "normals", name + ".png")
        return os.path.join(folder, "seasons" if tail else "", name + tail + ".png")
    on = img[..., 3] > 0 if on is None else on
    x0, y0, x1, y1 = (q - o for q, o in zip(dam.ROOF, (dam.RIB_X, dam.RIB_Y) * 2))
    foot = img[y0:y1, x0:x1].copy()
    foot[~on[y0:y1, x0:x1]] = (128, 128, 255, 0) if tail == "normals" else 0
    B.write(path(ROOF, out), foot, () if tail == "normals" else ("blender",))
    if tail == "normals" and out == dam.VALLEY:
        normals.write_import(path(ROOF, out))
    with Image.open(path(WALL, dam.VALLEY)) as im:
        im.load()
        wall, info = np.array(im.convert("RGBA")), PngImagePlugin.PngInfo()
        for key, value in im.text.items():
            info.add_text(key, value, zip=len(value) > 80)
    rows = dam.TUNNEL_TOP - dam.RIB_Y
    part, on = wall[dam.RIB_Y:dam.TUNNEL_TOP, dam.RIB_X:dam.RIB_X + img.shape[1]], on[:rows]
    part[on] = img[:rows][on]
    os.makedirs(os.path.dirname(path(WALL, out)), exist_ok=True)
    Image.fromarray(wall, "RGBA").save(path(WALL, out), optimize=True, pnginfo=info)
    print("  " + path(WALL, out), flush=True)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("only", nargs="*", help="gorge or rib")
    p.add_argument("--out", default=dam.VALLEY)
    p.add_argument("--renders", default="", help="keep the renders here")
    p.add_argument("--again", action="store_true", help="only paint, from the renders kept before")
    args = p.parse_args()
    ground = dam.Ground()
    for bake in (gorge, rib):
        if not args.only or bake.__name__ in args.only:
            bake(ground, args.out, args.renders, args.again)


if __name__ == "__main__":
    main()
