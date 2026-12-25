"""Lights a Solid in Blender and brings back what the pixel painter needs.

Everything is one plain grey while the sun is on it, so the first render is
only light: planes, cast shadows, the soft dark in corners. The second is no
light at all, only names: which ramp and tone each thing is painted in, and
how far away it is.
"""
from __future__ import annotations

import math
import os
import tempfile

import bpy
import mathutils
import numpy as np

from solid import PITCH, SIN, COS, RAMP, Solid, spot

SCALE = 0.1                     # one game pixel, in Blender's units
DRAFT = bool(os.environ.get("DRAFT"))           # quicker and rougher, to look at
OVER = 3 if DRAFT else 4        # samples across a game pixel
SKY = (0.12, 1.15)              # from below, from overhead
TOWARD = (-0.60, -0.62, 0.66)   # the sun: high on the left, in front


def _material(kind):
    m = bpy.data.materials.new(kind)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    if kind == "grey":
        b = nt.nodes.new("ShaderNodeBsdfDiffuse")
        b.inputs["Color"].default_value = (0.5, 0.5, 0.5, 1)
        nt.links.new(b.outputs[0], out.inputs[0])
    else:
        e = nt.nodes.new("ShaderNodeEmission")
        a = nt.nodes.new("ShaderNodeAttribute")
        a.attribute_name = "paint"
        nt.links.new(a.outputs["Color"], e.inputs["Color"])
        nt.links.new(e.outputs[0], out.inputs[0])
    return m


def _behind(cv: Solid, q):
    """A corner of the snow, pushed back if it would hang over a sign's words."""
    x, back, z = q
    y = -back * SIN - z * COS                           # its place in the picture (see spot)
    for X, Y, W, H, p in cv.clear:
        if X <= x <= X + W and Y <= y <= Y + H and -back > p:
            return spot(x, y, p)
    return q


def _mesh(cv: Solid, snow: bool):
    v, f, c, s = list(cv.verts), list(cv.faces), list(cv.paint), list(cv.smooth)
    if snow:
        gone = {i for a, b in cv.summer for i in range(a, b)}
        f, c, s = ([q for i, q in enumerate(k) if i not in gone] for k in (f, c, s))
        n = len(v)
        v += [_behind(cv, q) for q in cv.snow[0]]
        f += [[i + n for i in q] for q in cv.snow[1]]
        c += cv.snow[2]
        s += cv.snow[3]
    co = np.array(v, np.float32) * SCALE
    size = np.array([len(q) for q in f], np.int32)
    me = bpy.data.meshes.new("building")
    me.vertices.add(len(co))
    me.vertices.foreach_set("co", co.ravel())
    loops = np.concatenate([np.array(q, np.int32) for q in f])
    me.loops.add(len(loops))
    me.loops.foreach_set("vertex_index", loops)
    me.polygons.add(len(f))
    me.polygons.foreach_set("loop_start", np.concatenate([[0], np.cumsum(size)[:-1]]).astype(np.int32))
    me.polygons.foreach_set("use_smooth", np.array(s, bool))
    me.update(calc_edges=True)
    a = me.attributes.new("paint", "FLOAT_COLOR", "FACE")
    # red: the ramp; green: its tone (+1, so it is never below 0); blue: solid here
    col = np.ones((len(f), 4), np.float32)
    pc = np.array(c, np.float32)
    col[:, 0], col[:, 1] = pc[:, 0] / 64.0, (pc[:, 1] + 1) / 8.0
    a.data.foreach_set("color", col.ravel())
    ob = bpy.data.objects.new("building", me)
    bpy.context.collection.objects.link(ob)
    return ob


def _scene(W, H, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    r = sc.render
    r.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 3
    sc.cycles.seed = 7
    r.resolution_x, r.resolution_y = W * OVER, H * OVER
    if os.environ.get("ONE_THREAD"):
        r.threads_mode, r.threads = "FIXED", 1
    r.film_transparent = True
    r.image_settings.file_format = "OPEN_EXR"
    r.image_settings.color_depth = "32"
    r.image_settings.color_mode = "RGBA"
    r.use_persistent_data = False
    sc.view_settings.view_transform = "Raw"
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = max(W, H) * SCALE
    cam.data.clip_end = 1000
    cam.rotation_euler = (math.pi / 2 - PITCH, 0, 0)
    # the picture's middle: up = z cos - p sin = -H/2, from 200 back
    far = 200.0
    up = mathutils.Vector((0, SIN, COS)) * (-H / 2 * SCALE)
    back = mathutils.Vector((0, -COS, SIN)) * far
    cam.location = mathutils.Vector((W / 2 * SCALE, 0, 0)) + up + back
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.4
    sun.data.angle = math.radians(1.2)
    sun.rotation_euler = mathutils.Vector(TOWARD).to_track_quat("Z", "Y").to_euler()
    sc.collection.objects.link(sun)
    w = bpy.data.worlds.new("sky")
    w.use_nodes = True
    bg = w.node_tree.nodes["Background"]
    # bright overhead, dim at the horizon, a little back from the ground
    nt = w.node_tree
    at = nt.nodes.new("ShaderNodeTexCoord")
    part = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeMapRange")
    for k, v in zip(("From Min", "From Max", "To Min", "To Max"), (-0.6, 0.9, SKY[0], SKY[1])):
        ramp.inputs[k].default_value = v
    nt.links.new(at.outputs["Generated"], part.inputs[0])
    nt.links.new(part.outputs["Z"], ramp.inputs["Value"])
    nt.links.new(ramp.outputs["Result"], bg.inputs["Strength"])
    sc.world = w
    return sc


def _shoot(sc, W, H):
    path = os.path.join(tempfile.gettempdir(), f"building_{os.getpid()}.exr")
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(path)
    im.colorspace_settings.name = "Non-Color"
    a = np.empty(W * OVER * H * OVER * 4, np.float32)
    im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    os.remove(path)
    return a.reshape(H * OVER, W * OVER, 4)[::-1]


def render(cv: Solid, snow=False, samples=8 if DRAFT else 20):
    """(light, names, solid) at OVER samples a pixel. A sunlit wall is 1."""
    sc = _scene(cv.W, cv.H, samples)
    ob = _mesh(cv, snow)
    ob.data.materials.append(_material("grey"))
    lum = _shoot(sc, cv.W, cv.H)
    ob.data.materials[0] = _material("name")
    sc.cycles.samples = 1
    sc.cycles.use_denoising = False
    sc.cycles.pixel_filter_type = "BOX"
    sc.render.filter_size = 0.01
    name = _shoot(sc, cv.W, cv.H)
    return lum[..., 1] / WALL, name


def _wall_light() -> float:
    """What a plain wall facing you gets from this sun and sky."""
    t = np.array(TOWARD) / np.linalg.norm(TOWARD)
    d = np.random.default_rng(1).normal(size=(200000, 3))
    d /= np.linalg.norm(d, axis=1)[:, None]
    face = np.maximum(-d[:, 1], 0)
    sky = SKY[0] + (SKY[1] - SKY[0]) * np.clip((d[:, 2] + 0.6) / 1.5, 0, 1)
    return 0.5 * (3.4 / math.pi * max(0.0, -t[1]) + 0.92 * float((sky * face).sum() / face.sum())) * 0.60        # as Cycles measures it


WALL = _wall_light()
