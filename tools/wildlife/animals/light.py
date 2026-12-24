"""Blender's light on an animal: the figure's heights (pose.Fig) made into a
surface, its coat roughened, and rendered under a sun from the upper left and
an open sky. The answer is a tone for every sample, 0 deep to 3 light.
"""
from __future__ import annotations

import math
import os
import warnings

import numpy as np

warnings.filterwarnings("ignore", category=DeprecationWarning)
try:
    import bpy
    from mathutils import Vector
except ImportError:
    bpy = None

TMP = os.environ.get("BAKE_TMP", "/tmp")
## The light as rendered, and the tone it's read as.
LIGHT = [0.10, 0.32, 0.58, 0.86, 1.08]
TONE = [-0.2, 0.55, 1.45, 2.3, 3.1]
SUN, SKY = (-0.40, 0.66, 0.78), 0.40

_scene = None


def _setup(w, h, fine):
    global _scene
    key = (w, h, fine)
    if _scene and _scene[0] == key:
        return _scene[1]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = "CYCLES"
    s.cycles.device = "CPU"
    s.cycles.samples = 6
    s.cycles.use_denoising = False
    s.cycles.max_bounces = 1
    s.cycles.use_adaptive_sampling = False
    s.render.threads_mode, s.render.threads = "FIXED", 1
    s.render.resolution_x, s.render.resolution_y = w, h
    s.render.film_transparent = True
    s.view_settings.view_transform = "Raw"
    s.render.image_settings.file_format = "OPEN_EXR"
    s.render.image_settings.color_depth = "32"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type, cam.data.ortho_scale, cam.data.clip_end = "ORTHO", max(w, h) / fine, 500
    cam.location = (0, 0, 200)
    s.collection.objects.link(cam)
    s.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy, sun.data.angle = math.pi, 0.25
    sun.rotation_euler = Vector(SUN).to_track_quat("Z", "Y").to_euler()
    s.collection.objects.link(sun)
    world = s.world = bpy.data.worlds.new("sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[1].default_value = SKY
    m = bpy.data.materials.new("coat")
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (0.8, 0.8, 0.8, 1)
    b.inputs["Roughness"].default_value = 0.8
    b.inputs["Specular IOR Level"].default_value = 0.2
    _scene = (key, (s, m))
    return _scene[1]


def _coat(shape, fine):
    """Locks of hair: noise drawn out along the body and a little down, the
    same for every frame so a coat doesn't boil."""
    from scipy.ndimage import gaussian_filter
    rng = np.random.default_rng(7)
    h, w = shape
    out = np.zeros(shape)
    for size, by in ((1.5, 1.0), (0.7, 0.5)):
        n = gaussian_filter(rng.standard_normal((h * 2, w * 2)), (size * fine * 0.45, size * fine * 1.3))
        y, x = np.mgrid[0:h, 0:w]
        n = n[(y - x // 3) % (h * 2), x]
        out += by * n / n.std()
    return out


def render(high, fur, fine):
    """[high]: how far each sample stands out, in pixels (nan: nothing).
    [fur]: how rough it is there."""
    h, w = high.shape
    on = ~np.isnan(high)
    if not on.any():
        return np.zeros(high.shape)
    z = np.where(on, high, -6.0) + _coat(high.shape, fine) * fur * 0.55 * on
    if bpy is None:
        gy, gx = np.gradient(np.where(on, z, 0.0), 1.0 / fine)
        n = np.sqrt(gx ** 2 + gy ** 2 + 1)
        s = np.array(SUN) / np.linalg.norm(SUN)
        lum = np.maximum((-gx * s[0] + gy * s[1] + s[2]) / n, 0) + SKY * 0.8
    else:
        lum = _blender(z, on, fine)
    return np.interp(lum, LIGHT, TONE)


def _blender(z, on, fine):
    h, w = z.shape
    s, coat = _setup(w, h, fine)
    x = (np.arange(w) + 0.5 - w / 2) / fine
    y = (h / 2 - np.arange(h) - 0.5) / fine
    X, Y = np.meshgrid(x, y)
    # only what's there, and a skirt round it so its edges are round
    near = on.copy()
    near[1:] |= on[:-1]; near[:-1] |= on[1:]; near[:, 1:] |= on[:, :-1]; near[:, :-1] |= on[:, 1:]
    low = np.where(on, z, z[on].min() - 1.0)
    i = np.arange(h * w).reshape(h, w)
    ok = near[:-1, :-1] & near[1:, :-1] & near[1:, 1:] & near[:-1, 1:]
    f = np.stack([i[1:, :-1], i[1:, 1:], i[:-1, 1:], i[:-1, :-1]], -1)[ok]
    used = np.unique(f)
    m = np.zeros(h * w, np.int32)
    m[used] = np.arange(len(used))
    me = bpy.data.meshes.new("a")
    co = np.stack([X, Y, low], -1).reshape(-1, 3)[used].astype(np.float32)
    me.vertices.add(len(co))
    me.vertices.foreach_set("co", co.ravel())
    me.loops.add(f.size)
    me.loops.foreach_set("vertex_index", m[f].astype(np.int32).ravel())
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.arange(len(f), dtype=np.int32) * 4)
    me.update(calc_edges=True)
    me.shade_smooth()
    me.materials.append(coat)
    ob = bpy.data.objects.new("a", me)
    s.collection.objects.link(ob)
    path = os.path.join(TMP, f"animal{os.getpid()}.exr")
    s.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path, check_existing=False)
    im.colorspace_settings.name = "Non-Color"
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    os.remove(path)
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    a = a.reshape(h, w, 4)[::-1]
    return a[..., :3].mean(-1) / np.maximum(a[..., 3], 1e-2) / 0.8
