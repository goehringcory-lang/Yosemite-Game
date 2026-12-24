"""Models squares of the park's ground in Blender: turf, needle duff, sand,
granite, talus and river cobbles, lit by the game's sun (upper left) and seen
from the game's own slant. ground_tiles.py turns the renders into tones.

Each square tiles: whatever crosses one side comes in at the other. They are
wider than the 960 px screen, so no stone or tuft is ever in view twice.

Scale: 1 picture pixel = 0.01 units. A person is 48 px, so 1 m is about 28 px.
Ground runs x right, y down in picture pixels, heights in pixels.
"""

import math

import bpy
import mathutils
import numpy as np
from scipy import ndimage as ndi

U = 0.01
SLANT = math.radians(35)  # how far the camera leans back from straight down
COS, SIN = math.cos(SLANT), math.sin(SLANT)
SUN = (-0.66, 0.5, 0.62)
MARGIN = 70  # px drawn again past each side, so shadows and tall things wrap

# What a pixel is: 0 is the ground's own ramp, the rest have their own colours.
CLASSES = ["ground", "cone", "twig", "pebble", "leaf", "manz", "wolf", "seed", "grus", "lichen"]


# ------------------------------------------------------------- noise that wraps

def noise(n, size, rng, stretch=1.0):
    """Smooth noise about -1..1 with swells [size] px across that wraps."""
    k = max(size / 2.6, 0.6)
    f = ndi.gaussian_filter(rng.standard_normal((n, n)).astype(np.float32), (k, k * stretch), mode="wrap")
    return np.clip(f / (f.std() * 2.2 + 1e-9), -1.4, 1.4)


def fbm(n, size, rng, octaves=3):
    out = sum(noise(n, size / 2 ** o, rng) * 0.5 ** o for o in range(octaves))
    return out / 1.5


def cells(n, count, rng, warp=0.0, tall=1.0):
    """Voronoi cells that wrap: (cell of each pixel, offset x, offset y, gap to
    the next cell)."""
    from scipy.spatial import cKDTree
    p = rng.uniform(0, n, (count, 2))
    k = np.arange(count)
    pts = np.concatenate([p + (i * n, j * n) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    own = np.concatenate([k] * 9)
    ys, xs = np.mgrid[0:n, 0:n].astype(np.float32)
    wx, wy = xs, ys
    if warp:
        wx = xs + noise(n, 60, rng) * warp + noise(n, 12, rng) * warp * 0.25
        wy = ys + noise(n, 60, rng) * warp + noise(n, 12, rng) * warp * 0.25
    tree = cKDTree(pts * (1, tall))
    d, i = tree.query(np.stack([wx.ravel(), wy.ravel() * tall], 1), k=2, workers=-1)
    dx = (wx.ravel() - pts[i[:, 0], 0]).reshape(n, n)
    dy = (wy.ravel() - pts[i[:, 0], 1]).reshape(n, n)
    return own[i[:, 0]].reshape(n, n), dx, dy, (d[:, 1] - d[:, 0]).reshape(n, n)


# ----------------------------------------------------------------- the scene

def material(kind, shade=0.6):
    """A plain grey for the light, or its class as a flat number."""
    name = "%s_%.2f" % (kind, shade)
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    b = t.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (shade, shade, shade, 1)
    b.inputs["Roughness"].default_value = 0.95
    b.inputs["Specular IOR Level"].default_value = 0.1
    e = t.nodes.new("ShaderNodeEmission")
    e.name = "id"
    v = CLASSES.index(kind) / 16.0
    e.inputs["Color"].default_value = (v, v, v, 1)
    return m


def blades(kind, bright, tall):
    """Grass: dark down in the sward, bright at the tips where the sun shines
    through it, so mostly a light of its own."""
    m = material(kind, bright)
    if "lit" in m.node_tree.nodes:
        return m
    t = m.node_tree
    at, xyz = t.nodes.new("ShaderNodeTexCoord"), t.nodes.new("ShaderNodeSeparateXYZ")
    ramp, glow, add = t.nodes.new("ShaderNodeMapRange"), t.nodes.new("ShaderNodeEmission"), t.nodes.new("ShaderNodeAddShader")
    ramp.inputs["From Max"].default_value = tall * 0.8 * U
    ramp.inputs["To Min"].default_value = bright * 0.12
    ramp.inputs["To Max"].default_value = bright
    add.name = "lit"
    m.cycles.emission_sampling = "NONE"  # (thousands of little lamps, else)
    t.links.new(at.outputs["Object"], xyz.inputs[0])
    t.links.new(xyz.outputs["Z"], ramp.inputs["Value"])
    t.links.new(ramp.outputs[0], glow.inputs["Color"])
    t.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.2, 0.2, 0.2, 1)
    t.links.new(t.nodes["Principled BSDF"].outputs[0], add.inputs[0])
    t.links.new(glow.outputs[0], add.inputs[1])
    return m


def show(ids):
    """The materials show their class ([ids]) or their light."""
    for m in bpy.data.materials:
        t = m.node_tree
        if t and "id" in t.nodes:
            src = t.nodes["id"] if ids else t.nodes.get("lit") or t.nodes["Principled BSDF"]
            t.links.new(src.outputs[0], t.nodes["Material Output"].inputs["Surface"])


def mesh(name, verts, faces, mat, smooth=False, link=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in np.asarray(verts) * U], [], faces)
    if smooth:
        me.shade_smooth()
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    if link:
        bpy.context.scene.collection.objects.link(ob)
    return ob


