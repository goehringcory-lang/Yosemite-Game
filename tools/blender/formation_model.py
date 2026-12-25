"""The Blender side of the formation bakes: puts a cliff or a peak together,
lights it, and renders it.

The scene is laid out in picture pixels: x runs right, y up, z toward the
viewer, and the camera looks straight at it with no perspective, so a point
of rock renders exactly where the game's picture has it. In the scene are

- the rock, one corner of mesh a pixel (formation_shape.py works out how far
  each stands toward the viewer);
- boulders along its foot and conifers on its benches, real shapes that throw
  their shadows on it.

render() is called for the sun alone and for the open sky alone, and tags()
for what each pixel is; formation_pixels.py paints the game's picture from
those.
"""

import math

import bpy
import mathutils
import numpy as np
from PIL import Image

UNIT = 0.01  # Blender metres to a picture pixel
# what tags() paints them: a boulder's every face, and every tree, has its own
ROCK, BOULDER, TREE = 0.1, (0.2, 0.4), (0.5, 1.0)


def start(w, h):
    """An empty scene with the camera, the sun and the sky."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    cy = sc.cycles
    cy.device = "CPU"
    cy.max_bounces = 2
    cy.diffuse_bounces = 1
    sc.render.resolution_x, sc.render.resolution_y = w, h
    sc.view_settings.view_transform = "Raw"
    img = sc.render.image_settings
    img.file_format, img.color_depth, img.color_mode = "PNG", "16", "BW"
    img.compression = 0
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(w, h) * UNIT
    cam.data.clip_end = 1000.0
    cam.location = (w * UNIT / 2, -h * UNIT / 2, 300.0)
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.6
    sun.data.angle = math.radians(1.0)
    sc.collection.objects.link(sun)
    sc.world = bpy.data.worlds.new("sky")
    sc.world.use_nodes = True
    # (it lights the rock but the camera sees black: the edge of a small face
    # against it would else come out pale)
    sky = sc.world.node_tree
    seen, white = sky.nodes.new("ShaderNodeLightPath"), sky.nodes.new("ShaderNodeInvert")
    white.inputs["Color"].default_value = (1, 1, 1, 1)
    sky.links.new(seen.outputs["Is Camera Ray"], white.inputs["Color"])
    sky.links.new(white.outputs["Color"], sky.nodes["Background"].inputs["Color"])

    # one plain grey stone; or, for tags(), each face's own tag as light
    mat = bpy.data.materials.new("stone")
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.name = "which"
    grey = nt.nodes.new("ShaderNodeBsdfDiffuse")
    grey.inputs["Color"].default_value = (0.6, 0.6, 0.6, 1)
    glow = nt.nodes.new("ShaderNodeEmission")
    tag = nt.nodes.new("ShaderNodeAttribute")
    tag.attribute_name = "tag"
    nt.links.new(tag.outputs["Fac"], glow.inputs["Color"])
    nt.links.new(grey.outputs[0], mix.inputs[1])
    nt.links.new(glow.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs[0])
    mix.inputs[0].default_value = 0.0


def mesh(name, verts, faces, tag):
    """A mesh from picture-pixel corners (n, 3) and faces (m, 3 or 4); [tag]
    one number, or one for each face."""
    me = bpy.data.meshes.new(name)
    me.vertices.add(len(verts))
    me.vertices.foreach_set("co", (np.asarray(verts, np.float32) * UNIT).ravel())
    me.loops.add(faces.size)
    me.loops.foreach_set("vertex_index", np.asarray(faces, np.int32).ravel())
    me.polygons.add(len(faces))
    me.polygons.foreach_set("loop_start", np.arange(len(faces), dtype=np.int32) * faces.shape[1])
    me.update(calc_edges=True)
    at = me.attributes.new("tag", "FLOAT", "FACE")
    at.data.foreach_set("value", np.broadcast_to(np.asarray(tag, np.float32), (len(faces),)).copy())
    me.materials.append(bpy.data.materials["stone"])
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def rock(z, ok):
    """The rock itself: z px toward the viewer at every pixel of [ok]. It runs
    on a little past the picture's edges, where the sight lines would else
    slip by it."""
    z, ok = np.pad(z, 2, mode="edge"), np.pad(ok, 2, mode="edge")
    h, w = z.shape
    ys, xs = np.nonzero(ok)
    idx = np.full((h, w), -1, np.int32)
    idx[ys, xs] = np.arange(len(ys), dtype=np.int32)
    verts = np.stack([xs - 1.5, -(ys - 1.5), z[ys, xs]], 1)
    quads = np.stack([idx[:-1, :-1], idx[1:, :-1], idx[1:, 1:], idx[:-1, 1:]], -1).reshape(-1, 4)
    mesh("rock", verts, quads[(quads >= 0).all(1)], ROCK)


def ground(w, row):
    """Level ground in front of the rock, [row] down. The camera doesn't see
    it: it keeps the sky's light off the undersides of what lies on it."""
    verts = [(-w, -row, -400), (2 * w, -row, -400), (2 * w, -row, 400), (-w, -row, 400)]
    ob = mesh("ground", verts, np.array([[0, 1, 2, 3]]), 0.0)
    soil = bpy.data.materials.new("soil")
    soil.use_nodes = True
    soil.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.1, 0.1, 0.1, 1)
    ob.data.materials[0] = soil
    ob.visible_camera = False


