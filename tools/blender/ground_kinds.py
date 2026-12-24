"""The kinds of ground ground_model.py can build, one function each. Every one
lays out the lie of the land and scatters what lies or grows on it.
"""

import math

import numpy as np

import ground_model as G

N = 1024


def step(a, lo, hi):
    t = np.clip((a - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def turn(rng, m):
    return rng.uniform(0, 2 * math.pi, m)


def flat(rng, m, tip=0.25):
    return np.stack([rng.normal(0, tip, m), rng.normal(0, tip, m), turn(rng, m)], 1)


def pebbles(rng, z, count, where=None, size=(1.3, 3.2), kind="pebble", lift=0.0, shade=0.62, rough=0.12):
    protos = [G.stone(rng, rng.integers(0, 9), rough, 0.62, G.material(kind, shade * s)) for s in (0.75, 0.9, 1.0, 1.0, 1.15, 1.3)]
    p = G.spots(len(z), count, rng, where)
    s = size[0] + (size[1] - size[0]) * rng.random(len(p)) ** 2.2
    G.scatter(protos, p, z, s, flat(rng, len(p)), n=len(z), lift=lift)


def grass(rng, z, clump, tall, count, blades=8, spread=5.0, wide=1.9, seeds=0.0, bright=0.7, mat=0.5, hummocks=1.0):
    """A close mat of short turf, calm to look at, and taller tufts standing
    in it where [clump] runs high. The light is hazy, or the blades' shadows
    would streak the whole meadow."""
    G.haze()
    hum = np.maximum(G.noise(N, 9, rng), -0.3) * 1.5 + np.maximum(G.noise(N, 22, rng), -0.2) * 1.6
    G.ground(z + hum * hummocks, shade=mat, step=1)
    short = G.blades("ground", bright * 0.85, tall * 0.5)
    low = [G.tuft(rng, 4, tall * 0.5, spread * 0.8, wide * 0.8, short) for _ in range(12)]
    p = G.spots(len(z), count, rng, np.clip(clump + 0.12, 0, 1))
    G.scatter(low, p, z, rng.uniform(0.7, 1.2, len(p)), rng.normal(0, 0.5, len(p)), n=len(z))
    high = [G.tuft(rng, blades, tall, spread, wide, G.blades("ground", bright, tall),
                   G.material("seed") if rng.random() < seeds else None) for _ in range(16)]
    p = G.spots(len(z), count // 2, rng, clump ** 1.5)
    G.scatter(high, p, z, rng.uniform(0.7, 1.2, len(p)), rng.normal(0, 0.5, len(p)), n=len(z))


def clumps(rng, size=70, cut=0.1, gain=1.3, top=0.9):
    return np.clip((G.fbm(N, size, rng) - cut) * gain, 0.02, top)


def meadow(rng):
    z = G.fbm(N, 150, rng) * 7
    grass(rng, z, clumps(rng, 80, -0.05, 1.0), 24, 34000, bright=1.0, mat=0.44, seeds=0.3)


def sedge(rng):
    z = G.fbm(N, 110, rng) * 5 + np.maximum(G.noise(N, 26, rng), 0) * 4
    grass(rng, z, clumps(rng, 50, -0.3, 1.1), 27, 34000, blades=10, spread=6.5, mat=0.42)


def alpine(rng):
    z = G.fbm(N, 130, rng) * 7
    grass(rng, z, clumps(rng, 54, 0.0, 1.0), 15, 32000, blades=7, spread=4.4, wide=1.7, bright=1.0, mat=0.44, seeds=0.2)


def lawn(rng):
    grass(rng, G.fbm(N, 170, rng) * 4, clumps(rng, 40, 0.3, 0.7), 9, 26000, blades=5, spread=3.0, wide=1.6, bright=0.9, hummocks=0.45)


def straw(rng):
    z = G.fbm(N, 130, rng) * 6
    grass(rng, z, clumps(rng, 64, -0.15, 1.1), 25, 30000, blades=8, spread=9.0, wide=1.6, bright=1.0, mat=0.44, seeds=0.35)
    pebbles(rng, z, 500)


def litterfall(rng, z, count, long, fan, wide, clump, bundle=3, shade=0.62):
    protos = [G.needles(rng, bundle, long, fan, wide, G.material("ground", shade * s)) for s in (0.72, 0.85, 1.0, 1.0, 1.12, 1.25) for _ in range(3)]
    p = G.spots(len(z), count, rng, clump)
    G.scatter(protos, p, z, rng.uniform(0.8, 1.15, len(p)), flat(rng, len(p), 0.12), n=len(z), lift=0.2)


def things(rng, z, protos, count, scale=(0.85, 1.15), where=None, tip=0.1, lift=0.0):
    p = G.spots(len(z), count, rng, where)
    G.scatter(protos, p, z, rng.uniform(*scale, len(p)), flat(rng, len(p), tip), n=len(z), lift=lift)


def duff(rng):
    z = G.fbm(N, 90, rng) * 5 + G.noise(N, 14, rng) * 0.7
    G.ground(z, shade=0.46)
    clump = clumps(rng, 48, -0.3, 0.9, 1.0)
    litterfall(rng, z, 95000, 8.5, 0.18, 0.9, clump)
    things(rng, z, [G.cone(rng, 7.5, 5.5, G.material("cone")) for _ in range(5)], 330)
    things(rng, z, [G.stick(rng, rng.uniform(14, 26), 1.7, G.material("twig"), rng.integers(1, 3)) for _ in range(9)], 380)
    pebbles(rng, z, 420)


def needles(rng):
    z = G.fbm(N, 120, rng) * 4 + G.noise(N, 14, rng) * 0.25
    G.ground(z, shade=0.5)
    litterfall(rng, z, 60000, 8, 0.25, 1.0, clumps(rng, 48, -0.2, 0.8), bundle=2)
    things(rng, z, [G.cone(rng, 4.5, 4, G.material("cone")) for _ in range(5)], 420)
    things(rng, z, [G.stick(rng, rng.uniform(10, 20), 1.5, G.material("twig"), rng.integers(1, 3)) for _ in range(9)], 330)
    pebbles(rng, z, 1900)


def firduff(rng):
    z = G.fbm(N, 80, rng) * 5 + G.noise(N, 13, rng) * 1.6
    G.ground(z, shade=0.44)
    litterfall(rng, z, 70000, 6, 0.6, 1.0, clumps(rng, 44, -0.3, 0.9), bundle=3)
    things(rng, z, [G.cone(rng, 11, 6.5, G.material("cone")) for _ in range(5)], 260)
    things(rng, z, [G.stick(rng, rng.uniform(18, 46), 2.2, G.material("twig"), rng.integers(1, 4)) for _ in range(12)], 420)
    things(rng, z, [G.tuft(rng, 7, 3.2, 2.6, 1.1, G.material("wolf")) for _ in range(6)], 380)
    pebbles(rng, z, 420)


def litter(rng):
    z = G.fbm(N, 120, rng) * 4 + G.noise(N, 14, rng) * 0.25
    G.ground(z, shade=0.45)
    where = clumps(rng, 52, -0.35, 0.9, 1.0)
    things(rng, z, [G.leaf(rng, 7, 7, G.material("ground", s)) for s in (0.36, 0.44, 0.52, 0.6, 0.6, 0.7, 0.8, 0.9)], 46000, where=where, tip=0.35)
    things(rng, z, [G.leaf(rng, 7, 7, G.material("leaf", s)) for s in (0.5, 0.6, 0.7)], 3200, where=where, tip=0.35, lift=1.0)
    things(rng, z, [G.stick(rng, rng.uniform(12, 26), 1.6, G.material("twig"), 2) for _ in range(8)], 300)


def crumbs(rng, z, count, where=None, size=(0.9, 2.0)):
    pebbles(rng, z, count, where, size, "ground", shade=0.6)


def soil(rng):
    z = G.fbm(N, 110, rng) * 5 + G.noise(N, 9, rng) * 0.3
    G.ground(z, shade=0.55)
    crumbs(rng, z, 9000, clumps(rng, 40, -0.1, 1.0))
    things(rng, z, [G.leaf(rng, 4.4, 0, G.material("manz", s)) for s in (0.5, 0.65)], 2200, where=clumps(rng, 60, 0.1, 1.2), tip=0.3, lift=0.4)
    things(rng, z, [G.stick(rng, rng.uniform(8, 18), 1.4, G.material("twig"), 1) for _ in range(6)], 420)
    pebbles(rng, z, 2400, clumps(rng, 60, 0.0, 1.2))


def camp(rng):
    z = G.fbm(N, 130, rng) * 3.5 + G.noise(N, 16, rng) * 0.2
    # boots have been over it: shallow prints, softened
    p = rng.uniform(0, N, (110, 2))
    ys, xs = np.mgrid[-7:8, -7:8]
    for (x, y), a in zip(p, turn(rng, len(p))):
        u, v = xs * math.cos(a) + ys * math.sin(a), -xs * math.sin(a) + ys * math.cos(a)
        z[(ys + int(y)) % N, (xs + int(x)) % N] -= np.clip(1.4 - np.hypot(u / 5.2, v / 2.2), 0, 0.6) * 1.8
    G.ground(z, shade=0.6, step=1)
    crumbs(rng, z, 9000, clumps(rng, 40, 0.0, 0.9))
    litterfall(rng, z, 3000, 7, 0.2, 1.0, clumps(rng, 50, 0.1, 1.0), shade=0.42)
    pebbles(rng, z, 1700, clumps(rng, 60, 0.0, 1.2))


def trail(rng):
    """Packed decomposed granite: grit, scuffs and a few stones worn flush."""
    z = G.fbm(N, 100, rng) * 2.6 + G.noise(N, 10, rng) * 0.22
    G.ground(z, shade=0.62, step=1)
    crumbs(rng, z, 11000, clumps(rng, 36, -0.1, 0.9), (0.8, 1.7))
    pebbles(rng, z, 2300, clumps(rng, 50, 0.0, 1.2), (1.2, 3.4), lift=-0.4)


def sand(rng):
    """Granite sand: a lag of gravel and cobbles in places, faint ripples."""
    ys, xs = np.mgrid[0:N, 0:N] * (2 * math.pi / N)
    bend = G.fbm(N, 120, rng)
    ripple = np.sin(xs * 17 + ys * 92 + bend * 9) * np.clip(G.fbm(N, 170, rng) * 1.4, 0, 1)
    z = G.fbm(N, 130, rng) * 5 + ripple * 1.1 + G.noise(N, 9, rng) * 0.5
    G.ground(z, shade=0.62)
    lag = np.clip((G.fbm(N, 90, rng) - 0.05) * 1.3, 0.03, 1)
    crumbs(rng, z, 16000, lag, (0.8, 1.6))
    pebbles(rng, z, 11000, lag, (1.1, 3.4))
    pebbles(rng, z, 800, lag, (4, 8.5), rough=0.2, lift=0.6)


def grus(rng):
    """Granite rotted to coarse gravel where it lies, away from any water."""
    z = G.fbm(N, 120, rng) * 4 + G.noise(N, 12, rng) * 0.3
    G.ground(z, shade=0.62)
    lag = clumps(rng, 60, -0.35, 0.9, 1.0)
    crumbs(rng, z, 30000, lag, (0.9, 1.9))
    pebbles(rng, z, 9000, lag, (1.1, 3.0))
    pebbles(rng, z, 260, lag, (3.5, 7), rough=0.2, lift=0.5)
    things(rng, z, [G.stick(rng, rng.uniform(8, 18), 1.4, G.material("twig"), 1) for _ in range(6)], 130)


def cobbles(rng):
    """The bed of the river: water-worn stones of every size, close packed."""
    z = G.fbm(N, 140, rng) * 6
    G.ground(z, shade=0.45)
    for count, size, lift in ((90000, (2.0, 4.2), -0.6), (26000, (4, 8), 0.2), (2600, (8, 15), 1.0)):
        protos = [G.stone(rng, 0, 0.12, 0.5, G.material("ground", s), 3) for s in (0.36, 0.45, 0.54, 0.62, 0.72, 0.84)]
        p = G.spots(len(z), count, rng, clumps(rng, 90, -0.4, 0.9, 1.0))
        G.scatter(protos, p, z, rng.uniform(*size, len(p)), flat(rng, len(p), 0.15), n=len(z), lift=lift)


def blocks(rng, z, count, size, flatten, where=None, sink=0.3, shades=(0.5, 0.58, 0.64, 0.7, 0.78)):
    protos = [G.stone(rng, rng.integers(9, 15), 0.03, flatten * rng.uniform(0.8, 1.2), G.material("ground", s), 4) for s in shades for _ in range(4)]
    p = G.spots(len(z), count, rng, where)
    s = size[0] + (size[1] - size[0]) * rng.random(len(p)) ** 2
    G.scatter(protos, p, z, s, flat(rng, len(p), 0.3), n=len(z), lift=float(np.mean(size)) * flatten * (0.5 - sink))


def talus(rng):
    z = G.fbm(N, 120, rng) * 10
    G.ground(z, shade=0.36)
    near = clumps(rng, 90, -0.25, 1.2, 1.0)
    blocks(rng, z, 16000, (2.5, 6), 0.7, near)
    blocks(rng, z, 5200, (6, 13), 0.7, near)
    blocks(rng, z, 1500, (12, 27), 0.72, None, 0.2)


def fellfield(rng):
    """Frost-shattered plates lying on grit, coarse in stripes."""
    z = G.fbm(N, 130, rng) * 3.2
    G.ground(z, shade=0.5)
    coarse = np.clip((G.fbm(N, 64, rng) + 0.1) * 1.4, 0.05, 1)
    crumbs(rng, z, 12000, None, (0.9, 2.0))
    blocks(rng, z, 9000, (2.4, 5.5), 0.42, np.clip(coarse + 0.12, 0, 1))
    blocks(rng, z, 2700, (5, 13), 0.4, coarse)


GRANITE = 2048


def joint_set(n, ax, ay, rng, keep, warp):
    """Parallel cracks that wrap: ax and ay whole numbers of them across and
    down. Returns how near each pixel is to one (1 on it)."""
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    u = (xs * ax + ys * ay) / n + warp * math.hypot(ax, ay) / n
    count = math.gcd(int(ax), int(ay))
    line = np.floor(u).astype(int)
    off = rng.uniform(0.2, 0.8, 997)[line % max(math.gcd(ax, ay), 1)] if count > 1 else 0.5
    d = np.abs(u - line - off) * n / math.hypot(ax, ay)
    return np.clip(1.6 - d, 0, 1) * (G.fbm(n, 170, rng) > keep)


def granite(rng):
    """Glaciated bedrock: long swells, sheets peeling off in broken lips,
    joints with gravel in them, polished and weathered patches."""
    n = GRANITE
    far = G.fbm(n, 420, rng)
    z = far * 34 + G.noise(n, 110, rng) * 5
    rag = G.noise(n, 34, rng) * 0.09 + G.noise(n, 9, rng) * 0.03
    lay = far * 2.6 + G.noise(n, 230, rng) * 0.8 + rag
    live = step(G.fbm(n, 190, rng), -0.25, 0.35)
    for k in range(-4, 5):
        z += step(lay, k * 0.62, k * 0.62 + 0.035) * 6.5 * live
    crack = np.zeros((n, n), np.float32)
    warp = G.fbm(n, 330, rng) * 34 + G.noise(n, 14, rng) * 1.6
    for ax, ay, keep in ((14, 7, 0.02), (-6, 16, 0.12), (3, -9, 0.25)):
        crack = np.maximum(crack, joint_set(n, ax, ay, rng, keep, warp))
    z -= crack * 4.5
    # pans the frost and rain have hollowed
    ys, xs = np.mgrid[-24:25, -24:25].astype(np.float32)
    for x, y in rng.uniform(0, n, (70, 2)):
        r = rng.uniform(8, 20)
        z[(ys.astype(int) + int(y)) % n, (xs.astype(int) + int(x)) % n] -= step(1.15 - np.hypot(xs / r, ys / r / 0.7), 0, 0.35) * 3.2
    grain = G.noise(n, 4, rng) * 0.32 + G.noise(n, 11, rng) * 0.5
    polish = step(G.fbm(n, 150, rng), 0.25, 0.4)
    z += grain * (1 - 0.8 * polish)
    old = step(G.fbm(n, 210, rng) + rag * 2, 0.3, 0.42)
    stain = 1 + polish * 0.2 - old * 0.22 - crack * 0.4
    G.ground(z, shade=0.6, step=2, stain=stain)
    low = np.clip(np.maximum(crack, step(-G.fbm(n, 120, rng), 0.55, 0.8) * 0.7), 0.004, 1)
    pebbles(rng, z, 60000, low, (0.9, 2.2), "grus")
    pebbles(rng, z, 9000, np.clip(low, 0.02, 1), (1.6, 4.5), "ground", shade=0.6)
    blocks(rng, z, 90, (6, 15), 0.6, None, 0.1)


KINDS = {f.__name__: f for f in (meadow, sedge, alpine, lawn, straw, duff, needles, firduff, litter, soil, camp, trail, sand, grus, cobbles, talus, fellfield, granite)}