def begin(n, samples=40):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_adaptive_sampling = False
    sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 2
    sc.cycles.pixel_filter_type = "BOX"
    sc.cycles.filter_width = 1.0
    sc.render.resolution_x = sc.render.resolution_y = n
    sc.view_settings.view_transform = "Raw"
    sc.render.image_settings.file_format = "PNG"
    sc.render.image_settings.color_depth = "16"
    sc.render.image_settings.color_mode = "BW"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = n * U
    cam.data.clip_end = 200
    cam.rotation_euler = (SLANT, 0, 0)
    look = mathutils.Vector((0, SIN, -COS))
    cam.location = mathutils.Vector((n / 2 * U, -n / 2 / COS * U, 0)) - look * 30
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.0
    sun.data.angle = math.radians(2)
    sun.rotation_euler = mathutils.Vector(SUN).to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("sky")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    w.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.35
    sc.world = w


def haze():
    """Soft light: a hazy sun and a bright sky."""
    sun = bpy.data.lights["sun"]
    sun.energy, sun.angle = 2.2, math.radians(35)
    bpy.context.scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.6


def render(path, ids=False):
    sc = bpy.context.scene
    show(ids)
    keep = sc.cycles.samples
    if ids:
        sc.cycles.samples = 1
        sc.cycles.filter_width = 0.01
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    sc.cycles.samples = keep
    sc.cycles.filter_width = 1.0


def ground(z, kind="ground", shade=0.6, step=2, stain=None):
    """The lie of the land from heights [z] (n x n px, wrapping). [stain]
    darkens or pales it from place to place (1 as it is)."""
    n = z.shape[0]
    at = np.arange(-MARGIN - step, n + MARGIN + step + 1, step)
    ys, xs = np.meshgrid(at, at, indexing="ij")
    zz = z[ys % n, xs % n]
    k = len(at)
    v = np.stack([xs.ravel(), -ys.ravel() / COS, zz.ravel()], 1).astype(np.float32) * U
    i = np.arange(k * k, dtype=np.int32).reshape(k, k)
    f = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    me = bpy.data.meshes.new("ground")
    me.vertices.add(len(v))
    me.vertices.foreach_set("co", v.ravel())
    me.loops.add(f.size)
    me.loops.foreach_set("vertex_index", f.ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(len(f), dtype=np.int32) * 4)
    me.update(calc_edges=True)
    mat = material(kind, shade)
    if stain is not None:
        mat = mat.copy()
        a = me.attributes.new("stain", "FLOAT", "POINT")
        a.data.foreach_set("value", (stain[ys % n, xs % n] * shade).astype(np.float32).ravel())
        t = mat.node_tree
        at = t.nodes.new("ShaderNodeAttribute")
        at.attribute_name = "stain"
        t.links.new(at.outputs["Fac"], t.nodes["Principled BSDF"].inputs["Base Color"])
    me.materials.append(mat)
    ob = bpy.data.objects.new("ground", me)
    bpy.context.scene.collection.objects.link(ob)


