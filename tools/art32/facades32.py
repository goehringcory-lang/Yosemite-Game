#!/usr/bin/env python3
"""The building finish: crisp, readable fronts for every building.

Buildings are drawn at 16px by the hub art scripts and brought to 32px by
build.py's structures pass (Scale2x, the palette, the one-light pass). That
leaves their planes busy: the light pass's dither in a band across every
wall and roof, moss and lichen specks peppering the shingles, and roofs whose
courses, ridge and eave read no stronger than the boards below them. This
pass gives them a cozy-farm-game finish with the same palette and shapes:

- flat, clean planes: lone pixels one step off their neighbours (dither,
  specks) take their neighbours' colour;
- roofs with clear shingle courses (each course's lower lip a step darker,
  its top a step lighter), a lit ridge, a dark eave line and loose moss
  specks swept off (moss clumps stay);
- a cool shadow cast by the eave across the top of the wall below;
- a bold two-pixel outline: the silhouette's inner rim joins the outline.

The roof is found the way snow_roofs.py finds it. Only colours of the
palette are used and each pixel only moves along its own colour family, so
every material keeps its hue.

    python3 tools/art32/facades32.py FILE...          # finish these
    python3 tools/art32/facades32.py --all            # every building
    python3 tools/art32/facades32.py --preview OUT.png FILE...   # before/after sheet, no writes

Each finished picture's checksum goes in facades32.json, so running it
again leaves finished pictures alone and only finishes new or redrawn ones.
"""
from __future__ import annotations

import argparse
import glob
import hashlib
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import palette as P  # noqa: E402
import pixel32 as K  # noqa: E402
import snow_roofs as S  # noqa: E402

ROOT = S.ROOT
DONE_FILE = os.path.join(HERE, "facades32.json")

# Colour families: ramps that read as one material, ordered dark to light by
# luminance, so a green roof's pine and meadow greens are one run of steps.
FAMILIES = {
    "green": ("pine", "meadow"),
    "wood": ("bark", "tan"),
    "gold": ("oak",),
    "stone": ("granite",),
    "water": ("merced",),
    "ember": ("amber",),
    "night": ("night",),
}


def _lum(c) -> float:
    return 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]


N = len(P.COLORS)
FAM = np.full(N, -1, np.int32)       # palette index -> family id (-1: none)
STEP = np.zeros(N, np.int32)         # palette index -> step in its family
RUNS: list[list[int]] = []           # family id -> palette indices dark..light
for fi, (_name, ramps) in enumerate(FAMILIES.items()):
    members = [i for i, (r, _s) in enumerate(P.RAMP_OF) if r in ramps]
    members.sort(key=lambda i: _lum(P.COLORS[i]))
    RUNS.append(members)
    for s, i in enumerate(members):
        FAM[i] = fi
        STEP[i] = s
RUN_ARR = [np.array(r, np.int32) for r in RUNS]
LUM = np.array([0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2] for c in P.COLORS])
FAMILIES_ID = {name: i for i, name in enumerate(FAMILIES)}


def shift(idx: np.ndarray, mask: np.ndarray, d: int | np.ndarray) -> np.ndarray:
    """Moves the masked pixels d steps along their family (clamped)."""
    out = idx.copy()
    dd = np.broadcast_to(np.asarray(d, np.int32), idx.shape)
    for fi, run in enumerate(RUN_ARR):
        m = mask & (FAM[idx] == fi)
        if m.any():
            s = np.clip(STEP[idx[m]] + dd[m], 0, len(run) - 1)
            out[m] = run[s]
    return out


def neighbours(a: np.ndarray, fill) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
    p = np.pad(a, 1, constant_values=fill)
    return p[:-2, 1:-1], p[2:, 1:-1], p[1:-1, :-2], p[1:-1, 2:]


