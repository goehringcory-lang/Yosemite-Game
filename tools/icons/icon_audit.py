#!/usr/bin/env python3
"""Audits the icon set: one contact sheet of every icon the player sees, as
the game shows it (32 px slots), and numbers that say which icons break the
set's rules. Changes nothing.

Reads the dump made by icon_dump.tscn:

    ICON_DIR=/tmp/icons godot --headless --path . res://tools/icons/icon_dump.tscn
    python3 tools/icons/icon_audit.py /tmp/icons            # sheet + report
    python3 tools/icons/icon_audit.py /tmp/icons --sheet out.png

Per icon:
- grain: the art-pixel size. 2 means the picture is a 16 px drawing doubled
  (every 2x2 block one colour), 1 a native 32 px drawing, 0.5 a 64 px
  drawing that the 32 px slot halves (it loses pixels when shown);
- fill: the tallest/widest side of the drawing, in slot pixels (of 32);
- rim: the share of the drawing's edge pixels that are dark outline;
- rim colour: the most common outline colour;
- light: brighter upper-left than lower-right (+) or the reverse (-);
- palette: the share of solid pixels on the 46-colour palette.
"""
from __future__ import annotations

import collections
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "art32"))
import palette as P  # noqa: E402

PALETTE = {(r << 16) | (g << 8) | b for r, g, b in P.COLORS}
CATS = ["item", "dish", "gear", "clothes", "find", "glyph"]
CAT_NAMES = {"item": "Items, food, fish, story", "dish": "Cooked dishes", "gear": "Gear",
             "clothes": "Clothes", "find": "Keepsakes and notes", "glyph": "HUD and menu glyphs"}
SLOT = 32


def lum(rgb: np.ndarray) -> np.ndarray:
    return (0.299 * rgb[..., 0] + 0.587 * rgb[..., 1] + 0.114 * rgb[..., 2]) / 255.0


def grain(a: np.ndarray) -> float:
    h, w = a.shape[:2]
    if h >= 64:
        return 0.5 if not _blocky(a, 2) else 1.0
    return 2.0 if _blocky(a, 2) else 1.0


def _blocky(a: np.ndarray, n: int) -> bool:
    h, w = a.shape[:2]
    b = a[: h - h % n, : w - w % n].astype(np.int32)
    same = 0
    total = 0
    for dy in range(n):
        for dx in range(n):
            d = np.abs(b[dy::n, dx::n] - b[0::n, 0::n]).sum(-1)
            same += int((d == 0).sum())
            total += d.size
    return same / total > 0.93


def measure(a: np.ndarray) -> dict:
    h, w = a.shape[:2]
    scale = SLOT / max(h, w)
    alpha = a[..., 3]
    solid = alpha > 127
    out: dict = {"w": w, "h": h}
    if not solid.any():
        out["empty"] = True
        return out
    ys, xs = np.nonzero(solid)
    out["fill_w"] = round((xs.max() - xs.min() + 1) * scale, 1)
    out["fill_h"] = round((ys.max() - ys.min() + 1) * scale, 1)
    out["fill"] = max(out["fill_w"], out["fill_h"])
    out["grain"] = grain(a)
    rgb = a[..., :3].astype(np.int32)
    L = lum(rgb)
    pad = np.pad(solid, 1)
    inner = pad[:-2, 1:-1] & pad[2:, 1:-1] & pad[1:-1, :-2] & pad[1:-1, 2:]
    edge = solid & ~inner
    dark = L < 0.24
    out["rim"] = round(float((edge & dark).sum() / max(1, edge.sum())), 2)
    if (edge & dark).any():
        cols = rgb[edge & dark]
        packed = (cols[:, 0] << 16) | (cols[:, 1] << 8) | cols[:, 2]
        c, n = np.unique(packed, return_counts=True)
        out["rim_col"] = "%06x" % int(c[n.argmax()])
    else:
        out["rim_col"] = "-"
    body = inner & ~dark
    if body.sum() > 8:
        yy, xx = np.nonzero(body)
        cy, cx = yy.mean(), xx.mean()
        diag = (xx - cx) + (yy - cy)  # + toward lower right
        Lb = L[body]
        ul = Lb[diag < -1].mean() if (diag < -1).any() else Lb.mean()
        lr = Lb[diag > 1].mean() if (diag > 1).any() else Lb.mean()
        out["light"] = round(float(ul - lr), 3)
    else:
        out["light"] = 0.0
    s = rgb[solid]
    packed = (s[:, 0] << 16) | (s[:, 1] << 8) | s[:, 2]
    out["palette"] = round(float(np.isin(packed, list(PALETTE)).mean()), 2)
    out["colours"] = int(len(np.unique(packed)))
    out["soft"] = int(((alpha > 0) & (alpha < 255)).sum())
    return out