def scatter(protos, xy, z, scale, rot, pick=None, n=1024, lift=0.0):
    """Stands copies of [protos] at picture spots [xy] on heights [z] (an
    n x n field), with those near a side drawn again past the other one.
    rot is (tip about x, tip about y, turn) or just the turn."""
    m = len(xy)
    if not m:
        return
    rng = np.random.default_rng(m)
    pick = rng.integers(0, len(protos), m) if pick is None else pick
    rot = np.asarray(rot, np.float32)
    if rot.ndim == 1:
        rot = np.stack([np.zeros(m), np.zeros(m), rot], 1)
    scale = np.broadcast_to(np.asarray(scale, np.float32), (m,))
    zz = z[xy[:, 1].astype(int) % n, xy[:, 0].astype(int) % n] + lift
    P, R, S, K = [], [], [], []
    for ox in (-n, 0, n):
        for oy in (-n, 0, n):
            q = xy + (ox, oy)
            ok = ((q > -MARGIN) & (q < n + MARGIN)).all(1)
            P.append(np.stack([q[ok, 0], -q[ok, 1] / COS, zz[ok]], 1))
            R.append(rot[ok]); S.append(scale[ok]); K.append(pick[ok])
    P, R, S, K = (np.concatenate(a) for a in (P, R, S, K))
    me = bpy.data.meshes.new("points")
    me.vertices.add(len(P))
    me.vertices.foreach_set("co", (P * U).astype(np.float32).ravel())
    for name, kind, data, field in (("rot", "FLOAT_VECTOR", R, "vector"), ("size", "FLOAT", S, "value"), ("pick", "INT", K, "value")):
        a = me.attributes.new(name, kind, "POINT")
        a.data.foreach_set(field, np.asarray(data).astype(np.int32 if kind == "INT" else np.float32).ravel())
    ob = bpy.data.objects.new("points", me)
    bpy.context.scene.collection.objects.link(ob)
    col = bpy.data.collections.new("protos")
    for i, p in enumerate(protos):
        p.name = "%s_%03d" % (col.name, i)
        col.objects.link(p)
    g = bpy.data.node_groups.new("scatter", "GeometryNodeTree")
    g.interface.new_socket("Geometry", in_out="INPUT", socket_type="NodeSocketGeometry")
    g.interface.new_socket("Geometry", in_out="OUTPUT", socket_type="NodeSocketGeometry")
    a, b = g.nodes.new("NodeGroupInput"), g.nodes.new("NodeGroupOutput")
    inst = g.nodes.new("GeometryNodeInstanceOnPoints")
    info = g.nodes.new("GeometryNodeCollectionInfo")
    info.inputs["Collection"].default_value = col
    info.inputs["Separate Children"].default_value = True
    info.inputs["Reset Children"].default_value = True
    inst.inputs["Pick Instance"].default_value = True
    g.links.new(a.outputs[0], inst.inputs["Points"])
    g.links.new(info.outputs[0], inst.inputs["Instance"])
    g.links.new(inst.outputs[0], b.inputs[0])
    for name, kind, to in (("rot", "FLOAT_VECTOR", "Rotation"), ("size", "FLOAT", "Scale"), ("pick", "INT", "Instance Index")):
        at = g.nodes.new("GeometryNodeInputNamedAttribute")
        at.data_type = kind
        at.inputs["Name"].default_value = name
        g.links.new(at.outputs["Attribute"], inst.inputs[to])
    ob.modifiers.new("scatter", "NODES").node_group = g


