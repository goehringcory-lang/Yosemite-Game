"""Quiets the speckle dither on a rock sprite so it matches the other rocks.

A pixel that none of its 4 side neighbours share (a dither checker or a
lone fleck) takes the colour most of its 8 neighbours have, in place, so
a checker flattens to one of its two tones. The
outline, the lightest tone (chalk, the Midnight Lightning bolt) and
transparent edges are left alone. Marks the PNG with text "quiet_rock" and
skips it on a rerun.

  python3 tools/art32/quiet_rock.py PNG [PNG ...] [--passes 2] [--report]
"""
import sys
from collections import Counter

from PIL import Image, PngImagePlugin


def speckle(px, w, h):
    """Share of inner opaque pixels no side neighbour matches."""
    inner = lone = 0
    for y in range(1, h - 1):
        for x in range(1, w - 1):
            c = px[x, y]
            if c[3] < 255:
                continue
            ns = [px[x + dx, y + dy] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]
            if any(n[3] < 255 for n in ns):
                continue
            inner += 1
            lone += not any(px[x + dx, y + dy] == c for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
    return lone / max(inner, 1)


def quiet(im, passes):
    w, h = im.size
    for _ in range(passes):
        px = im.load()
        src = px
        lightest = max((c for c in im.getcolors(1 << 16) if c[1][3] == 255), key=lambda c: sum(c[1][:3]))[1]
        darkest = min((c for c in im.getcolors(1 << 16) if c[1][3] == 255), key=lambda c: sum(c[1][:3]))[1]
        for y in range(1, h - 1):
            for x in range(1, w - 1):
                c = src[x, y]
                if c[3] < 255 or c in (lightest, darkest):
                    continue
                ns = [src[x + dx, y + dy] for dx in (-1, 0, 1) for dy in (-1, 0, 1) if dx or dy]
                if any(n[3] < 255 for n in ns):
                    continue
                if any(src[x + dx, y + dy] == c for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    continue
                mode, count = Counter(n for n in ns if n not in (lightest, darkest)).most_common(1)[0] if any(n not in (lightest, darkest) for n in ns) else (c, 0)
                if count >= 3:
                    px[x, y] = mode
    return im


def main():
    args = sys.argv[1:]
    passes = 2
    if "--passes" in args:
        i = args.index("--passes")
        passes = int(args[i + 1])
        del args[i:i + 2]
    report = "--report" in args
    args = [a for a in args if a != "--report"]
    for path in args:
        im = Image.open(path)
        im.load()
        before = speckle(im.convert("RGBA").load(), *im.size)
        if report:
            print("%s speckle %.3f" % (path, before))
            continue
        if im.text.get("quiet_rock"):
            print("skip (done)", path)
            continue
        im = quiet(im.convert("RGBA"), passes)
        info = PngImagePlugin.PngInfo()
        info.add_text("quiet_rock", "1")
        print("%s speckle %.3f -> %.3f" % (path, before, speckle(im.load(), *im.size)))
        im.save(path, pnginfo=info)


if __name__ == "__main__":
    main()
