"""Bakes the Blender people. See README.md here for the setup.

  python tools/blender/people/bake.py faces LOOKS.json OUT_DIR [ids...]

faces: every portrait of everyone in LOOKS.json (dump_looks.gd) as a strip of
160x160 faces in PortraitPainter's order (each mood still, then blinking, then
talking), OUT_DIR/<id>.png. The pictures aren't in color yet: red is the part
(parts.py), green the tone, blue how near. PersonBake colors them from the
look (tools/npcgen/portraits.gd with FACES_DIR=OUT_DIR). One process a core:
SHARE=0/3, SHARE=1/3, ... splits the list.

  python tools/blender/people/bake.py kit assets/sprites/player_kit/portrait [names...]

  python tools/blender/people/bake.py sheets assets/sprites/player_kit/figure [names...]

sheets: the walking figure in layers (body.py, heads.py): each top and each
kind of legs in every pose, and the heads, hats and packs that ride on them.

kit: the player's portrait in layers (Kit), which the game puts together for
the look you choose.
"""
from __future__ import annotations

import json
import os
import sys
import time

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast  # noqa: E402
import clothes as C  # noqa: E402
import head as D  # noqa: E402
import human as H  # noqa: E402
import pixels  # noqa: E402
import portrait as P  # noqa: E402
from parts import *  # noqa: E402,F403

MOODS = ["neutral", "happy", "sad", "surprised", "laugh", "thinking", "stern"]
FRAMES = ["still", "blink", "talk"]
## Where the face is in a portrait: all that changes from mood to mood, and
## all that a blink changes.
FACE = (36, 36, 124, 132)
EYES = (44, 44, 116, 80)


def encode(part, tone, near=None):
    """The three numbers of each pixel as a picture."""
    near = np.zeros(part.shape) if near is None else near
    b = np.where(part > 0, np.clip(np.rint(128 + near * 20), 1, 255), 0)
    return np.stack([part, np.where(part > 0, tone, 0), b], -1).astype(np.uint8)


def style_of(look):
    """The look's hair, beard, hat and top, as this side names them."""
    hat = look.get("hat", "none")
    beard = look.get("beard", "none")
    hair = "waves" if look.get("waves") else look.get("hair_style", "short")
    return dict(hair=hair, beard=beard if beard in ("mustache", "goatee", "short", "long", "none") else "short",
                hat="none" if hat in ("", "none") else hat, top=look.get("top_style", "shirt"))


def dress(sc, look, body, bare=False):
    """Everything on the shoulders and chest."""
    s = style_of(look)
    pc = C.top(s["top"], body, bare=bare)
    d = C.Drape(pc[0])
    if look.get("pack", "none") != "none":
        pc += C.pack_straps(d, pc[0])
    if "apron" in look:
        pc += C.apron(d, pc[0])
    if "bandana" in look:
        pc += C.bandana(body)
    for k in ("badge", "patch", "corsage"):
        if look.get(k):
            pc += C.pins(k, d)
    if bare:
        f, _, y = D._faces()
        x = np.abs(D._plain()[f][:, :, 0]).mean(1)
        pc.append((body, f[(y < 5.2) & (x > 0.9)].tolist(), SKIN, None, 1))
    P.add_pieces(sc, pc)