def spots(n, count, rng, where=None):
    """[count] tries at a spot, kept as often as the field [where] (0..1) says."""
    p = rng.uniform(0, n, (count, 2))
    if where is not None:
        p = p[rng.random(count) < where[p[:, 1].astype(int), p[:, 0].astype(int)]]
    return p


# ------------------------------------------------------------ things to scatter

def tuft(rng, blades, tall, spread, wide, mat, seed_mat=None):
    """A fan of blades, each a tapering strip that bends over."""
    v, f, fm = [], [], []
    for _ in range(blades):
        a = rng.uniform(0, 2 * math.pi)
        lean = rng.uniform(0.1, 1.0) * spread
        h = tall * rng.uniform(0.55, 1.0)
        x0, y0 = rng.normal(0, spread * 0.12, 2)
        # its broad side faces the eye, as near as makes no odds
        i0 = len(v)
        steps = 4
        for k in range(steps + 1):
            t = k / steps
            r = lean * t ** 1.7
            w = wide * (1 - t * 0.75) / 2
            x, y, z = x0 + math.cos(a) * r, y0 + math.sin(a) * r, h * (t - 0.18 * t * t)
            v += [(x - w, y, z), (x + w, y, z)]
        for k in range(steps):
            f.append((i0 + 2 * k, i0 + 2 * k + 1, i0 + 2 * k + 3, i0 + 2 * k + 2))
            fm.append(0)
        if seed_mat and rng.random() < 0.5:
            i1 = len(v)
            x, y, z = v[-1]
            for dz in (-1.2, 2.2):
                v += [(x - 0.75, y, z + dz), (x + 0.75, y, z + dz)]
            f.append((i1, i1 + 1, i1 + 3, i1 + 2))
            fm.append(1)
    ob = mesh("tuft", v, f, mat, link=False)
    if seed_mat:
        ob.data.materials.append(seed_mat)
        ob.data.polygons.foreach_set("material_index", fm)
    return ob


def needles(rng, count, long, fan, wide, mat):
    """Fallen needles still in their bundle, lying flat."""
    v, f = [], []
    for _ in range(count):
        a = rng.normal(0, fan)
        l, bow = long * rng.uniform(0.75, 1.0), rng.normal(0, 0.1) * long
        i0 = len(v)
        for k in range(4):
            t = k / 3
            x, y = l * t, bow * math.sin(t * math.pi)
            for w in (-wide / 2, wide / 2):
                v.append((x * c - (y + w) * s, x * s + (y + w) * c, 0.5 + 0.7 * math.sin(t * math.pi) + rng.uniform(0, 0.3)))
        f += [(i0 + 2 * k, i0 + 2 * k + 1, i0 + 2 * k + 3, i0 + 2 * k + 2) for k in range(3)]
    return mesh("needles", v, f, mat, link=False)


