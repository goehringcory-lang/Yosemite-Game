"""The Blender side: meshes in, two pictures out. One is the light (a white
clay render: how lit each spot is). The other says what each spot is: which
part (a number the painter turns into a color) and where on the unposed body
it lies, so buttons, stripes and brows can be drawn on it afterwards.

Meshes come in the kit's axes (x right, y up, z to the viewer).
"""
from __future__ import annotations

import math
import os
import warnings

import bpy
import numpy as np
from mathutils import Vector

warnings.filterwarnings("ignore", category=DeprecationWarning)
TMP = os.environ.get("BAKE_TMP", "/tmp")


class Scene:
    def __init__(self, w, h, scale, ss=4, center=(0, 0), samples=12, sun=(-0.55, 0.75, 0.62), fill=0.45, soft=0.12):
        """[param w] x [param h] art pixels, [param scale] of them to a unit;
        [param center] is the point of the scene at the picture's middle."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.w, self.h, self.ss = w, h, ss
        s = self.s = bpy.context.scene
        s.render.engine = "CYCLES"
        s.cycles.device = "CPU"
        s.render.use_persistent_data = True
        s.cycles.max_bounces = 2
        s.cycles.use_denoising = True
        self.samples = samples
        s.render.resolution_x, s.render.resolution_y = w * ss, h * ss
        s.render.film_transparent = True
        if os.environ.get("BAKE_THREADS"):
            s.render.threads_mode, s.render.threads = "FIXED", int(os.environ["BAKE_THREADS"])
        s.view_settings.view_transform = "Raw"
        s.render.image_settings.file_format = "OPEN_EXR"
        s.render.image_settings.color_depth = "32"
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = max(w, h) / scale
        cam.data.clip_end = 1000
        cam.location = (center[0], -200, center[1])
        cam.rotation_euler = (math.pi / 2, 0, 0)
        s.collection.objects.link(cam)
        s.camera = cam
        sun_ob = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun_ob.data.energy = math.pi
        sun_ob.data.angle = soft
        x, y, z = sun
        sun_ob.rotation_euler = Vector((x, -z, y)).to_track_quat("Z", "Y").to_euler()
        s.collection.objects.link(sun_ob)
        world = s.world = bpy.data.worlds.new("sky")
        world.use_nodes = True
        self.sky = world.node_tree.nodes["Background"]
        self.fill = fill
        self.mats = {n: self._data_mat(n) for n in ("part", "bind")}
        self.clay = self._clay()
        self.obs = []

    def _clay(self):
        m = bpy.data.materials.new("clay")
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (0.7, 0.7, 0.7, 1)
        b.inputs["Roughness"].default_value = 0.65
        b.inputs["Specular IOR Level"].default_value = 0.25
        return m

    def _data_mat(self, attr):
        m = bpy.data.materials.new(attr)
        m.use_nodes = True
        t = m.node_tree
        t.nodes.clear()
        a, e, o = (t.nodes.new(k) for k in ("ShaderNodeVertexColor", "ShaderNodeEmission", "ShaderNodeOutputMaterial"))
        a.layer_name = attr
        if attr == "part":
            # with how near the viewer it is
            split, pos, xyz, near, both = (t.nodes.new(k) for k in ("ShaderNodeSeparateColor", "ShaderNodeNewGeometry",
                "ShaderNodeSeparateXYZ", "ShaderNodeMath", "ShaderNodeCombineColor"))
            near.operation = "MULTIPLY_ADD"
            near.inputs[1].default_value, near.inputs[2].default_value = -1 / 64, 0.5
            t.links.new(a.outputs["Color"], split.inputs[0])
            t.links.new(pos.outputs["Position"], xyz.inputs[0])
            t.links.new(xyz.outputs[1], near.inputs[0])
            t.links.new(split.outputs[0], both.inputs[0])
            t.links.new(near.outputs[0], both.inputs[1])
            t.links.new(both.outputs[0], e.inputs["Color"])
        else:
            t.links.new(a.outputs["Color"], e.inputs["Color"])
        t.links.new(e.outputs[0], o.inputs[0])
        return m

    def add(self, v, faces, part=0, bind=None, smooth=True, subdiv=0, bump=None):
        """[param part]: a number, or one per face. [param bind]: where each
        vertex is on the unposed body (defaults to where it is)."""
        v = np.asarray(v, float)
        bind = v if bind is None else np.asarray(bind, float)
        parts = np.full(len(faces), part) if np.isscalar(part) else np.asarray(part)
        used = np.unique(np.fromiter((i for f in faces for i in f), np.int64))
        m = np.full(len(v), -1)
        m[used] = np.arange(len(used))
        p = v[used]
        me = bpy.data.meshes.new("m")
        sizes = np.array([len(f) for f in faces], np.int32)
        flat = np.fromiter((i for f in faces for i in f), np.int64)
        me.vertices.add(len(p))
        me.vertices.foreach_set("co", np.stack([p[:, 0], -p[:, 2], p[:, 1]], 1).astype(np.float32).ravel())
        me.loops.add(len(flat))
        me.loops.foreach_set("vertex_index", m[flat].astype(np.int32))
        me.polygons.add(len(faces))
        me.polygons.foreach_set("loop_start", np.r_[0, np.cumsum(sizes)[:-1]].astype(np.int32))
        me.update(calc_edges=True)
        n = len(me.loops)
        col = np.ones((n, 4), np.float32)
        col[:, 0] = np.repeat(parts, sizes) / 64.0
        me.color_attributes.new("part", "FLOAT_COLOR", "CORNER").data.foreach_set("color", col.ravel())
        col = np.ones((len(p), 4), np.float32)
        col[:, :3] = bind[used] / 64.0 + 0.5
        me.color_attributes.new("bind", "FLOAT_COLOR", "POINT").data.foreach_set("color", col.ravel())
        if smooth:
            me.shade_smooth()
        me.materials.append(self.clay)
        ob = bpy.data.objects.new("m", me)
        bpy.context.collection.objects.link(ob)
        if subdiv:
            ob.modifiers.new("s", "SUBSURF").render_levels = subdiv
        for size, strength in bump or ():
            t = bpy.data.textures.new("n", "CLOUDS")
            t.noise_scale = size
            d = ob.modifiers.new("d", "DISPLACE")
            d.texture, d.strength, d.mid_level = t, strength, 0.5
        self.obs.append(ob)
        return ob

    def clear(self, keep=0):
        """Takes out what was added, but for the first [param keep]."""
        for o in self.obs[keep:]:
            me = o.data
            bpy.data.objects.remove(o)
            bpy.data.meshes.remove(me)
        for t in list(bpy.data.textures):
            bpy.data.textures.remove(t)
        self.obs = self.obs[:keep]

    def border(self, x0, y0, x1, y1):
        """Only this part of the picture (art pixels) is rendered."""
        r = self.s.render
        r.use_border, r.use_crop_to_border = (x0, y0, x1, y1) != (0, 0, self.w, self.h), False
        r.border_min_x, r.border_max_x = x0 / self.w, x1 / self.w
        r.border_min_y, r.border_max_y = 1 - y1 / self.h, 1 - y0 / self.h

    def _shot(self, path):
        self.s.render.filepath = path
        bpy.ops.render.render(write_still=True)
        im = bpy.data.images.load(path, check_existing=False)
        im.colorspace_settings.name = "Non-Color"
        a = np.empty(self.w * self.ss * self.h * self.ss * 4, np.float32)
        im.pixels.foreach_get(a)
        bpy.data.images.remove(im)
        os.remove(path)
        return a.reshape(self.h * self.ss, self.w * self.ss, 4)[::-1]

    def render(self, light=True):
        """(light, part, bind, near) at ss times the art's size; part is 0
        where there's nothing."""
        s, vl = self.s, self.s.view_layers[0]
        path = os.path.join(TMP, f"bake{os.getpid()}.exr")
        lum = None
        if light:
            vl.material_override = None
            s.cycles.samples = self.samples
            s.cycles.use_denoising = False
            self.sky.inputs[1].default_value = self.fill
            a = self._shot(path)
            lum = a[..., :3].mean(-1) / np.maximum(a[..., 3], 1e-3)
        s.cycles.samples = 1
        s.cycles.use_denoising = False
        s.cycles.filter_width = 0.01
        self.sky.inputs[1].default_value = 0
        vl.material_override = self.mats["part"]
        a = self._shot(path)
        part = np.where(a[..., 3] > 0.5, np.rint(a[..., 0] * 64), 0).astype(int)
        near = np.where(part > 0, (a[..., 1] - 0.5) * 64, -99.0)
        vl.material_override = self.mats["bind"]
        b = (self._shot(path)[..., :3] - 0.5) * 64
        vl.material_override = None
        s.cycles.filter_width = 1.5
        return lum, part, b, near
