"""Models one pitch of climbing granite in Blender, lights it, and renders it.

The render is not used as-is: tools/blender/climb_wall_pixels.py turns it into
the tone numbers ClimbWall paints with (one art pixel to a game pixel, the
rock's own colour ramp), and the game still draws the line you climb (cracks,
holds, ledges, chalk) on top by hand.

What Blender gives the wall that flat noise can't: granite broken into real
planes that each catch the light at their own angle, joints and exfoliation
shells with cast shadows under their lips, and loose flakes standing off the
face, all lit by one sun from the upper left like the rest of the game.

Scale: 1 cm = 1 picture pixel, so a 644 x 1104 pitch is a 6.44 m x 11.04 m wall.
The middle band of the picture, where the hold grid sits, is kept low relief so
the holds stay easy to read.

Run with Blender's Python (Blender 5.x, or `pip install bpy`):
  python tools/blender/climb_wall_model.py --route nutcracker --pitch 1 \
      --seed 7 --out /tmp/nut_1.png [--blend /tmp/nut_1.blend]
"""

import argparse
import math
import sys

import bpy
import numpy as np

W, H = 644, 1104
# The hold grid in picture pixels (ClimbLayout.GRID_X * 2 .. + 5 columns).
GRID_L, GRID_R = 236, 536
LEDGES = (422, 806)


def args():
    p = argparse.ArgumentParser()
    p.add_argument("--route", default="nutcracker")
    p.add_argument("--pitch", type=int, default=1)
    p.add_argument("--seed", type=int, default=7)
    p.add_argument("--w", type=int, default=W)
    p.add_argument("--h", type=int, default=H)
    p.add_argument("--samples", type=int, default=24)
    p.add_argument("--out", required=True)
    p.add_argument("--blend", default="")
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    return p.parse_args(argv)


# --------------------------------------------------------------- the rock

def calm(xs):
    """How much relief is allowed at picture x: low over the hold grid."""
    t = np.clip(np.minimum(xs - (GRID_L - 70), (GRID_R + 70) - xs) / 100.0, 0.0, 1.0)
    t = t * t * (3 - 2 * t)
    return 1.0 - 0.45 * t


def heightfield(w, h, rng):
    """Height of the face in cm at every pixel, as granite planes, joints and
    exfoliation shells."""
    gw, gh = w + 1, h + 1
    ys, xs = np.mgrid[0:gh, 0:gw].astype(np.float32)
    z = np.zeros((gh, gw), np.float32)

    # Planes: blocks cut by mostly vertical joints. Cell centres stretched up
    # the wall, each cell a tilted plane, so the edges between them are crisp.
    n = int(w * h / 26000)
    cx = rng.uniform(-40, w + 40, n)
    cy = rng.uniform(-60, h + 60, n)
    sx, sy = 1.0, 0.3  # cells taller than wide
    best = np.full((gh, gw), 1e9, np.float32)
    owner = np.zeros((gh, gw), np.int32)
    for i in range(n):
        d = ((xs - cx[i]) * sx) ** 2 + ((ys - cy[i]) * sy) ** 2
        closer = d < best
        owner = np.where(closer, i, owner)
        best = np.where(closer, d, best)
    # each block leans its own way (cm of depth per px across / down) and sits
    # proud of or behind its neighbours
    ax = rng.normal(0.0, 0.3, n)
    ay = rng.normal(0.0, 0.08, n)
    off = rng.normal(0.0, 4.0, n)
    z += (ax[owner] * (xs - cx[owner]) + ay[owner] * (ys - cy[owner]) + off[owner])

    # Joints: long wandering cracks, a V a few cm deep. Few and shallow over
    # the hold grid so they aren't mistaken for the line.
    for _ in range(int(w * h / 110000)):
        x0 = rng.uniform(10, w - 60)
        if GRID_L - 20 < x0 < GRID_R + 20 and rng.random() < 0.7:
            x0 = rng.choice([rng.uniform(10, GRID_L - 30), rng.uniform(GRID_R + 30, w - 50)])
        y0 = rng.uniform(-100, h)
        long = rng.uniform(120, 520)
        drift = rng.normal(0, 0.12)
        deep = rng.uniform(3, 8)
        ky = (ys - y0) / long
        inside = (ky > 0) & (ky < 1)
        path = x0 + drift * (ys - y0) + 6 * np.sin((ys - y0) * 0.02 + x0)
        d = np.abs(xs - path)
        fade = np.clip(np.sin(np.clip(ky, 0, 1) * math.pi), 0, 1) ** 0.5
        z -= np.where(inside, np.clip(1 - d / 3.0, 0, 1) * deep * fade, 0)

    # Exfoliation shells: an arch-shaped sheet a few cm thick; under its lip the
    # face steps back, which casts the shadow line granite domes are known for.
    for _ in range(int(h / 230)):
        cxs = rng.choice([rng.uniform(20, GRID_L), rng.uniform(GRID_R - 40, w - 70), rng.uniform(0, w)])
        cys = rng.uniform(40, h - 40)
        span = rng.uniform(90, 260)
        rise = span * rng.uniform(0.15, 0.32)
        thick = rng.uniform(8, 16)
        t = (xs - cxs) / span + 0.5
        arc = cys - np.sin(np.clip(t, 0, 1) * math.pi) * rise
        under = (t > 0) & (t < 1) & (ys > arc) & (ys < arc + rng.uniform(140, 320))
        soft = np.clip((ys - arc) / 4.0, 0, 1)
        z += np.where(under, -thick * soft * np.sin(np.clip(t, 0, 1) * math.pi) ** 0.4, 0)

    # Keep the broad tilt of the face gentle overall and calm over the grid.
    z -= z.mean()
    z *= calm(xs)
    return xs, ys, z