def stone(rng, facets, rough, flat, mat, detail=3, bevel=0.0):
    """A stone about 1 px in radius (scale it up). [facets] planes knock its
    corners off (0 leaves a water-worn cobble); [flat] squashes it."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1.0)
    ob = bpy.context.object
    me = ob.data
    p = np.zeros(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", p)
    p = p.reshape(-1, 3)
    if facets:
        d = rng.normal(0, 1, (facets, 3))
        d /= np.linalg.norm(d, axis=1)[:, None]
        reach = rng.uniform(0.52, 0.86, facets)
        for a, r in zip(d, reach):
            over = np.maximum(p @ a - r, 0)
            p -= over[:, None] * a
    q = rng.normal(0, 1, (6, 3)) * 1.6
    ph = rng.uniform(0, 6.28, 6)
    p *= 1 + rough * np.sin(p @ q.T + ph).sum(1)[:, None] / 6
    p *= np.array([rng.uniform(0.85, 1.2), rng.uniform(0.7, 1.0), flat])
    me.vertices.foreach_set("co", (p * U).ravel())
    me.update()
    if not facets:
        me.shade_smooth()
    me.materials.append(mat)
    bpy.context.scene.collection.objects.unlink(ob)
    return ob


def cone(rng, long, wide, mat):
    """A cone on its side: rows of scales standing off a tapering core."""
    v, f = [], []
    rows, around = max(int(long / 1.5), 4), 9
    for r in range(rows):
        t = (r + 0.5) / rows
        rad = wide / 2 * math.sin(math.pi * (0.16 + 0.8 * t)) ** 0.7
        for k in range(around):
            a = 2 * math.pi * (k + 0.5 * (r % 2)) / around
            x = (t - 0.5) * long
            i = len(v)
            da = math.pi / around * 0.9
            for aa, rr, xx in ((a - da, rad * 0.72, x), (a + da, rad * 0.72, x), (a, rad * 1.18, x + long / rows * 1.1)):
                v.append((xx, math.cos(aa) * rr, wide * 0.42 + math.sin(aa) * rr))
            f.append((i, i + 1, i + 2))
    # the dark core
    i0 = len(v)
    for r in (0, 1):
        for k in range(8):
            a = 2 * math.pi * k / 8
            v.append(((r - 0.5) * long * 0.8, math.cos(a) * wide * 0.3, wide * 0.42 + math.sin(a) * wide * 0.3))
    f += [(i0 + k, i0 + (k + 1) % 8, i0 + 8 + (k + 1) % 8, i0 + 8 + k) for k in range(8)]
    return mesh("cone", v, f, mat, link=False)


def stick(rng, long, wide, mat, forks=1):
    """A shed twig or limb: a bent rod with a fork or two."""
    v, f = [], []

    def rod(p, a, l, w):
        pts = [np.array(p, float)]
        for _ in range(4):
            a += rng.normal(0, 0.22)
            pts.append(pts[-1] + np.array([math.cos(a), math.sin(a), 0]) * l / 4)
        i0 = len(v)
        for k, q in enumerate(pts):
            r = w / 2 * (1 - 0.14 * k)
            for m in range(5):
                b = 2 * math.pi * m / 5
                v.append(q + np.array([-math.sin(a) * math.cos(b) * r, math.cos(a) * math.cos(b) * r, r + math.sin(b) * r]))
        for k in range(4):
            for m in range(5):
                f.append((i0 + k * 5 + m, i0 + k * 5 + (m + 1) % 5, i0 + k * 5 + 5 + (m + 1) % 5, i0 + k * 5 + 5 + m))
        return pts, a

    pts, a = rod((-long / 2, 0, 0), 0.0, long, wide)
    for _ in range(forks):
        rod(pts[rng.integers(1, 4)], a + rng.choice([-1, 1]) * rng.uniform(0.5, 1.0), long * rng.uniform(0.25, 0.5), wide * 0.7)
    return mesh("stick", v, f, mat, link=False)


def leaf(rng, long, lobes, mat):
    """A dry leaf, curled at the edges; [lobes] for an oak's, 0 for smooth."""
    v = [(0, 0, 0.6)]
    k = 18
    for i in range(k):
        a = 2 * math.pi * i / k
        r = 0.5 * long * (0.78 + 0.26 * math.cos(a * lobes) if lobes else 0.9)
        x, y = math.cos(a) * r, math.sin(a) * r * 0.6
        v.append((x, y, 0.5 + abs(y) * 0.45 + rng.uniform(0, 0.5)))
    return mesh("leaf", v, [(0, i + 1, (i + 1) % k + 1) for i in range(k)], mat, link=False)
