"""The gear of the camp games: the volleyball and its net, the flying disc,
the milk crate and the score slate."""

import math

from mini_mules import shades
from pixel_scene import INK, Scene

POLE = ["4a3420", "6e5030", "8f6d45", "b28e60", "d0ae80", "ead0a4"]
CORD = ["8a8068", "b2a888", "d6cdb0", "eee6cc", "fbf6e4"]
BALL = ["8f8494", "b3a8b0", "d6ccc8", "eee6da", "fffaf0"]
RED = ["5e1a1e", "8a2424", "b8342c", "d85440"]


def ball(turn):
    """The ball [turn] of the way round, 24 x 24: three panels to a side."""
    s = Scene(24, 24, 100, (12, 12), 0)
    s.ball((0, 0, 0), 0.105, s.mat(BALL), detail=4)
    seam = s.mat(RED)
    a = turn * math.tau
    ca, sa = math.cos(a), math.sin(a)
    for axis in range(3):
        for off in (-0.34, 0.34):
            pts = []
            for k in range(33):
                t = math.tau * k / 32
                r = math.sqrt(1 - off * off) * 0.1055
                p = [off * 0.1055, r * math.cos(t), r * math.sin(t)]
                p = p[-axis:] + p[:-axis] if axis else p
                # a lean, so no seam runs straight across, then the spin
                x, y, z = p[0], p[1] * 0.82 - p[2] * 0.57, p[1] * 0.57 + p[2] * 0.82
                pts.append((x * ca - z * sa, y, x * sa + z * ca))
            if off < 0 or axis == 1:
                s.tube(pts, 0.0045, seam, 5)
    return s.shot(tidy=0, outline=INK)


def post():
    """A peeled lodgepole pole for the net, 14 x 122, its foot at the bottom."""
    s = Scene(14, 122, 48, (7, 119), 10)
    pole = s.mat(POLE, 0.05, 0.12, (1, 1, 7), 0.004)
    s.tube([(0, 0, -0.1), (0.01, 0, 1.0), (0, 0, 2.42)], [0.092, 0.082, 0.074], pole, 14)
    s.tube([(0, 0, 2.42), (0, 0, 2.44)], [0.07, 0.066], s.mat(POLE[3:]), 14)
    knot = s.mat(["2a1b14", "4a3420"])
    for z, x in ((0.35, -0.02), (0.82, 0.03), (1.3, -0.03), (1.75, 0.02), (2.1, -0.02)):
        s.ball((x, -0.075, z), (0.02, 0.02, 0.028), knot, detail=1)
    cord = s.mat(CORD)
    for k in range(4):
        s.tube([(-0.09, -0.05, 2.16 + k * 0.035), (0, -0.1, 2.15 + k * 0.035), (0.09, -0.05, 2.17 + k * 0.035)], 0.02, cord, 5)
    return s.shot(tidy=1, outline=INK)


def net():
    """The net nearly end on between its posts, 22 x 64: the canvas band,
    the mesh sagging under it and the patch of twine."""
    s = Scene(22, 64, 48, (11, 60), 14)
    cord, twine = s.mat(CORD), s.mat(["8a5c1c", "b8842c", "dcae4c"])
    deep, turn = 1.15, 0.13
    def at(t, z):
        # t runs from the far post to the near one
        sag = 0.05 * math.sin(t * math.pi)
        return (turn * (t * 2 - 1), 0.45 - t * 0.9, z - sag)
    for k in range(8):
        t = k / 7
        s.tube([at(t, 0.06 + 0.02 * math.sin(k * 2)), at(t, 1.1)], 0.0115, cord, 4)
    for k in range(9):
        z = 0.08 + k * 0.125
        s.tube([at(t / 6, z) for t in range(7)], 0.0115, cord, 4)
    v = [at(t / 6, z) for t in range(7) for z in (1.08, 1.22)]
    s.mesh(v, [[i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1] for i in range(6)], cord)
    s.tube([at(t / 6, 1.21) for t in range(7)], 0.022, cord, 6)
    for k in range(5):
        s.tube([at(0.45, 0.5 + k * 0.04), at(0.85, 0.46 + k * 0.045)], 0.015, twine, 4)
    return s.shot(tidy=0, outline=INK)


def disc(tilt):
    """A flying disc, 28 x 16, dipping to one side or the other."""
    s = Scene(28, 16, 48, (14, 8), 17)
    pale, red = s.mat(BALL), s.mat(RED)
    lean = (0, tilt, 0)
    top = s.tube([(0, 0, -0.035), (0, 0, -0.02), (0, 0, 0.012), (0, 0, 0.03)], [0.235, 0.25, 0.245, 0.18], pale, 32)
    rim = s.tube([(0, 0, -0.045), (0, 0, -0.022)], [0.243, 0.252], red, 32)
    ring = s.tube([(0, 0, 0.028), (0, 0, 0.034)], [0.115, 0.115], red, 24)
    dot = s.tube([(0, 0, 0.03), (0, 0, 0.0375)], [0.085, 0.085], pale, 24)
    for o in (top, rim, ring, dot):
        o.rotation_euler = lean
    return s.shot(tidy=0, outline=INK)


def crate():
    """The milk crate with the spare ball in it, 44 x 50."""
    s = Scene(44, 50, 56, (22, 44), 20)
    m = s.mat(shades("3a6a9a"))
    hole = s.mat(["101820", "16222e", "1e3040"])
    s.box((0, 0.0, 0.2), (0.60, 0.5, 0.40), hole)
    for z in (0.03, 0.14, 0.26, 0.38):
        for y in (-0.26, 0.26):
            s.box((0, y, z), (0.64, 0.035, 0.05), m, 0.006)
        for x in (-0.31, 0.31):
            s.box((x, 0, z), (0.035, 0.54, 0.05), m, 0.006)
    for k in range(6):
        s.box((-0.31 + 0.124 * k, -0.262, 0.2), (0.04, 0.03, 0.4), m, 0.005)
    s.ball((0.02, 0, 0.45), 0.21, s.mat(BALL), detail=4)
    red = s.mat(RED)
    for lean in (-0.5, 0.35):
        s.tube([(0.02 + 0.213 * math.sin(a) * math.cos(lean), -0.213 * math.cos(a), 0.45 + 0.213 * math.sin(a) * math.sin(lean)) for a in [k * 0.2 - 1.6 for k in range(17)]], 0.012, red, 5)
    return s.shot(tidy=1, outline=INK)


def slate():
    """The score slate on its stake, 50 x 78, blank for the chalk."""
    s = Scene(50, 78, 48, (25, 74), 6)
    wood = s.mat(POLE, 0.06, 0.12, (5, 1, 1), 0.003)
    s.tube([(0, 0.05, -0.05), (0.01, 0.05, 1.3)], 0.055, s.mat(POLE, 0.06, 0.12, (1, 1, 6)), 10)
    s.box((0, 0, 1.1), (0.72, 0.03, 0.56), s.mat(["18201e", "222c2a", "2c3836", "384644"], 0.25, 0.12, (2, 1, 1)))
    for z in (0.81, 1.39):
        s.box((0, -0.01, z), (0.84, 0.06, 0.075), wood, 0.01)
    for x in (-0.385, 0.385):
        s.box((x, -0.012, 1.1), (0.075, 0.06, 0.54), wood, 0.01)
    s.box((0.12, -0.05, 0.86), (0.12, 0.02, 0.025), s.mat(CORD))
    return s.shot(tidy=1, outline=INK)