def despeckle(idx: np.ndarray, solid: np.ndarray, keep: np.ndarray) -> np.ndarray:
    """Flattens dither and specks. A pixel with at most one neighbour of its
    own colour, among eight, takes the colour most of them share, if that is
    a step or two away in its own family (so lines, grain and mortar stay).
    A perfect checker, where each pixel's four sides share one colour, is
    settled in two halves so it doesn't just swap."""
    h, w = idx.shape
    yy, xx = np.mgrid[0:h, 0:w]
    for _ in range(2):
        p = np.pad(idx, 1, constant_values=-1)
        nbs = [p[1 + dy:1 + dy + h, 1 + dx:1 + dx + w] for dy in (-1, 0, 1) for dx in (-1, 0, 1) if dy or dx]
        st = np.stack(nbs)
        same = (st == idx[None]).sum(axis=0)
        # the commonest neighbour colour and how many share it
        best = np.full((h, w), -1)
        best_n = np.zeros((h, w), np.int32)
        for k in range(8):
            c = st[k]
            n = (st == c[None]).sum(axis=0)
            better = (n > best_n) & (c >= 0)
            best = np.where(better, c, best)
            best_n = np.where(better, n, best_n)
        ok = solid & ~keep & (same <= 1) & (best_n >= 5) & (best >= 0)
        nb = np.where(best >= 0, best, 0)
        ok &= (FAM[idx] >= 0) & (FAM[idx] == FAM[nb]) & (np.abs(STEP[idx] - STEP[nb]) <= 2)
        idx = np.where(ok, nb, idx)
        for parity in (0, 1):
            up, dn, lf, rt = neighbours(idx, -1)
            four = (up == dn) & (dn == lf) & (lf == rt) & (up >= 0)
            nb = np.where(four, up, 0)
            ok = four & solid & ~keep & ((yy + xx) % 2 == parity) & (nb != idx)
            ok &= (FAM[idx] >= 0) & (FAM[idx] == FAM[nb]) & (np.abs(STEP[idx] - STEP[nb]) <= 2)
            idx = np.where(ok, nb, idx)
    return idx


def islands(mask: np.ndarray, most: int) -> np.ndarray:
    """The 4-connected islands of mask no bigger than most pixels."""
    h, w = mask.shape
    seen = np.zeros_like(mask)
    small = np.zeros_like(mask)
    for y0, x0 in zip(*np.nonzero(mask)):
        if seen[y0, x0]:
            continue
        stack, cells = [(y0, x0)], []
        seen[y0, x0] = True
        while stack:
            y, x = stack.pop()
            cells.append((y, x))
            for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not seen[yy, xx]:
                    seen[yy, xx] = True
                    stack.append((yy, xx))
        if len(cells) <= most:
            for c in cells:
                small[c] = True
    return small


def biggest(mask: np.ndarray) -> np.ndarray:
    """mask's largest 4-connected island."""
    h, w = mask.shape
    lab = np.zeros(mask.shape, np.int32)
    best, best_n, k = 0, 0, 0
    for y0, x0 in zip(*np.nonzero(mask)):
        if lab[y0, x0]:
            continue
        k += 1
        stack, n = [(y0, x0)], 0
        lab[y0, x0] = k
        while stack:
            y, x = stack.pop()
            n += 1
            for yy, xx in ((y - 1, x), (y + 1, x), (y, x - 1), (y, x + 1)):
                if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = k
                    stack.append((yy, xx))
        if n > best_n:
            best, best_n = k, n
    return lab == best if best else mask


def grow(mask: np.ndarray, n: int) -> np.ndarray:
    for _ in range(n):
        up, dn, lf, rt = neighbours(mask, False)
        mask = mask | up | dn | lf | rt
    return mask


def on_palette(a: np.ndarray) -> float:
    """The share of opaque pixels that are exactly palette colours."""
    solid = a[..., 3] >= 128
    if not solid.any():
        return 0.0
    exact = np.all(K.PAL[K.indices(a)] == a[..., :3], axis=-1)
    return float((exact & solid).sum() / solid.sum())


