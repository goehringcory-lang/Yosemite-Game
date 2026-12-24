"""Models lit in Blender and handed back as the game's own pixel art.

A [Scene] is a small stage: X runs right, Y away from you and Z up, in metres,
seen by a camera with no perspective at a set number of pixels to the metre.
Every material is a ramp of flat colours, dark to light, not a shader. The
stage is rendered twice, once in plain grey for the light and once for which
material shows at each pixel, and each pixel takes the colour its light picks
off its material's ramp. So a render is flat tones with hard edges from the
start; stray pixels are then cleaned away as climb_wall_pixels.py does.

The sun stands upper left and a little toward you, as in all the game's art.
"""

import math
import os
import tempfile

import bpy
import numpy as np
from PIL import Image
from mathutils import Vector

from scipy import ndimage

from climb_wall_pixels import clean

SUN = (-0.62, -0.42, 0.72)
SUN_POWER = 3.2
SKY = 0.24
INK = "15141c"


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class Scene:
    """w x h pixels, ppm of them to a metre, the world's origin standing at
    pixel [origin]; the camera looks down at [elev] degrees."""

    def __init__(self, w, h, ppm, origin, elev=0.0, sun=SUN, sky=SKY, samples=24):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        self.w, self.h, self.ppm, self.origin = w, h, ppm, origin
        self.elev = math.radians(elev)
        self.mats, self.ramps, self.amps, self.lifts = [], [], [], []
        sc = self.sc = bpy.context.scene
        sc.render.engine = "CYCLES"
        sc.cycles.device = "CPU"
        sc.cycles.samples = samples
        sc.cycles.max_bounces = 3
        sc.cycles.pixel_filter_type = "BOX"
        sc.render.resolution_x, sc.render.resolution_y = w, h
        sc.render.dither_intensity = 0.0
        sc.render.film_transparent = True
        sc.view_settings.view_transform = "Raw"
        e = self.elev
        up = Vector((0, math.sin(e), math.cos(e)))
        fwd = Vector((0, math.cos(e), -math.sin(e)))
        mid = Vector((1, 0, 0)) * ((w / 2 - origin[0]) / ppm) + up * ((origin[1] - h / 2) / ppm)
        cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
        cam.data.type = "ORTHO"
        cam.data.ortho_scale = max(w, h) / ppm
        cam.data.clip_end = 1000
        cam.location = mid - fwd * 200
        cam.rotation_euler = (math.pi / 2 - e, 0, 0)
        sc.collection.objects.link(cam)
        sc.camera = cam
        lamp = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        lamp.data.energy = SUN_POWER
        lamp.data.angle = math.radians(1.0)
        lamp.rotation_euler = Vector(sun).to_track_quat("Z", "Y").to_euler()
        sc.collection.objects.link(lamp)
        world = bpy.data.worlds.new("sky")
        world.use_nodes = True
        world.node_tree.nodes["Background"].inputs["Strength"].default_value = sky
        world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
        sc.world = world

    # ------------------------------------------------------------ materials

    def mat(self, ramp, grain=None, amp=0.0, stretch=(1, 1, 1), bump=0.0, coords="Object", lift=0.0):
        """A material: its [ramp], and [grain], the size in metres of a mottle
        that moves the tone up and down by [amp] (a share of the ramp), pulled
        out by [stretch]; [bump] roughens the surface with the same mottle,
        and [lift] moves every tone up or down the ramp by a share of it."""
        m = bpy.data.materials.new("m%d" % len(self.mats))
        m.use_nodes = True
        n, l = m.node_tree.nodes, m.node_tree.links
        n.clear()
        out = n.new("ShaderNodeOutputMaterial")
        dif = n.new("ShaderNodeBsdfDiffuse")
        dif.inputs["Color"].default_value = (0.6, 0.6, 0.6, 1)
        em = n.new("ShaderNodeEmission")
        col = n.new("ShaderNodeCombineColor")
        col.inputs[0].default_value = (len(self.mats) + 1) * 4 / 255.0
        col.inputs[1].default_value = 0.5
        col.inputs[2].default_value = 0.0
        l.new(col.outputs[0], em.inputs["Color"])
        if grain:
            co = n.new("ShaderNodeTexCoord")
            mp = n.new("ShaderNodeMapping")
            mp.inputs["Scale"].default_value = [1.0 / (grain * s) for s in stretch]
            tex = n.new("ShaderNodeTexNoise")
            tex.inputs["Detail"].default_value = 2.0
            tex.inputs["Scale"].default_value = 1.0
            l.new(co.outputs[coords], mp.inputs[0])
            l.new(mp.outputs[0], tex.inputs["Vector"])
            l.new(tex.outputs[0], col.inputs[1])
            if bump:
                b = n.new("ShaderNodeBump")
                b.inputs["Distance"].default_value = bump
                l.new(tex.outputs[0], b.inputs["Height"])
                l.new(b.outputs[0], dif.inputs["Normal"])
        self.mats.append((m, out, dif, em))
        self.ramps.append([rgb(c) for c in ramp])
        self.amps.append(amp)
        self.lifts.append(lift)
        return m

    # --------------------------------------------------------------- shapes

    def mesh(self, verts, faces, mat, smooth=False, which=None):
        me = bpy.data.meshes.new("me")
        verts = np.asarray(verts, np.float32)
        if isinstance(faces, np.ndarray) and faces.ndim == 2:
            k = faces.shape[1]
            me.vertices.add(len(verts))
            me.vertices.foreach_set("co", verts.ravel())
            me.loops.add(faces.size)
            me.loops.foreach_set("vertex_index", faces.astype(np.int32).ravel())
            me.polygons.add(len(faces))
            me.polygons.foreach_set("loop_start", np.arange(len(faces), dtype=np.int32) * k)
            me.update(calc_edges=True)
        else:
            me.from_pydata([tuple(map(float, v)) for v in verts], [], faces)
        for m in mat if isinstance(mat, (list, tuple)) else [mat]:
            me.materials.append(m)
        if which is not None:
            me.polygons.foreach_set("material_index", np.asarray(which, np.int32).ravel())
        if smooth:
            me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
        ob = bpy.data.objects.new("ob", me)
        self.sc.collection.objects.link(ob)
        return ob

    def field(self, xs, ys, z, mat, which=None, smooth=True):
        """Ground: heights [z] over the grid of [xs] by [ys] (rows go away)."""
        gx, gy = np.meshgrid(xs, ys)
        gh, gw = z.shape
        idx = np.arange(gh * gw).reshape(gh, gw)
        faces = np.stack([idx[:-1, :-1], idx[:-1, 1:], idx[1:, 1:], idx[1:, :-1]], -1).reshape(-1, 4)
        w = None if which is None else np.asarray(which)[:-1, :-1]
        return self.mesh(np.stack([gx, gy, z], -1).reshape(-1, 3), faces, mat, smooth, w)

    def copy(self, ob, at, turn=0.0, size=1.0, tilt=0.0):
        """Another of [ob], sharing its mesh."""
        o = bpy.data.objects.new("copy", ob.data)
        o.location, o.rotation_euler = at, (tilt, 0, turn)
        o.scale = (size,) * 3 if isinstance(size, (int, float)) else size
        self.sc.collection.objects.link(o)
        return o

    def tube(self, points, radii, mat, sides=8, smooth=True, squash=None):
        """A limb, pole or rope through [points], as thick as [radii]; with
        [squash], (across, up) shares of the radius."""
        pts = [Vector(p) for p in points]
        if isinstance(radii, (int, float)):
            radii = [radii] * len(pts)
        verts, faces = [], []
        side = None
        for i, p in enumerate(pts):
            d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            if side is None:
                side = d.cross(Vector((0, 0, 1)))
                if side.length < 0.1:
                    side = Vector((1, 0, 0))
            side = (side - d * side.dot(d)).normalized()
            up = side.cross(d)
            for k in range(sides):
                a = math.tau * k / sides
                sx, sy = squash or (1, 1)
                verts.append(p + (side * math.cos(a) * sx + up * math.sin(a) * sy) * radii[i])
        n = len(pts)
        for i in range(n - 1):
            for k in range(sides):
                a, b = i * sides + k, i * sides + (k + 1) % sides
                faces.append([a, b, b + sides, a + sides])
        faces.append(list(range(sides))[::-1])
        faces.append([(n - 1) * sides + k for k in range(sides)])
        return self.mesh(verts, faces, mat, smooth)

    def ball(self, at, r, mat, rough=0.0, seed=0, detail=3, turn=(0, 0, 0)):
        """A ball, or with three radii an egg; [rough] breaks it into a stone."""
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=detail, radius=1.0, location=at, rotation=turn)
        ob = bpy.context.object
        ob.scale = (r,) * 3 if isinstance(r, (int, float)) else r
        ob.data.materials.append(mat)
        if rough:
            rng = np.random.default_rng(seed)
            co = np.empty(len(ob.data.vertices) * 3, np.float32)
            ob.data.vertices.foreach_get("co", co)
            co = co.reshape(-1, 3)
            # flat faces struck off all round, as granite breaks
            for _ in range(11):
                d = rng.normal(size=3)
                d /= np.linalg.norm(d)
                cut = rng.uniform(1.0 - rough, 1.0)
                over = np.maximum(co @ d - cut, 0)
                co -= over[:, None] * d
            ob.data.vertices.foreach_set("co", co.ravel())
        else:
            for p in ob.data.polygons:
                p.use_smooth = True
        return ob

    def box(self, at, size, mat, bevel=0.0, turn=(0, 0, 0)):
        """A box [size] across, standing with its middle at [at]."""
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=at, rotation=turn)
        ob = bpy.context.object
        ob.scale = size
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        ob.data.materials.append(mat)
        if bevel:
            b = ob.modifiers.new("b", "BEVEL")
            b.width, b.segments = bevel, 2
        return ob

    # ----------------------------------------------------------- the picture

    def _pass(self, lit, path):
        for m, out, dif, em in self.mats:
            links = m.node_tree.links
            for k in list(out.inputs["Surface"].links):
                links.remove(k)
            links.new((dif if lit else em).outputs[0], out.inputs["Surface"])
        c, s = self.sc.cycles, self.sc.render.image_settings
        keep = c.samples
        c.use_denoising = lit
        c.filter_width = 1.0 if lit else 0.01
        if not lit:
            c.samples = 1
        s.file_format = "PNG"
        s.color_mode, s.color_depth = ("BW", "16") if lit else ("RGBA", "8")
        self.sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        c.samples = keep

    def shot(self, tidy=2, outline=None, gain=1.0, crumbs=0):
        """The picture, as RGBA. [outline] draws a one-pixel line of that
        colour round what stands clear of the background, and pieces smaller than
        [crumbs] pixels that touch nothing are dropped."""
        with tempfile.TemporaryDirectory() as tmp:
            a, b = os.path.join(tmp, "a.png"), os.path.join(tmp, "b.png")
            self._pass(True, a)
            self._pass(False, b)
            light = np.asarray(Image.open(a), np.float32) / 65535.0
            ids = np.asarray(Image.open(b).convert("RGBA"), np.float32)
        which = np.rint(ids[..., 0] / 4.0).astype(int) * (ids[..., 3] > 127)
        full = 0.6 * (SUN_POWER / math.pi + SKY)
        v = np.clip(light * gain / full, 0, 1) ** 0.62
        v += (ids[..., 1] / 255.0 - 0.5) * 2.0 * np.array([0.0] + self.amps, np.float32)[which]
        v += np.array([0.0] + self.lifts, np.float32)[which]
        # material and tone in one number, so cleaning keeps both whole
        t = np.zeros(which.shape, np.int32)
        for i, ramp in enumerate(self.ramps):
            at = which == i + 1
            t[at] = (i + 1) * 16 + np.clip((v[at] * len(ramp)).astype(int), 0, len(ramp) - 1)
        if tidy:
            t = clean(t, tidy)
        if crumbs:
            lump, n = ndimage.label(t > 0, np.ones((3, 3)))
            size = ndimage.sum(t > 0, lump, range(n + 1))
            t[size[lump] < crumbs] = 0
        table = np.zeros(((len(self.ramps) + 2) * 16, 4), np.uint8)
        for i, ramp in enumerate(self.ramps):
            for k, c in enumerate(ramp):
                table[(i + 1) * 16 + k] = (*c, 255)
        im = table[t]
        if outline:
            on = np.pad(t > 0, 1)
            near = on[:-2, 1:-1] | on[2:, 1:-1] | on[1:-1, :-2] | on[1:-1, 2:]
            im[near & (t == 0)] = (*rgb(outline), 255)
        return Image.fromarray(im, "RGBA")


