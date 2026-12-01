#!/usr/bin/env python3
"""Two colour fixes on high-country ground pictures, found in the art review.

  - illilouette: the red-fir duff that covers the area was too dark (the
    painter's firduff ramp, "mud at night" on screen). Every pixel of that
    ramp moves one step lighter. Guarded: it only runs while the ramp's
    6a5840 is still the commonest colour in the picture, so a second run
    does nothing.
  - tenaya_lake: its meadow patches (and the green of their edges) were
    Valley-floor grass greens at 8,150 ft. They become the alpine/dry-turf
    olive of the other high meadows, with some sun-cured pockets.
    Only touches those exact greens.

    python3 tools/art32/ground32/high_touchups.py

Reads and writes assets/sprites/ahwahnee/ground_*.png directly.
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
FIRDUFF = ["1f1a16", "2b231c", "392e24", "483a2c", "584835", "6a5840", "7d6a50", "927f63"]
TENAYA = {  # Valley grass greens -> alpine ramp
    "2c5c37": "3f5831", "437f45": "5b723c", "5c8f3c": "6c7f44", "84b04a": "808c4f", "aecb62": "969a5d",
}
CURED = {"5b723c": "6d6e40", "6c7f44": "7d7a4a", "808c4f": "8e8756"}  # for the sun-cured pockets


def rgb_of(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def code(a):
    a = a.astype(np.int32)
    return (a[..., 0] << 16) | (a[..., 1] << 8) | a[..., 2]


def load(name):
    path = os.path.join(ROOT, "assets/sprites/ahwahnee/ground_%s.png" % name)
    return path, np.array(Image.open(path).convert("RGBA"))


def illilouette():
    path, im = load("illilouette")
    c = code(im[..., :3])
    ramp = [int(x, 16) for x in FIRDUFF]
    counts = [int((c == v).sum()) for v in ramp]
    if counts[5] < max(counts):
        print("illilouette: already lightened")
        return
    out = im.copy()
    for i in range(len(ramp) - 1):
        out[c == ramp[i], :3] = rgb_of(FIRDUFF[i + 1])
    Image.fromarray(out, "RGBA").save(path)
    print("illilouette: %d duff px a step lighter" % sum(counts[:7]))


def tenaya_lake():
    path, im = load("tenaya_lake")
    c = code(im[..., :3])
    h, w = c.shape
    rng = np.random.default_rng(8150)
    small = rng.random((h // 24 + 2, w // 24 + 2)).astype(np.float32)
    big = np.kron(small, np.ones((24, 24), np.float32))[:h, :w]
    # soften the blocks into pockets
    for _ in range(3):
        big = (big + np.roll(big, 6, 0) + np.roll(big, -6, 0) + np.roll(big, 6, 1) + np.roll(big, -6, 1)) / 5
    cured = big > np.quantile(big, 0.72)
    n = 0
    for old, new in TENAYA.items():
        m = c == int(old, 16)
        n += int(m.sum())
        im[m, :3] = rgb_of(new)
        if new in CURED:
            im[m & cured, :3] = rgb_of(CURED[new])
    Image.fromarray(im, "RGBA").save(path)
    print("tenaya_lake: %d green px to alpine olive" % n)


if __name__ == "__main__":
    illilouette()
    tenaya_lake()