# ---------------------------------------------------------- boulders, trees

def _boulder(rng):
    """A block broken from the cliff: a box with a few corners knocked off,
    about 1 across."""
    import bmesh
    bm = bmesh.new()
    lean, box = rng.uniform(-0.3, 0.3, 2), np.array((0.5, 0.36, 0.42)) * rng.uniform(0.82, 1.15, 3)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for sz in (-1, 1):
                p = np.array((sx, sy, sz)) * box * rng.uniform(0.72, 1.06, 3)
                p[0] += p[1] * lean[0]
                p[2] += p[1] * lean[1]
                if rng.random() < 0.35:  # a corner gone: three in its place
                    for k in range(3):
                        q = p.copy()
                        q[k] *= rng.uniform(0.25, 0.6)
                        bm.verts.new(tuple(q))
                else:
                    bm.verts.new(tuple(p))
    hull = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[g for g in hull["geom_interior"] if isinstance(g, bmesh.types.BMVert)], context="VERTS")
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.verts.index_update()
    v = np.array([tuple(q.co) for q in bm.verts], np.float32)
    f = np.array([[q.index for q in face.verts] for face in bm.faces], np.int32)
    bm.free()
    return v, f


def _conifer(rng, slim, bare):
    """A fir or a pine 1 tall with its foot at 0: skirts of boughs one over
    another, ragged at the hem, on a trunk bare for [bare] of its height."""
    verts, faces = [], []
    tiers = int(rng.integers(5, 8))
    for k in range(tiers):
        t = k / (tiers - 1)
        top = bare + (1 - bare) * (0.30 + 0.70 * t)
        hem = bare + (1 - bare) * 0.86 * t ** 1.1
        r = slim * (1 - 0.86 * t) * rng.uniform(0.85, 1.12)
        n = 9
        base = len(verts)
        off = rng.normal(0, 0.012, 2)
        verts.append((off[0], top, off[1]))
        turn = rng.uniform(0, 6.28)
        for i in range(n):
            a = turn + i / n * 2 * math.pi
            q = r * (1.0 if i % 2 else 0.66) * rng.uniform(0.82, 1.15)
            verts.append((math.cos(a) * q + off[0], hem - (0.035 if i % 2 else -0.02) * (1 - 0.5 * t), math.sin(a) * q + off[1]))
        faces += [(base, base + 1 + i, base + 1 + (i + 1) % n) for i in range(n)]
    b = len(verts)
    for y in (0.0, bare + 0.12):
        verts += [(math.cos(a) * 0.022, y, math.sin(a) * 0.022) for a in (0.5, 2.6, 4.7)]
    for i in range(3):
        j = (i + 1) % 3
        faces += [(b + i, b + j, b + 3 + j), (b + i, b + 3 + j, b + 3 + i)]
    return np.array(verts, np.float32), np.array(faces, np.int32)


def _bush(rng):
    """Manzanita or a live oak on a ledge: a low lumpy crown."""
    v, f = _boulder(rng)
    v = v * (1.1, 1.0, 1.0)
    v[:, 1] += 0.36
    return v, f


