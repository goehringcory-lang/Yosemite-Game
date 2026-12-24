"""Finish the lake bed on Tenaya's 32px painted ground before baking its normals.

Run after the hub's palette upgrade (rebuild_tenaya_lake.sh). The connected
water mask keeps the beach, shoreline and fishing spots in exact register.
"""
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw

import field as F
import tiles as TI

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / "tools/perf"))
from water_cells import water_mask

GROUND = ROOT / "assets/sprites/ahwahnee/ground_tenaya_lake.png"
# Cold blue in the trough, turquoise over submerged granite, pale green
# where the sand shows through. All tones read as water to the ground shader.
WATER = np.array([F.hexrgb(color) for color in (
    "163e5d", "194861", "1d536d", "205d75", "24697e", "2b7686",
    "36858e", "449597", "58a4a0", "6cb4ab", "83c2b6", "9ecfc1",
)])


def paint(path: Path) -> None:
    mask_image = Image.fromarray(water_mask(path).astype(np.uint8)).copy()
    # The centre of the lake in build_tenaya_lake.gd's tile grid.
    center = (64 * 32, 27 * 32)
    if mask_image.getpixel(center) != 1:
        raise ValueError("Expected open water at the centre of Tenaya Lake")
    ImageDraw.floodfill(mask_image, center, 2)
    lake = np.asarray(mask_image) == 2
    wet = lake
    h, w = wet.shape
    y, x = np.mgrid[:h, :w]
    relief = F.fbm(h, w, 130, 1851)
    grain = F.value_noise(h, w, 12, 1861)
    # The proportion of dry land nearby describes the shelf. East Beach has
    # a long sandy apron; under the north wall the bottom drops away fast.
    near = 1.0 - F.blur(wet.astype(np.float32), 44)
    far = 1.0 - F.blur(wet.astype(np.float32), 190)
    beach = np.clip((x / 32.0 - 72.0) / 15.0, 0, 1)
    shelf = np.clip(near * 0.95 + far * (1.25 + beach * 0.8), 0, 1)
    tone = 1.4 + shelf * 8.1 + (relief - 0.5) * (2.7 + shelf * 3.0)
    # Eroded ledges run diagonally under the shallows. Break their edges
    # into irregular patches before the shelves disappear into deep water.
    bedding = np.sin(x * 0.0265 + y * 0.055 + relief * 11.0 + grain * 0.65)
    tone += shelf * ((bedding > 0.42) * 0.7 - (bedding < -0.7) * 0.5)
    # The bed modelled in Blender: cobbles, and blocks of granite on the
    # ledges, fading into the deep (where they only break up its edges).
    clear = np.clip((shelf - 0.05) / 0.5, 0.18, 1.0)
    ledge = np.clip((relief - 0.5) * 9.0, 0.0, 1.0)
    cobbles = TI.square("cobbles", h, w, 1871)[1]
    blocks = TI.square("talus", h, w, 1872)[1]
    tone += np.where(ledge > grain * 0.9, blocks * 0.8, cobbles * 0.9) * clear
    index = np.clip(np.floor(tone), 0, len(WATER) - 1).astype(np.intp)
    color = WATER[index]
    ground = np.array(Image.open(path).convert("RGBA"))
    ground[lake, :3] = color[lake]
    Image.fromarray(ground).save(path, optimize=True)


if __name__ == "__main__":
    paint(GROUND)
