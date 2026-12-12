#!/usr/bin/env python3
"""Makes an overlook's in-world far view (the painting vista.gdshader shows
in a drop's marker colour) from a painted real-terrain view (assets/vistas,
see bake.py), so what you see past the rim is the same land the binoculars
and the vista cutscene show.

1. Render the view lit at late morning with sky enough above it to fill the
   painting's height (rows = land rows + SHEET_SKY * vpx):
     SHEET_HOUR=11.5 SHEET_SKY=17.95 SHEET_CLOUDS=0.3 xvfb-run -a godot --path . \
       res://tools/shots/vista_sheet.tscn -- /tmp/vs vista_clouds_rest
2. Crop it facing the drop and finish it for the world:
     python3 tools/vistas/drop_painting.py /tmp/vs/vista_clouds_rest.png \
       assets/sprites/clouds_rest/vista.png --facing 250
   --facing is the bearing (degrees) at the painting's centre; the width and
   height are the old painting's, so the drop's framing (anchor, offset,
   parallax in the scene) still fits.

Finishing: the view is drawn on the world's two-pixel grain (2x2 blocks, as
the other far paintings are), and darkened to the other paintings' level:
the world's sun lifts the drop again on top (VistaPicture lights the view
for a screen of its own, not for the world).
"""
import json
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
# mean brightness of the land in the world's far paintings (glacier/vista.png 0.37,
# the old Clouds Rest one 0.43)
LAND_LEVEL = 0.42


def main() -> None:
    args = sys.argv[1:]
    facing = float(args[args.index("--facing") + 1]) if "--facing" in args else None
    sheet, out = [a for a in args if not a.startswith("--") and a != str(args[args.index("--facing") + 1] if facing is not None else "")][:2]
    vid = os.path.basename(sheet).rsplit(".", 1)[0]
    view = json.load(open(os.path.join(ROOT, "assets", "vistas", vid, "view.json")))
    old = Image.open(out)
    w, h = old.size
    pic = Image.open(sheet).convert("RGB")
    assert pic.height == h, "render the sheet %d rows high (SHEET_SKY), not %d" % (h, pic.height)
    centre = (facing - view["az0"]) * view["hpx"] if facing is not None else pic.width / 2
    x0 = int(round(centre - w / 2)) % pic.width
    strip = np.asarray(pic)
    strip = np.concatenate([strip, strip], axis=1)[:, x0:x0 + w]  # the panorama wraps round
    a = strip.astype(np.float64) / 255.0
    sky_rows = h - view["size"][1]
    land = a[sky_rows + int(view["horizon_row"]):]
    lum = float((land @ np.array([0.299, 0.587, 0.114])).mean())
    a = np.clip(a * (LAND_LEVEL / max(lum, 1e-6)), 0.0, 1.0)
    img = Image.fromarray((a * 255.0 + 0.5).astype(np.uint8), "RGB")
    img = img.resize((w // 2, h // 2), Image.BOX).resize((w, h), Image.NEAREST)
    img.save(out)
    print("%s: %s facing %s, land %.2f -> %.2f" % (out, vid, facing, lum, LAND_LEVEL))


if __name__ == "__main__":
    main()