HEIGHT = None
# Rounded blocks sitting on the face. Off: at this size they read as lumps.
BLOCKS = False


def face_at(x, y, rx, ry):
    """The highest point of the face (cm) round picture pixel (x, y)."""
    gh, gw = HEIGHT.shape
    x0, x1 = int(max(x - rx, 0)), int(min(x + rx, gw - 1)) + 1
    y0, y1 = int(max(y - ry, 0)), int(min(y + ry, gh - 1)) + 1
    return float(HEIGHT[y0:y1, x0:x1].max())


def wall_mesh(w, h, rng):
    global HEIGHT
    xs, ys, z = heightfield(w, h, rng)
    HEIGHT = z
    gh, gw = z.shape
    verts = np.stack([xs.ravel() * 0.01, -ys.ravel() * 0.01, z.ravel() * 0.01], 1)
    idx = np.arange(gh * gw).reshape(gh, gw)
    a = idx[:-1, :-1].ravel()
    b = idx[:-1, 1:].ravel()
    c = idx[1:, 1:].ravel()
    d = idx[1:, :-1].ravel()
    faces = np.stack([a, d, c, b], 1)
    me = bpy.data.meshes.new("wall")
    me.vertices.add(len(verts))
    me.vertices.foreach_set("co", verts.astype(np.float32).ravel())
    me.loops.add(faces.size)
    me.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
    me.polygons.add(len(faces))
    me.polygons.foreach_set("loop_start", (np.arange(len(faces)) * 4).astype(np.int32))
    me.polygons.foreach_set("loop_total", np.full(len(faces), 4, np.int32))
    me.update(calc_edges=True)
    me.validate()
    ob = bpy.data.objects.new("wall", me)
    bpy.context.collection.objects.link(ob)
    # Blender's own textures for the stone's grain: soft clouds for the
    # weathered surface and Voronoi pits for the feldspar crystals.
    clouds = bpy.data.textures.new("grain", "CLOUDS")
    clouds.noise_scale = 0.09
    clouds.noise_depth = 3
    dis = ob.modifiers.new("grain", "DISPLACE")
    dis.texture = clouds
    dis.strength = 0.002
    dis.texture_coords = "GLOBAL"
    vor = bpy.data.textures.new("crystals", "VORONOI")
    vor.noise_scale = 0.035
    vor.distance_metric = "DISTANCE"
    dis2 = ob.modifiers.new("crystals", "DISPLACE")
    dis2.texture = vor
    dis2.strength = 0.0015
    dis2.texture_coords = "GLOBAL"
    for p in me.polygons:
        p.use_smooth = False
    return ob