def faces(sc, who, look, moods=None):
    s = style_of(look)
    face = cast.face(who, look)
    body = D.person(face)
    P.build(face)
    sc.clear()
    for v, f, p in D.hair(s["hair"], s["hat"] not in D.OPEN):
        sc.add(P.place(v), f, p, v)
    if s["hat"] != "none":
        for v, f, p, sub in D.hat(s["hat"]):
            sc.add(P.place(v), f, p, v, subdiv=sub)
    kind = "aviators" if "aviators" in look else "shades" if look.get("glasses") and "shades" in look or "shades" in look else "round" if look.get("glasses") else None
    if kind:
        for piece in D.glasses(kind):
            sc.add(P.place(piece[0]), piece[1], piece[2], piece[0], subdiv=piece[3] if len(piece) > 3 else 0)
    bare = "sleeve" in look and look.get("sleeve") == look.get("skin")
    dress(sc, look, body, bare)
    still = len(sc.obs)
    out, whole = [], None
    for frame in FRAMES:
        for mood in moods or MOODS:
            real = "happy" if mood == "neutral" and look.get("grin") else mood
            sc.clear(still)
            v = P.add_head(sc, body, real, frame)
            for vv, f, p in D.beard(s["beard"], v):
                sc.add(P.place(vv), f, p, vv)
            x0, y0, x1, y1 = box = FACE if whole is not None else (0, 0, P.SIZE, P.SIZE)
            if s["beard"] == "long" and whole is not None:
                y1 = P.SIZE
                box = (x0, y0, x1, y1)
            sc.border(*box)
            got = [np.array(a) for a in sc.render()]
            if whole is None:
                whole = got
            else:
                n = sc.ss
                full = [a.copy() for a in whole]
                for a, g in zip(full, got):
                    a[y0 * n:y1 * n, x0 * n:x1 * n] = g[y0 * n:y1 * n, x0 * n:x1 * n]
                got = full
            lum, part, bind, near = got
            part, lum = P.paint_face(part, bind, lum, face["gender"] if face["age"] > 0.3 else 0.5)
            part, lum = C.marks(part, bind, lum, s["top"], tattoos="tattoos" in look)
            p, t, z = pixels.reduce(part, lum, near, sc.ss, depth=True)
            if look.get("lashes"):
                p, t = P.lashes(p, t, frame == "blink")
            out.append(with_alpha(encode(*P.teeth(p, t), z)))
    return np.concatenate(out, 1)


TOPS = ("shirt", "plaid", "stripes", "sweater", "vest", "jacket", "coat", "suspenders", "puffy", "blouse", "vneck", "shawl")
HAIRS = ("short", "long", "braid", "bun", "wild", "bald", "balding")
BEARDS = ("mustache", "goatee", "short", "long")
HATS = ("wide", "campaign", "fedora", "bowler", "top", "cowboy", "cap", "painter_cap", "beanie", "toboggan", "helmet", "headband", "scarf",
        "bucket", "toque", "bonnet", "headphones", "trapper", "tassel", "crown")


class Kit:
    """The player's portrait in layers, one picture a piece of clothing, a
    hat, a head of hair, so the game can put any of them together. Each is
    rendered on the player's own head and shoulders, and holds the piece where
    it shows, and (part 0) how many tones its shadow takes off what it falls on.
    """

    def __init__(self, sc, dst):
        self.sc, self.dst = sc, dst
        self.body = D.person(cast.face("player"))
        P.build({})
        self.bare = {}
        os.makedirs(dst, exist_ok=True)

    def head(self, mood, frame):
        return P.add_head(self.sc, self.body, mood, frame)

    def shot(self, mood="neutral", frame="still", pieces=None):
        """[param pieces](head as it is in this mood) adds what's layered."""
        self.sc.clear()
        v = self.head(mood, frame)
        if pieces:
            pieces(v)
        return self.sc.render()

    def base(self, mood="neutral", frame="still"):
        if (mood, frame) not in self.bare:
            lum, part, bind, near = self.shot(mood, frame)
            part, lum = P.paint_face(part, bind, lum)
            p, t, z = pixels.reduce(part, lum, near, P.SS, depth=True)
            self.bare[mood, frame] = lum, part, near, (*P.teeth(p, t), z)
        return self.bare[mood, frame]

    def layer(self, pieces, top=None, mood="neutral", frame="still"):
        lum0, part0, near0, small0 = self.base(mood, frame)
        lum, part, bind, near = self.shot(mood, frame, pieces)
        mine = (part > 0) & ((part0 == 0) | (near > near0 + 0.004))
        if top:
            part, lum = C.marks(part, bind, lum, top)
        own = np.where(mine, part, 0)
        p, t, z = pixels.reduce(own, lum, near, P.SS, depth=True)
        # what's left of the bare head and how much darker it got
        lum2 = np.where(mine, lum0, lum)
        _, t2 = pixels.reduce(part0, lum2, near0, P.SS)
        fell = np.clip(small0[1] - t2, 0, 6) * (small0[0] > 0) * (p == 0)
        fell = np.where(pixels.median_filter(fell, 3) > 0, fell, 0)
        out = encode(p, t, z)
        out[..., 1] = np.where(p > 0, out[..., 1], fell)
        return with_alpha(out)

    def save(self, name, pics):
        Image.fromarray(np.concatenate(pics, 1)).save(os.path.join(self.dst, name + ".png"))
        print(name, flush=True)