def _oak(rng):
    """A round-headed oak 1 tall with its foot at 0: a dome of leafy lumps on
    a short trunk."""
    lumps = [(0.0, 0.60, 0.0, 0.31)]
    n = int(rng.integers(5, 8))
    turn = rng.uniform(0, 6.28)
    for i in range(n):  # round its skirt
        a = turn + (i + rng.uniform(-0.25, 0.25)) / n * 2 * math.pi
        lumps.append((math.cos(a) * 0.30, rng.uniform(0.34, 0.52), math.sin(a) * 0.30, rng.uniform(0.17, 0.24)))
    for i in range(3):  # and its crown
        a = turn + (i + rng.uniform(-0.3, 0.3)) / 3 * 2 * math.pi
        lumps.append((math.cos(a) * 0.17, rng.uniform(0.68, 0.80), math.sin(a) * 0.17, rng.uniform(0.15, 0.21)))
    g = (1 + math.sqrt(5)) / 2
    ball = np.array([(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g),
                     (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]) / math.hypot(1, g)
    sides = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8),
                      (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    verts, faces = [], []
    for k, (x, y, z, r) in enumerate(lumps):
        verts.append(ball * r * rng.uniform(0.85, 1.12, (12, 1)) * (1.0, 0.88, 1.0) + (x, y, z))
        faces.append(sides + 12 * k)
    b = 12 * len(lumps)
    a = np.array((0.5, 2.6, 4.7))
    verts += [np.stack([np.cos(a) * 0.035, np.full(3, y), np.sin(a) * 0.035], 1) for y in (0.0, 0.5)]
    for i in range(3):
        j = (i + 1) % 3
        faces.append(np.array([(b + i, b + j, b + 3 + j), (b + i, b + 3 + j, b + 3 + i)]))
    return np.concatenate(verts).astype(np.float32), np.concatenate(faces).astype(np.int32)


def scatter(name, shapes, spots, tags, span, tip=0.0):
    """One mesh of many: [spots] (x, y down, z, size, which, turn), and what
    tags() paints each (or, given a function, each face). Only those in the
    columns [span] of the picture, the first of which is the scene's own 0.
    [tip]: how far they lean toward the viewer, in radians, to show their tops
    in a picture that looks down on them."""
    vs, fs, ts, n = [], [], [], 0
    ct, st = math.cos(tip), math.sin(tip)
    for (x, y, z, size, which, turn), tag in zip(spots, tags):
        if not span[0] - size < x < span[1] + size:
            continue
        x -= span[0]
        v, f = shapes[int(which) % len(shapes)]
        c, s = math.cos(turn), math.sin(turn)
        q = np.empty_like(v)
        up, out = v[:, 1], -v[:, 0] * s + v[:, 2] * c
        q[:, 0] = (v[:, 0] * c + v[:, 2] * s) * size + x
        q[:, 1] = (up * ct - out * st) * size - y
        q[:, 2] = (up * st + out * ct) * size + z
        vs.append(q)
        fs.append(f + n)
        ts.append(tag(len(f)) if callable(tag) else np.full(len(f), tag, np.float32))
        n += len(v)
    if vs:
        mesh(name, np.concatenate(vs), np.concatenate(fs), np.concatenate(ts))


def boulders(spots, seed, span=(0, 1e9), tip=0.0):
    rng = np.random.default_rng(seed)
    scatter("boulders", [_boulder(rng) for _ in range(24)], spots, [lambda n: rng.uniform(*BOULDER, n).astype(np.float32)] * len(spots), span, tip)


def trees(spots, seed, kinds=(0.6, 0.4, 0.0), span=(0, 1e9), tags=TREE):
    """[kinds]: how many of the shapes are firs, pines, bushes and (if there
    is a fourth) oaks; [tags]: what tags() paints them, from and to."""
    rng = np.random.default_rng(seed)
    n = 30
    a, b, c = (round(n * sum(kinds[:k])) for k in (1, 2, 3))
    shapes = [_conifer(rng, rng.uniform(0.15, 0.20), 0.05) if i < a else _conifer(rng, rng.uniform(0.17, 0.24), rng.uniform(0.18, 0.32)) if i < b
              else _bush(rng) if i < c else _oak(rng) for i in range(n)]
    scatter("trees", shapes, spots, rng.uniform(*tags, len(spots)), span)


# ------------------------------------------------------------- the pictures

def _shoot(path):
    bpy.context.scene.render.filepath = path
    bpy.ops.render.render(write_still=True)
    return np.asarray(Image.open(path)).astype(np.float32) / 65535.0


def render(path, sun=None, sky=0.0, samples=8, clean=True):
    """The light on the scene, straight (not a photo's curve): from the sun
    toward [sun], from the open sky, or both. [clean]: smooth its noise."""
    sc = bpy.context.scene
    bpy.data.materials["stone"].node_tree.nodes["which"].inputs[0].default_value = 0.0
    lamp = bpy.data.objects["sun"]
    lamp.hide_render = sun is None
    if "ground" in bpy.data.objects:
        bpy.data.objects["ground"].hide_render = sun is not None
    if sun is not None:
        lamp.rotation_euler = mathutils.Vector(sun).to_track_quat("Z", "Y").to_euler()
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = sky
    sc.cycles.samples = samples
    sc.cycles.use_denoising = clean
    sc.cycles.pixel_filter_type = "BLACKMAN_HARRIS"
    sc.cycles.filter_width = 1.0
    return _shoot(path)


def tags(path):
    """What each pixel is, with hard edges: ROCK, a boulder face's or a tree's
    own number, or 0 for open air."""
    sc = bpy.context.scene
    bpy.data.materials["stone"].node_tree.nodes["which"].inputs[0].default_value = 1.0
    sc.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.0
    bpy.data.objects["sun"].hide_render = True
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    sc.cycles.pixel_filter_type = "BOX"
    sc.cycles.filter_width = 0.01
    return _shoot(path)
