"""Puts a plant's mesh in a Blender scene and renders what the pixel stage
needs: the light on it, what each spot is made of, and where snow would lie.

The camera looks straight on with no perspective, a little down, as the
game's tall pictures are drawn. The sun stands high on the left, a little
toward you: the game's one light.
"""
from __future__ import annotations

import math
import os
import tempfile

import bpy
import mathutils
import numpy as np

SUN = (-0.62, -0.5, 0.70)
FINE = 3  # render pixels to a picture pixel, each way
IDS = 64.0


def _material(name: str, build) -> bpy.types.Material:
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    t = m.node_tree
    t.nodes.clear()
    out = t.nodes.new("ShaderNodeOutputMaterial")
    t.links.new(build(t), out.inputs["Surface"])
    return m


def _lit(t):
    n = t.nodes.new("ShaderNodeAttribute")
    n.attribute_name = "lit_by"
    d = t.nodes.new("ShaderNodeBsdfDiffuse")
    d.inputs["Color"].default_value = (0.5, 0.5, 0.5, 1)
    t.links.new(n.outputs["Vector"], d.inputs["Normal"])
    # light filters through a crown: leaves stop only part of it
    leaf = t.nodes.new("ShaderNodeAttribute")
    leaf.attribute_name = "airy"
    ray = t.nodes.new("ShaderNodeLightPath")
    both = t.nodes.new("ShaderNodeMath")
    both.operation = "MULTIPLY"
    t.links.new(leaf.outputs["Fac"], both.inputs[0])
    t.links.new(ray.outputs["Is Shadow Ray"], both.inputs[1])
    mix = t.nodes.new("ShaderNodeMixShader")
    t.links.new(both.outputs[0], mix.inputs["Fac"])
    t.links.new(d.outputs[0], mix.inputs[1])
    t.links.new(t.nodes.new("ShaderNodeBsdfTransparent").outputs[0], mix.inputs[2])
    return mix.outputs[0]


def _what(t):
    n = t.nodes.new("ShaderNodeAttribute")
    n.attribute_name = "what"
    e = t.nodes.new("ShaderNodeEmission")
    t.links.new(n.outputs["Color"], e.inputs["Color"])
    return e.outputs[0]


class Scene:
    def __init__(self, mesh, w: int, h: int, foot: float, pitch: float, airy: dict[str, float]) -> None:
        """w, h in picture pixels; foot: how many of them lie under the foot;
        airy: how much sun each material lets through (0 for wood)."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.w, self.h = w, h
        v, n, m, val = mesh.arrays()
        k = len(v)
        # looking down shortens what stands up: give it back
        v = v.copy()
        v[..., 2] /= math.cos(pitch)
        me = bpy.data.meshes.new("plant")
        me.vertices.add(k * 3)
        me.vertices.foreach_set("co", v.ravel())
        me.loops.add(k * 3)
        me.loops.foreach_set("vertex_index", np.arange(k * 3, dtype=np.int32))
        me.polygons.add(k)
        me.polygons.foreach_set("loop_start", np.arange(k, dtype=np.int32) * 3)
        a = me.attributes.new("lit_by", "FLOAT_VECTOR", "POINT")
        a.data.foreach_set("vector", n.ravel())
        what = np.ones((k * 3, 4), np.float32)
        what[:, 0] = np.repeat((m + 1) / IDS, 3)
        what[:, 1] = np.clip(val.ravel(), 0, 1)
        what[:, 2] = np.repeat(n[..., 2].mean(1) * 0.5 + 0.5, 3)
        a = me.attributes.new("what", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", what.ravel())
        a = me.attributes.new("airy", "FLOAT", "POINT")
        a.data.foreach_set("value", np.repeat(np.array([airy.get(nm, 0.0) for nm in mesh.mats], np.float32)[m], 3))
        me.update(calc_edges=True)
        ob = bpy.data.objects.new("plant", me)
        self.lit, self.what = _material("lit", _lit), _material("what", _what)
        me.materials.append(self.lit)
        sc = self.sc = bpy.context.scene
        sc.collection.objects.link(ob)
        self.me = me
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.use_denoising = False
        sc.cycles.use_adaptive_sampling = False
        sc.cycles.max_bounces = 2
        sc.cycles.transparent_max_bounces = 24
        sc.render.threads_mode = "FIXED"
        sc.render.threads = 1
        sc.render.resolution_x, sc.render.resolution_y = w * FINE, h * FINE
        sc.render.film_transparent = True
        sc.view_settings.view_transform = "Raw"
        sc.render.image_settings.file_format = "OPEN_EXR"
        sc.render.image_settings.color_depth = "32"
        sc.render.image_settings.color_mode = "RGBA"
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = max(w, h) / 2.0
        cam.data.clip_end = 4000
        middle = (h / 2.0 - foot) / 2.0
        away = mathutils.Vector((0, -math.cos(pitch), math.sin(pitch)))
        up = mathutils.Vector((0, math.sin(pitch), math.cos(pitch)))
        cam.location = away * 1500 + up * middle
        cam.rotation_euler = (math.pi / 2 - pitch, 0, 0)
        sc.collection.objects.link(cam)
        sc.camera = cam
        self.sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sc.collection.objects.link(self.sun)
        self.sky = bpy.data.worlds.new("sky")
        self.sky.use_nodes = True
        sc.world = self.sky

    def _shoot(self, mat, samples: int, sharp: bool) -> np.ndarray:
        self.me.materials[0] = mat
        self.sc.cycles.samples = samples
        self.sc.cycles.filter_width = 0.01 if sharp else 1.0
        self.sc.cycles.pixel_filter_type = "BOX"
        fd, path = tempfile.mkstemp(suffix=".exr")
        os.close(fd)
        self.sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(path)
        im.colorspace_settings.name = "Non-Color"
        px = np.empty(self.w * self.h * FINE * FINE * 4, np.float32)
        im.pixels.foreach_get(px)
        bpy.data.images.remove(im)
        os.remove(path)
        return px.reshape(self.h * FINE, self.w * FINE, 4)[::-1]

    def _light(self, toward, strength: float, soft: float, sky: float) -> None:
        self.sun.rotation_euler = mathutils.Vector(toward).to_track_quat("Z", "Y").to_euler()
        self.sun.data.energy = strength
        self.sun.data.angle = math.radians(soft)
        self.sky.node_tree.nodes["Background"].inputs["Strength"].default_value = sky

    def light(self) -> np.ndarray:
        """1 is full sun, square on."""
        self._light(SUN, 4.6, 3.0, 0.8)
        return self._shoot(self.lit, 6, False)[..., 0]

    def material(self) -> np.ndarray:
        """(material number or -1, value, how far it faces up) for every render pixel."""
        a = self._shoot(self.what, 1, True)
        return np.stack([np.where(a[..., 3] > 0.5, np.round(a[..., 0] * IDS) - 1, -1), a[..., 1], a[..., 2] * 2 - 1], -1)

    def snowfall(self) -> np.ndarray:
        """How open to the sky straight above each spot is, and how level."""
        self._light((-0.1, -0.12, 1.0), 6.3, 25.0, 0.0)
        return self._shoot(self.lit, 6, False)[..., 0]
