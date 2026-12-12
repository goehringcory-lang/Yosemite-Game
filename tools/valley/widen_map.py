#!/usr/bin/env python3
"""Widens a region's map on its east edge by whole tiles, so it meets the
area the ValleyAtlas puts beside it (a seam needs the two maps to overlap
by Seam.OVERLAP; a gap between them leaves an invisible wall).

  python3 tools/valley/widen_map.py <scene.tscn> <tiles> [ground.png ...]

- each ground picture (the painting and its normal map) gets <tiles>*32 px
  more on the right, mirrored from the strip just inside the old edge, so
  the woods run on without a seam (a normal map's x slope is flipped);
- the Ground layer gets the same columns, mirrored the same way;
- the Blocker's east ring moves out to the new edge, and the rows that run
  the whole width (the cliff foot, the south ring) run on to it.
Then update the region's bounds in data/park/valley_atlas.json.
"""
import base64
import re
import struct
import sys

from PIL import Image

TILE = 32


def _layer(text, name):
    m = re.search(r'(\[node name="%s" type="TileMapLayer"[^\]]*\]\n(?:[^\[]*?\n)?)tile_map_data = PackedByteArray\("([^"]*)"\)' % name, text)
    if not m:
        return None
    raw = base64.b64decode(m.group(2))
    cells = [list(struct.unpack('<hhHhhH', raw[2 + i * 12:14 + i * 12])) for i in range((len(raw) - 2) // 12)]
    return m, raw[:2], cells


def _put(text, found, header, cells):
    m = found[0]
    raw = header + b''.join(struct.pack('<hhHhhH', *c) for c in cells)
    start, end = m.span(2)
    return text[:start] + base64.b64encode(raw).decode() + text[end:]


def widen(scene, tiles, pictures):
    text = open(scene).read()
    ground = _layer(text, 'Ground')
    cells = ground[2]
    old_w = max(c[0] for c in cells) + 1
    by = {(c[0], c[1]): c for c in cells}
    rows = sorted({c[1] for c in cells})
    for y in rows:
        for k in range(tiles):
            src = by.get((old_w - 1 - k, y))
            if src:
                cells.append([old_w + k, y] + src[2:])
    text = _put(text, ground, ground[1], cells)
    blocker = _layer(text, 'Blocker')
    cells = blocker[2]
    ring = old_w
    full_rows = {y for y in {c[1] for c in cells} if {x for x, yy, *_ in cells if yy == y} >= set(range(0, old_w))}
    out = []
    for c in cells:
        if c[0] == ring:
            out.append([ring + tiles] + c[1:])
            continue
        out.append(c)
    for y in sorted(full_rows):
        src = next(c for c in cells if c[1] == y and c[0] == old_w - 1)
        for k in range(tiles):
            out.append([old_w + k, y] + src[2:])
    text = _put(text, blocker, blocker[1], out)
    open(scene, 'w').write(text)
    px = tiles * TILE
    for path in pictures:
        im = Image.open(path)
        w, h = im.size
        wide = Image.new(im.mode, (w + px, h))
        wide.paste(im, (0, 0))
        strip = im.crop((w - px, 0, w, h)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        if '/normals/' in path:
            # mirrored, a normal map's slopes face the other way across
            bands = list(strip.split())
            bands[0] = bands[0].point(lambda v: 255 - v)
            strip = Image.merge(strip.mode, bands)
        wide.paste(strip, (w, 0))
        wide.save(path)
    print('%s: %d -> %d tiles wide; full rows %s' % (scene, old_w, old_w + tiles, sorted(full_rows)))


if __name__ == '__main__':
    widen(sys.argv[1], int(sys.argv[2]), sys.argv[3:])