def flake(x, y, wide, tall, lean, thick, rng):
    """A loose flake standing off the face: a thin slab, its top edge free."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.active_object
    ob.name = "flake"
    ob.scale = (wide * 0.01, tall * 0.01, thick * 0.01)
    ob.location = (x * 0.01, -y * 0.01, (face_at(x, y, wide / 2, tall / 2) + thick * 0.4) * 0.01)
    ob.rotation_euler = (math.radians(rng.uniform(-14, -4)), math.radians(rng.uniform(-6, 6)), lean)
    bev = ob.modifiers.new("bevel", "BEVEL")
    bev.width = 0.012
    bev.segments = 2
    # break the edges so it isn't a box
    tex = bpy.data.textures.new("chips", "CLOUDS")
    tex.noise_scale = 0.06
    sub = ob.modifiers.new("subdiv", "SUBSURF")
    sub.levels = sub.render_levels = 3
    sub.subdivision_type = "SIMPLE"
    dis = ob.modifiers.new("chips", "DISPLACE")
    dis.texture = tex
    dis.strength = 0.03
    return ob


def block(x, y, size, rng):
    """A chunky block sitting proud of the face, away from the line."""
    bpy.ops.mesh.primitive_cube_add(size=1)
    ob = bpy.context.active_object
    ob.name = "block"
    ob.scale = (size * rng.uniform(0.8, 1.5) * 0.01, size * rng.uniform(0.5, 1.0) * 0.01, size * 0.4 * 0.01)
    ob.location = (x * 0.01, -y * 0.01, face_at(x, y, size / 2, size / 3) * 0.01)
    ob.rotation_euler = (math.radians(rng.uniform(-10, 10)), math.radians(rng.uniform(-10, 10)), rng.uniform(-0.3, 0.3))
    # rounded like a weathered block, not a box
    sub = ob.modifiers.new("round", "SUBSURF")
    sub.levels = sub.render_levels = 2
    tex = bpy.data.textures.new("lumps", "CLOUDS")
    tex.noise_scale = 0.12
    dis = ob.modifiers.new("lumps", "DISPLACE")
    dis.texture = tex
    dis.strength = 0.05
    return ob


# --------------------------------------------------------------- the scene

def scene(w, h, samples):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.render.resolution_x = w
    sc.render.resolution_y = h
    sc.render.resolution_percentage = 100
    sc.render.film_transparent = False
    sc.view_settings.view_transform = "Standard"
    sc.view_settings.look = "None"
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_depth = "16"
    sc.render.image_settings.color_mode = "BW"

    # one plain granite material: the colour comes later from the game's ramp
    mat = bpy.data.materials.new("granite")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.6, 0.6, 0.6, 1)
    bsdf.inputs["Roughness"].default_value = 0.95
    for ob in sc.objects:
        if ob.type == "MESH":
            ob.data.materials.append(mat)

    cam_data = bpy.data.cameras.new("cam")
    cam_data.type = "ORTHO"
    cam_data.ortho_scale = max(w, h) * 0.01
    cam = bpy.data.objects.new("cam", cam_data)
    cam.location = (w * 0.005, -h * 0.005, 5.0)
    sc.collection.objects.link(cam)
    sc.camera = cam

    # The game's light: the sun from the upper left and a little in front,
    # small enough to give crisp shadows; the sky fills the shade.
    sun_data = bpy.data.lights.new("sun", "SUN")
    sun_data.energy = 3.6
    sun_data.angle = math.radians(1.5)
    sun = bpy.data.objects.new("sun", sun_data)
    sc.collection.objects.link(sun)
    # point the sun's -Z along the light's travel: from upper left, toward
    # lower right and into the wall
    d = np.array([0.66, -0.5, -0.56])
    d /= np.linalg.norm(d)
    import mathutils
    sun.rotation_euler = mathutils.Vector(-d).to_track_quat("Z", "Y").to_euler()

    world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.16
    sc.world = world


def main():
    a = args()
    rng = np.random.default_rng(a.seed * 1000 + a.pitch)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    w, h = a.w, a.h
    wall_mesh(w, h, rng)
    # flakes and blocks off to the sides of the line, never on a ledge
    for _ in range(int(h / 260)):
        # the arete leaves little room right of the grid, so mostly left
        x = rng.uniform(30, GRID_L - 50) if rng.random() < 0.8 else rng.uniform(GRID_R - 10, GRID_R + 20)
        y = rng.uniform(60, h - 60)
        if min(abs(y - l) for l in LEDGES) < 70:
            continue
        flake(x, y, rng.uniform(22, 60), rng.uniform(70, 170), rng.normal(0, 0.12), rng.uniform(5, 9), rng)
    for _ in range(int(h / 300) if BLOCKS else 0):
        x = rng.uniform(20, GRID_L - 60)
        y = rng.uniform(40, h - 40)
        if min(abs(y - l) for l in LEDGES) < 50:
            continue
        block(x, y, rng.uniform(26, 60), rng)
    scene(w, h, a.samples)
    if a.blend:
        bpy.ops.wm.save_as_mainfile(filepath=a.blend)
    bpy.context.scene.render.filepath = a.out
    bpy.ops.render.render(write_still=True)
    print("rendered", a.out)


main()