def flags(m: dict) -> list[str]:
    f = []
    if m.get("empty"):
        return ["EMPTY"]
    if m["grain"] == 0.5:
        f.append("64px halved")
    if m["fill"] < 20:
        f.append("small %d" % m["fill"])
    if m["fill"] > 31.5:
        f.append("touches edge")
    if m["rim"] < 0.6:
        f.append("weak rim %.0f%%" % (m["rim"] * 100))
    if m["light"] < -0.02:
        f.append("lit from lower right")
    if m["palette"] < 0.7:
        f.append("off palette %.0f%%" % ((1 - m["palette"]) * 100))
    if m["soft"]:
        f.append("soft px")
    return f


def load_dump(folder: str) -> tuple[list[dict], dict[str, np.ndarray]]:
    rows = json.load(open(os.path.join(folder, "icons.json")))
    pics = {}
    for r in rows:
        if r.get("file") and r["file"] not in pics:
            pics[r["file"]] = np.asarray(Image.open(os.path.join(folder, r["file"])).convert("RGBA"))
    return rows, pics


def unique_by_picture(rows: list[dict]) -> list[dict]:
    seen = set()
    out = []
    for r in rows:
        if not r.get("file") or r["file"] in seen:
            continue
        seen.add(r["file"])
        out.append(r)
    return out


def as_slot(a: np.ndarray) -> Image.Image:
    """The icon the way a 32 px slot shows it (nearest, keep aspect)."""
    im = Image.fromarray(a, "RGBA")
    h, w = a.shape[:2]
    k = SLOT / max(h, w)
    if k != 1:
        im = im.resize((max(1, round(w * k)), max(1, round(h * k))), Image.NEAREST)
    slot = Image.new("RGBA", (SLOT, SLOT))
    slot.paste(im, ((SLOT - im.width) // 2, (SLOT - im.height) // 2), im)
    return slot


def sheet(rows: list[dict], pics: dict, path: str, zoom: int = 3, cols: int = 14,
          title: str = "", notes: dict | None = None, after: dict | None = None) -> None:
    """One sheet, grouped by kind. With [after], each cell shows before over after."""
    try:
        font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 10)
        big = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 16)
    except OSError:
        font = big = ImageFont.load_default()
    cell_w = SLOT * zoom + 14
    pic_h = SLOT * zoom * (2 if after else 1) + (4 if after else 0)
    cell_h = pic_h + 30
    groups = collections.OrderedDict((c, [r for r in rows if r["cat"] == c]) for c in CATS)
    height = 40
    for c, rs in groups.items():
        if rs:
            height += 26 + -(-len(rs) // cols) * cell_h
    width = cols * cell_w + 20
    out = Image.new("RGB", (width, height), (38, 27, 20))
    d = ImageDraw.Draw(out)
    d.text((10, 10), title, fill=(241, 207, 106), font=big)
    y = 40
    paper = (69, 42, 25)
    for c, rs in groups.items():
        if not rs:
            continue
        d.text((10, y + 4), "%s (%d)" % (CAT_NAMES[c], len(rs)), fill=(228, 221, 204), font=big)
        y += 26
        for i, r in enumerate(rs):
            x0 = 10 + (i % cols) * cell_w
            y0 = y + (i // cols) * cell_h
            d.rectangle([x0, y0, x0 + SLOT * zoom + 3, y0 + pic_h + 3], fill=paper)
            pics_here = [pics[r["file"]]] + ([after[r["file"]]] if after and r["file"] in after else [])
            for k, a in enumerate(pics_here):
                im = as_slot(a).resize((SLOT * zoom, SLOT * zoom), Image.NEAREST)
                out.paste(im, (x0 + 2, y0 + 2 + k * (SLOT * zoom + 4)), im)
            name = r["name"][:22]
            d.text((x0, y0 + pic_h + 5), name, fill=(228, 221, 204), font=font)
            note = (notes or {}).get(r["file"], "")
            if note:
                d.text((x0, y0 + pic_h + 16), note[:24], fill=(240, 120, 90), font=font)
        y += -(-len(rs) // cols) * cell_h
    out.save(path)


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    folder = sys.argv[1]
    out = sys.argv[sys.argv.index("--sheet") + 1] if "--sheet" in sys.argv else os.path.join(folder, "audit_sheet.png")
    rows, pics = load_dump(folder)
    uniq = unique_by_picture(rows)
    report = []
    notes = {}
    for r in uniq:
        m = measure(pics[r["file"]])
        f = flags(m)
        notes[r["file"]] = ", ".join(f)
        report.append({**{k: r[k] for k in ("cat", "id", "name", "src", "file")}, **m, "flags": f})
    json.dump(report, open(os.path.join(folder, "audit.json"), "w"), indent=1)
    sheet(uniq, pics, out, title="Valley Days icons as shown today (%d pictures)" % len(uniq), notes=notes)
    by = collections.Counter()
    for r in report:
        for f in r["flags"]:
            by[f.split(" ")[0] + " " + (f.split(" ")[1] if len(f.split(" ")) > 1 and not f.split(" ")[1][0].isdigit() else "")] += 1
    grains = collections.Counter((r["cat"], r.get("grain")) for r in report)
    print("pictures:", len(report))
    print("grain by kind:", dict(grains))
    print("flags:", dict(by))
    rims = collections.Counter(r.get("rim_col") for r in report)
    print("outline colours:", rims.most_common(8))
    print("sheet:", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
