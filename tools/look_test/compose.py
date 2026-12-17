#!/usr/bin/env python3
"""Lays the look test's frames out as labelled comparison pictures for docs/.

    python3 tools/look_test/compose.py SHOTS_DIR DOCS_DIR

SHOTS_DIR holds the frames look_shot.tscn wrote (leidig_current.png,
leidig_A.png, ..., tuolumne_day_C.png, ...). Writes, in DOCS_DIR:
look_test_leidig.png (current, A, B, C in a 2x2 grid), look_test_tuolumne.png
and look_test_village.png (current and C, day and dusk), look_test_cast.png
(the character sheet) and look_test_palette.png (the swatches), plus each full
frame as look_test_<scene>_<candidate>.png.
"""
from __future__ import annotations

import os
import shutil
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
FONT = os.path.join(ROOT, "assets", "fonts", "NotoSans-Regular.ttf")
sys.path.insert(0, HERE)

LABELS = {"current": "Current", "A": "A · palette only", "B": "B · palette + quiet ground",
          "C": "C · full treatment (recommended)"}


def _label(img: Image.Image, text: str, size: int = 34) -> None:
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, size)
    x, y = 18, img.height - size - 26
    box = d.textbbox((x, y), text, font=f)
    d.rounded_rectangle((box[0] - 12, box[1] - 8, box[2] + 12, box[3] + 10), 10, fill=(250, 243, 226))
    d.text((x, y), text, font=f, fill=(58, 42, 34))


def grid(frames: list[tuple[str, str]], out: str, cols: int = 2, scale: float = 0.5) -> None:
    ims = []
    for path, text in frames:
        im = Image.open(path).convert("RGB")
        im = im.resize((int(im.width * scale), int(im.height * scale)), Image.LANCZOS)
        _label(im, text, 26)
        ims.append(im)
    w, h = ims[0].size
    gap = 8
    rows = (len(ims) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * w + (cols + 1) * gap, rows * h + (rows + 1) * gap), (40, 32, 30))
    for i, im in enumerate(ims):
        sheet.paste(im, (gap + (i % cols) * (w + gap), gap + (i // cols) * (h + gap)))
    sheet.save(out)


def cast(out: str) -> None:
    import people32 as P
    names = {"player": "You (player)", "traveler_day_hiker": "Day hiker", "traveler_ranger": "Patrol ranger",
             "traveler_hotel_guest": "Hotel guest"}
    big = 6
    cell_w, cell_h = 32, 48
    pad = 24
    col_w = 4 * cell_w * big + 4 * 4 * 1 + 40
    W = pad + 200 + 2 * (4 * cell_w + 8) + 2 * (4 * cell_w * big) + 6 * pad
    rows = len(P.PATHS)
    H = 120 + rows * (cell_h * big + pad * 2)
    img = Image.new("RGBA", (W, H), (250, 243, 226, 255))
    d = ImageDraw.Draw(img)
    f = ImageFont.truetype(FONT, 26)
    fs = ImageFont.truetype(FONT, 20)
    ground = (104, 160, 78, 255)
    x1 = pad + 200
    x_old1, x_new1 = x1, x1 + 4 * cell_w + 8 + pad
    x_old6 = x_new1 + 4 * cell_w + 8 + pad * 2
    x_new6 = x_old6 + 4 * cell_w * big + pad * 2
    d.text((x_old1, 24), "Current 1x", font=fs, fill=(58, 42, 34))
    d.text((x_new1, 24), "Redrawn 1x", font=fs, fill=(58, 42, 34))
    d.text((x_old6, 24), "Current (6x)", font=f, fill=(58, 42, 34))
    d.text((x_new6, 24), "Redrawn at native 32px (6x)", font=f, fill=(58, 42, 34))
    d.text((x_old1, 56), "facing down, up, left, right", font=fs, fill=(120, 96, 70))
    for i, (who, rel) in enumerate(P.PATHS.items()):
        y = 100 + i * (cell_h * big + pad * 2)
        d.text((pad, y + cell_h * big // 2 - 14), names[who], font=f, fill=(58, 42, 34))
        old = Image.open(os.path.join(ROOT, rel)).convert("RGBA")
        new = Image.fromarray(P.sheet(P.LOOKS[who]), "RGBA")
        for sheet, x1x, x6 in ((old, x_old1, x_old6), (new, x_new1, x_new6)):
            strip = Image.new("RGBA", (4 * cell_w, cell_h), ground)
            for fc in range(4):
                fr = sheet.crop((0, fc * cell_h, cell_w, (fc + 1) * cell_h))
                strip.alpha_composite(fr, (fc * cell_w, 0))
            img.alpha_composite(strip, (x1x, y + cell_h * big // 2 - cell_h // 2))
            img.alpha_composite(strip.resize((4 * cell_w * big, cell_h * big), Image.NEAREST), (x6, y))
    img.convert("RGB").save(out)


def main(shots: str, docs: str) -> None:
    def p(n: str) -> str:
        return os.path.join(shots, n + ".png")
    grid([(p("leidig_" + c), LABELS[c]) for c in ("current", "A", "B", "C")],
         os.path.join(docs, "look_test_leidig.png"))
    for sc, title in (("tuolumne", "Tuolumne Meadows"), ("village", "Yosemite Village")):
        grid([(p(f"{sc}_day_current"), f"{title}, day · Current"), (p(f"{sc}_day_C"), f"{title}, day · C"),
              (p(f"{sc}_dusk_current"), f"{title}, dusk · Current"), (p(f"{sc}_dusk_C"), f"{title}, dusk · C")],
             os.path.join(docs, f"look_test_{sc}.png"))
    for n in ("leidig_current", "leidig_A", "leidig_B", "leidig_C", "tuolumne_day_current", "tuolumne_day_C",
              "tuolumne_dusk_current", "tuolumne_dusk_C", "village_day_current", "village_day_C",
              "village_dusk_current", "village_dusk_C"):
        shutil.copy(p(n), os.path.join(docs, "look_test_" + n + ".png"))
    cast(os.path.join(docs, "look_test_cast.png"))
    import swatches
    swatches.main(os.path.join(docs, "look_test_palette.png"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