def finish(src: np.ndarray, path: str = "") -> np.ndarray:
    a = src.copy()
    solid = a[..., 3] >= 128
    if on_palette(a) < 0.9:
        # painted in colours of its own (the dev house, cars): not ours to remap
        return src.copy()
    idx = K.indices(a).astype(np.int32)
    first = idx.copy()
    h, w = idx.shape
    # the outline: the darkest colours on the silhouette's edge
    up, dn, lf, rt = neighbours(solid, False)
    rim = solid & ~(up & dn & lf & rt)
    outline_cols = set(np.unique(idx[rim & (np.array([_lum(c) for c in P.COLORS])[idx] < 60)]).tolist())
    dark = np.array([_lum(c) for c in P.COLORS])[idx] < 50
    # roof
    art = a[::2, ::2]
    roof = roof_find(idx, solid)
    letters = np.zeros_like(solid)
    snow = S.roof_mask(art) if h % 2 == 0 and w % 2 == 0 else None
    if roof is not None and (snow is None or roof.sum() > 1.6 * snow.sum() * 4):
        # snow_roofs sees no roof here (a ruin, a lookout's cab), or ours ran
        # far down the walls: leave the roof as drawn
        roof = None
    if roof is None:
        # no roof: not a building (or not one this pass can read)
        return src.copy()
    elif h % 2 == 0 and w % 2 == 0:
        lt = S.lettering(art, roof[::2, ::2])
        letters = grow(np.repeat(np.repeat(lt, 2, 0), 2, 1)[:h, :w], 3) & roof
    keep = letters | dark
    idx = despeckle(idx, solid, keep)
    if roof.any():
        idx = _roof(idx, roof & ~letters, solid, S.zlib.crc32(path.encode()) % 1000)
        idx = _eave_shadow(idx, roof, solid, letters)
    out = a.copy()
    changed = idx != first
    out[..., :3] = np.where(changed[..., None], K.PAL[idx], a[..., :3])
    out = _bold_outline(out, solid, outline_cols)
    out[..., 3] = src[..., 3]
    return out


COURSE = 6   # rows per shingle course (three 16px-art pixels)
SHINGLE = 8  # a shingle's width