def with_alpha(rgb):
    return np.dstack([rgb, np.where(rgb[..., :2].any(-1), 255, 0).astype(np.uint8)])


def add_all(sc, pieces):
    for piece in pieces:
        v, f, p = piece[:3]
        sc.add(P.place(v), f, p, v, subdiv=piece[3] if len(piece) > 3 else 0)


def kit_jobs(k):
    """{name: how to make it} of every layer."""
    sc = k.sc
    jobs = {"face": lambda: [with_alpha(encode(*k.base(m, f)[3])) for f in FRAMES for m in MOODS]}
    for h in HAIRS:
        jobs["hair_" + h] = lambda h=h: [k.layer(lambda v: add_all(sc, D.hair(h, under))) for under in (False, True)]
    for b in BEARDS:
        jobs["beard_" + b] = lambda b=b: [k.layer(lambda v: add_all(sc, D.beard(b, v)), None, m, f) for f in FRAMES for m in MOODS]
    for h in HATS:
        jobs["hat_" + h] = lambda h=h: [k.layer(lambda v: add_all(sc, D.hat(h)))]
    for g in ("round", "shades", "aviators"):
        jobs["glasses_" + g] = lambda g=g: [k.layer(lambda v: add_all(sc, D.glasses(g)))]
    for t in TOPS:
        jobs["top_" + t] = lambda t=t: [k.layer(lambda v: P.add_pieces(sc, C.top(t, k.body)), t)]
    shirt = C.top("shirt", k.body)
    d = C.Drape(shirt[0])
    more = {"straps": lambda: C.pack_straps(d, shirt[0]), "apron": lambda: C.apron(d, shirt[0]), "bandana": lambda: C.bandana(k.body)}
    more.update({p: (lambda p=p: C.pins(p, d)) for p in ("badge", "patch", "corsage")})
    for name, make in more.items():
        jobs[name] = lambda make=make: [k.layer(lambda v: P.add_pieces(sc, make()))]
    return jobs


# ----------------------------------------------------------- walking sheets

FIGURES = ["top_" + t for t in TOPS] + ["legs", "skirt", "coat"]


def code(p, t, z):
    """As [method encode], for the little figures: near is in sixths of a
    pixel."""
    b = np.where(p > 0, np.clip(np.rint(128 + z * 6), 1, 255), 0)
    return with_alpha(np.stack([p, np.where(p > 0, t, 0), b], -1).astype(np.uint8))


def sheets(dst, names):
    import body as B
    os.makedirs(dst, exist_ok=True)
    for name in names:
        t = time.time()
        if name == "worn":
            for k, got in B.worn().items():
                Image.fromarray(code(*got)).save(os.path.join(dst, k + ".png"))
        elif name == "heads":
            import heads
            for k, a in heads.heads().items():
                Image.fromarray(a).save(os.path.join(dst, k + ".png"))
        else:
            Image.fromarray(code(*B.figures(name))).save(os.path.join(dst, name + ".png"))
        print(f"{name} {time.time() - t:.0f}s", flush=True)


def main():
    if sys.argv[1] == "sheets":
        i, n = (int(a) for a in os.environ.get("SHARE", "0/1").split("/"))
        sheets(sys.argv[2], sys.argv[3:] or (FIGURES + ["worn", "heads"])[i::n])
        return
    if sys.argv[1] == "kit":
        k = Kit(P.new_scene(), sys.argv[2])
        jobs = kit_jobs(k)
        i, n = (int(a) for a in os.environ.get("SHARE", "0/1").split("/"))
        for name in (sys.argv[3:] or list(jobs)[i::n]):
            k.save(name, jobs[name]())
        return
    what, src, dst = sys.argv[1:4]
    looks = json.load(open(src))
    ids = sys.argv[4:] or list(looks)
    i, n = (int(a) for a in os.environ.get("SHARE", "0/1").split("/"))
    sc = P.new_scene()
    moods = os.environ.get("MOODS", "").split(",") if os.environ.get("MOODS") else None
    for who in ids[i::n]:
        path = os.path.join(dst, who + ".png")
        os.makedirs(os.path.dirname(path), exist_ok=True)
        t = time.time()
        Image.fromarray(faces(sc, who, looks[who], moods)).save(path)
        print(f"{who} {time.time() - t:.0f}s", flush=True)


if __name__ == "__main__":
    main()