def swell(xs, ys, size, seed, octaves=3):
    """Smooth noise over the grid of [xs] by [ys], about -1..1, its broadest
    swells [size] metres (or (across, away)) apart."""
    sx, sy = size if isinstance(size, tuple) else (size, size)
    rng = np.random.default_rng(seed)
    out = np.zeros((len(ys), len(xs)), np.float32)
    amp = 1.0
    for _ in range(octaves):
        u, v = (xs - xs[0]) / sx, (ys - ys[0]) / sy
        g = rng.uniform(-1, 1, (int(v[-1]) + 3, int(u[-1]) + 3))
        iu, iv = u.astype(int), v.astype(int)
        fu, fv = u - iu, (v - iv)[:, None]
        fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
        a = g[iv][:, iu] * (1 - fu) + g[iv][:, iu + 1] * fu
        b = g[iv + 1][:, iu] * (1 - fu) + g[iv + 1][:, iu + 1] * fu
        out += amp * (a * (1 - fv) + b * fv)
        sx, sy, amp = sx / 2.1, sy / 2.1, amp * 0.5
    return out


def looped(w, h, across, down, seed):
    """Smooth noise w x h that meets itself on every side, with [across] by
    [down] swells to the picture."""
    rng = np.random.default_rng(seed)
    g = rng.uniform(-1, 1, (down, across))
    u, v = np.arange(w) / w * across, np.arange(h) / h * down
    iu, iv = u.astype(int), v.astype(int)
    fu, fv = u - iu, (v - iv)[:, None]
    fu, fv = fu * fu * (3 - 2 * fu), fv * fv * (3 - 2 * fv)
    ju, jv = (iu + 1) % across, (iv + 1) % down
    a = g[iv][:, iu] * (1 - fu) + g[iv][:, ju] * fu
    b = g[jv][:, iu] * (1 - fu) + g[jv][:, ju] * fu
    return a * (1 - fv) + b * fv