def _hash(x: np.ndarray, y: np.ndarray, seed: int) -> np.ndarray:
    h = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0x7FFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0x7FFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def _chimneys(roof: np.ndarray, solid: np.ndarray) -> np.ndarray:
    """Chimneys and vents stand above the roof line: narrow runs of columns
    whose top is well above their neighbours'. Returns their columns, from
    the top down a third of the roof."""
    h, w = roof.shape
    cols = np.nonzero(roof.any(axis=0))[0]
    out = np.zeros_like(roof)
    if len(cols) == 0:
        return out
    top = np.where(solid.any(axis=0), solid.argmax(axis=0), h)
    rtop = np.where(roof.any(axis=0), roof.argmax(axis=0), h)
    rbot = h - np.where(roof.any(axis=0), roof[::-1].argmax(axis=0), h)
    line = int(np.median(top[cols]))
    depth = int(np.median((rbot - rtop)[cols]))
    raised = np.zeros(w, bool)
    for x in cols:
        nb = top[max(0, x - 24):x + 25]
        raised[x] = top[x] < np.median(nb) - 3 and top[x] < line
    x = 0
    while x < w:
        if raised[x]:
            x1 = x
            while x1 + 1 < w and raised[x1 + 1]:
                x1 += 1
            if x1 - x + 1 <= max(24, len(cols) // 4):
                y1 = int(line + max(10, depth * 0.4))
                out[:y1, max(0, x - 2):x1 + 3] = True
            x = x1 + 1
        else:
            x += 1
    return out & roof


def roof_find(idx: np.ndarray, solid: np.ndarray) -> np.ndarray | None:
    """The roof: from each column's top down through the roof's material,
    over thin dark lines (course shadows) and small specks of another
    colour, to the eave, where a thick dark band or another material
    begins. The eave line is then evened out across neighbouring columns."""
    h, w = idx.shape
    lum = LUM[idx]
    cols = np.nonzero(solid.any(axis=0))[0]
    if len(cols) < 40 or solid.any(axis=1).sum() < 36:
        return None
    top = np.where(solid.any(axis=0), solid.argmax(axis=0), h)
    bottom = h - np.where(solid.any(axis=0), solid[::-1].argmax(axis=0), h)
    # the roof's material: the commonest family in the top fifth
    band = np.zeros_like(solid)
    for x in cols:
        band[top[x]:top[x] + max(4, (bottom[x] - top[x]) // 5), x] = True
    fams = FAM[idx[band & (lum >= 50)]]
    fams = fams[fams >= 0]
    if len(fams) == 0:
        return None
    main = int(np.bincount(fams).argmax())
    eave = np.full(w, -1)
    for x in cols:
        y, dark_run, other_run, last_main = top[x], 0, 0, -1
        while y < bottom[x] and solid[y, x]:
            if lum[y, x] < 50:
                dark_run += 1
                other_run = 0
            elif FAM[idx[y, x]] == main:
                dark_run = other_run = 0
                last_main = y
            else:
                other_run += 1
                dark_run = 0
            if (dark_run > 2 and last_main >= 0) or other_run > 7:
                break
            y += 1
        if last_main >= 0 and last_main - top[x] >= 6:
            eave[x] = last_main + 1
    found = eave >= 0
    if found.sum() < len(cols) * 0.5:
        return None
    smooth = eave.copy()
    for x in cols:
        nb = eave[max(0, x - 14):x + 15]
        nb = nb[nb >= 0]
        smooth[x] = int(np.median(nb)) if len(nb) else -1
    rows = np.arange(h)[:, None]
    mask = solid & (rows < smooth[None, :]) & (smooth[None, :] > 0)
    share = mask.sum() / max(1, solid.sum())
    if share < 0.1 or share > 0.8:
        return None
    return mask


def _roof(idx: np.ndarray, roof: np.ndarray, solid: np.ndarray, seed: int = 1) -> np.ndarray:
    """Repaints the roof's own material as clean shingle courses lit from
    the upper left. Pixels of another material (chimneys, dormers, signs,
    big moss clumps on a grey roof) are left as drawn."""
    lum = np.array([_lum(c) for c in P.COLORS])
    fams = FAM[idx[roof]]
    fams = fams[fams >= 0]
    if len(fams) == 0:
        return idx
    main = int(np.bincount(fams).argmax())
    run = RUN_ARR[main]
    body = roof & (FAM[idx] == main) & (lum[idx] >= 50)
    # loose specks of another material: small islands inside the roof join it
    other = roof & ~body & (lum[idx] >= 50)
    body |= islands(other, 320)
    if main == FAMILIES_ID["stone"]:
        body &= ~_chimneys(roof, solid)
    # chimneys, vents and dormers drawn inside the roof are fenced in by the
    # dark outline: only the roof's one big open plane is shingled
    body &= biggest(roof & (lum[idx] >= 50))
    if body.sum() < 60:
        return idx
    h, w = idx.shape
    steps = STEP[np.where(FAM[idx] == main, idx, run[0])]
    base = int(np.median(steps[body & (FAM[idx] == main)]))
    canvas = lum[run[min(base, len(run) - 1)]] > 170
    ys, xs = np.nonzero(body)
    y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
    yy, xx = np.mgrid[0:h, 0:w]
    yy_all = yy
    out = idx.copy()
    top_row = np.where(roof.any(axis=0), roof.argmax(axis=0), h)
    if main == FAMILIES_ID["stone"]:
        # slate and granite roofs carry stone chimneys drawn in the same
        # greys, which nothing here can tell from the roof: clear the specks
        # (moss, lichen) off, light the ridge and leave the courses as drawn
        sweep = islands(roof & ~(FAM[idx] == main) & (lum[idx] >= 50), 150)
        out = idx.copy()
        ys, xs = np.nonzero(sweep)
        for y, x in zip(ys, xs):
            for dy, dx in ((-1, 0), (-2, 0), (0, -1), (0, 1), (1, 0), (-3, 0), (0, -2), (0, 2), (-4, 0), (2, 0)):
                yy, xx2 = y + dy, x + dx
                if 0 <= yy < h and 0 <= xx2 < w and roof[yy, xx2] and not sweep[yy, xx2] and FAM[idx[yy, xx2]] == main:
                    out[y, x] = idx[yy, xx2]
                    break
        top_row = np.where(roof.any(axis=0), roof.argmax(axis=0), h)
        first = (yy_all == top_row[None, :]) & roof & (FAM[out] == main)
        return shift(out, first, 1)
    if canvas:
        # canvas keeps its own drape and sag: only the eave below is finished
        return idx
    if True:
        course = (yy - y0) // COURSE
        inrow = (yy - y0) % COURSE
        off = (course % 2) * (SHINGLE // 2)
        shingle = (xx - x0 + off) // SHINGLE
        inx = (xx - x0 + off) % SHINGLE
        # light: per shingle, from the upper left, no dither
        cx = (shingle * SHINGLE - off + SHINGLE / 2) / max(1, x1 - x0)
        cy = (course * COURSE + COURSE / 2) / max(1, y1 - y0)
        t = 0.6 * cx + 0.4 * cy
        light = np.where(t < 0.3, 1, np.where(t > 0.72, -1, 0))
        n = _hash(shingle, course, seed)
        tone = base + light + np.where(n < 0.18, -1, 0) + np.where(n > 0.88, 1, 0)
        tone = tone + np.where(inrow == 0, 1, 0)                     # the lit butt of the course above
        tone = tone - np.where(inrow == COURSE - 1, 2, 0)            # shadow under each course
        tone = tone - np.where((inx == 0) & (inrow < COURSE - 1), 1, 0)   # the gap between shingles
        tone = tone + np.where((inx == 1) & (inrow == 0), 1, 0)
    # the ridge catches the sky; the roof's side edges are lit or shaded
    first = yy == top_row[None, :]
    second = yy == top_row[None, :] + 1
    tone = tone + np.where(first, 2, 0) + np.where(second, 1, 0)
    pl = np.pad(body, 1)
    left_edge = body & ~pl[1:-1, :-2]
    right_edge = body & ~pl[1:-1, 2:]
    tone = tone + left_edge.astype(int) - right_edge.astype(int)
    tone = np.clip(tone, 1, len(run) - 1)
    out = np.where(body, run[tone], out)
    # the eave: a lit fascia board over a dark drip line
    low = roof & ~np.pad(roof, ((0, 1), (0, 0)))[1:] & np.pad(solid, ((0, 1), (0, 0)))[1:]
    over = np.zeros_like(low)
    over[:-1] = low[1:]
    fam_ok = FAM[out] == main
    out = np.where(low & fam_ok, run[0], out)
    out = np.where(over & roof & fam_ok, run[np.clip(base + 1, 0, len(run) - 1)], out)
    return out


def _eave_shadow(idx: np.ndarray, roof: np.ndarray, solid: np.ndarray, letters: np.ndarray) -> np.ndarray:
    """A cool shadow under the eave, three pixels deep, fading out."""
    h, w = idx.shape
    low = roof & ~np.pad(roof, ((0, 1), (0, 0)))[1:]
    lum = np.array([_lum(c) for c in P.COLORS])
    out = idx.copy()
    for depth, d in ((1, -2), (2, -1), (3, -1)):
        m = np.zeros_like(roof)
        m[depth:] = low[:-depth]
        m &= solid & ~roof & ~letters & (lum[idx] >= 50)
        out = shift(out, m, d)
    return out


def _bold_outline(a: np.ndarray, solid: np.ndarray, outline_cols: set) -> np.ndarray:
    """Thickens the outline inward by one pixel wherever the silhouette's
    edge is a dark outline pixel, in that pixel's colour."""
    idx = K.indices(a).astype(np.int32)
    is_out = np.isin(idx, np.array(sorted(outline_cols) or [-5])) & solid
    up, dn, lf, rt = neighbours(solid, False)
    edge = solid & ~(up & dn & lf & rt) & is_out
    out = a.copy()
    p = np.pad(edge, 1)
    pi = np.pad(idx, 1)
    for (sy, sx) in ((0, 1), (2, 1), (1, 0), (1, 2)):
        # the pixel inward of an outline pixel (the outline is on its sy,sx side)
        src_edge = p[sy:sy + a.shape[0], sx:sx + a.shape[1]]
        src_idx = pi[sy:sy + a.shape[0], sx:sx + a.shape[1]]
        m = src_edge & solid & ~edge & (np.array([_lum(c) for c in P.COLORS])[idx] >= 50)
        out[..., :3] = np.where(m[..., None], K.PAL[src_idx], out[..., :3])
        edge = edge | m
    return out


# ------------------------------------------------------------------ which

# Buildings: where snow_roofs would cap a roof, but for ruins (no roof to
# shingle; snow_roofs mistakes their top courses for one).
SKIP = ["great_sierra_cabin", "hotel_ruin",
        # and the props and trees that share the buildings' folders
        "krummholz", "mist_", "giant", "jeffrey", "fir_", "snag", "chair", "planter", "stump", "cooler", "woodpile",
        "hay_", "tailings", "helicopter", "windsock", "headstone", "cairn", "crash_pad", "duff", "slackline",
        "bell", "triangle", "fountain", "viewer", "lamp", "pump", "bear_box", "foods", "mine_shaft", "kiosk",
        "lift_tower", "roundhouse", "pizza_deck", "chuckah", "umacha", "sar_cache", "freight"]


# Buildings snow_roofs leaves alone by name ("hotel" there means its ruin).
ALSO: list[str] = []


def wanted(path: str) -> bool:
    if S.painted(path):
        return False
    if any(path.replace(os.sep, "/").endswith(a) for a in ALSO):
        return True
    return S.capped(path) and not any(k in os.path.basename(path) for k in SKIP)


def all_files() -> list[str]:
    files = []
    for d in S.DIRS:
        files += sorted(glob.glob(os.path.join(ROOT, S.SPRITES, d, "*.png")))
    return [f for f in files if wanted(f)]


def sha(a: np.ndarray) -> str:
    return hashlib.sha1(a.tobytes() + str(a.shape).encode()).hexdigest()[:16]


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--preview")
    ap.add_argument("--force", action="store_true", help="finish even pictures already finished")
    ap.add_argument("files", nargs="*")
    o = ap.parse_args()
    files = [os.path.abspath(f) for f in o.files] + (all_files() if o.all else [])
    done = json.load(open(DONE_FILE)) if os.path.exists(DONE_FILE) else {}
    pairs = []
    n = 0
    for f in files:
        rel = os.path.relpath(f, ROOT)
        src = np.array(Image.open(f).convert("RGBA"))
        if max(src.shape[:2]) > 640 or src.shape[0] % 2 or src.shape[1] % 2:
            continue
        if not o.force and done.get(rel) == sha(src):
            continue
        out = finish(src, rel)
        if o.preview:
            pairs.append((src, out))
            continue
        if (out != src).any():
            Image.fromarray(out, "RGBA").save(f, optimize=True)
            n += 1
        done[rel] = sha(out)
    if o.preview:
        S_preview(pairs, o.preview)
        return
    with open(DONE_FILE, "w") as fh:
        json.dump(dict(sorted(done.items())), fh, indent=0)
        fh.write("\n")
    print("finished", n, "pictures")


def S_preview(pairs, out: str) -> None:
    W = 2400
    x = y = rowh = 0
    pos = []
    for s, _o in pairs:
        cw = s.shape[1] * 2 + 12
        if x + cw > W:
            x, y, rowh = 0, y + rowh + 10, 0
        pos.append((x, y))
        x += cw + 10
        rowh = max(rowh, s.shape[0])
    sheet = Image.new("RGBA", (W, y + rowh + 4), (112, 140, 84, 255))
    for (s, o_), (px, py) in zip(pairs, pos):
        sheet.alpha_composite(Image.fromarray(s, "RGBA"), (px, py))
        sheet.alpha_composite(Image.fromarray(o_, "RGBA"), (px + s.shape[1] + 6, py))
    sheet.save(out)


if __name__ == "__main__":
    main()
