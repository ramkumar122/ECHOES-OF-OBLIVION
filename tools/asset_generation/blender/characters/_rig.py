"""Shared rig/primitive kit for the character scripts (ART-6). Authored in Godot coordinates (x right, y up, -z forward, metres).
Bones are straight along +-Z (Blender) with roll 0, so pose_bone.rotation_euler.x swings about the world X axis:
on a bone hanging DOWN +x swings it forward; on a bone pointing UP +x swings it backward. y twists, z bends sideways."""
import bpy, bmesh, os, sys, math
from mathutils import Matrix, Vector
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d, os.path.join(_d, "..")]
import common
from common import to_blender

FPS = 30
common.reset()  # once, at import: scripts create materials before the Rig
_mat_cache = {}

def mat(name, color, metal=0.0, rough=0.6, emit=None, strength=0.0):
    if name in _mat_cache: return _mat_cache[name]
    m = common.material(name)
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = strength
    _mat_cache[name] = m
    return m

def _uv(bm, me):
    layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        n = f.normal
        for l in f.loops:
            x, y, z = l.vert.co.x, l.vert.co.z, -l.vert.co.y  # back to Godot
            l[layer].uv = (z, y) if abs(n.x) > 0.5 else ((x, z) if abs(n.z) > 0.5 else (x, y))

class Rig:
    def __init__(self, name, scale=1.0, skin=True):
        bpy.context.scene.render.fps = FPS
        self.s = scale
        self.skin = skin
        self.arm = bpy.data.objects.new(name, bpy.data.armatures.new(name) if skin else None)
        bpy.context.scene.collection.objects.link(self.arm)
        self.bones = {}

    def P(self, p): return to_blender(tuple(v * self.s for v in p))

    def build_bones(self, spec):  # (name, parent, head, tail) in Godot coords
        bpy.context.view_layer.objects.active = self.arm
        bpy.ops.object.mode_set(mode="EDIT")
        eb = self.arm.data.edit_bones
        for name, parent, h, t in spec:
            b = eb.new(name)
            b.head, b.tail, b.roll = self.P(h), self.P(t), 0.0
            if parent: b.parent = eb[parent]
        bpy.ops.object.mode_set(mode="OBJECT")
        for pb in self.arm.pose.bones: pb.rotation_mode = "XYZ"
        self.bones = {b[0]: b for b in spec}

    def part(self, name, kind, c, size, material, bone, tilt=0.0, smooth=None):
        """kind box|cyl|sph; c centre, size (x, y, z) full extents; tilt = rotation about Godot X (radians)."""
        s = self.s
        bm = bmesh.new()
        if kind == "box": bmesh.ops.create_cube(bm, size=1.0)
        elif kind == "cyl": bmesh.ops.create_cone(bm, cap_ends=True, segments=14, radius1=0.5, radius2=0.5, depth=1.0)
        else: bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=10, radius=0.5)
        bmesh.ops.scale(bm, vec=(size[0] * s, size[2] * s, size[1] * s), verts=bm.verts)
        if tilt: bmesh.ops.rotate(bm, verts=bm.verts, cent=(0, 0, 0), matrix=Matrix.Rotation(tilt, 3, "X"))
        bmesh.ops.translate(bm, vec=self.P(c), verts=bm.verts)
        bm.normal_update()
        me = bpy.data.meshes.new(name)
        _uv(bm, me)
        for f in bm.faces: f.smooth = (kind != "box") if smooth is None else smooth
        bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.data.materials.append(material)
        ob.parent = self.arm
        if self.skin:
            ob.vertex_groups.new(name=bone).add([v.index for v in me.vertices], 1.0, "REPLACE")
            ob.modifiers.new("Armature", "ARMATURE").object = self.arm
        return ob

    def marker(self, name, c, bone=None):
        """Empty at Godot position c; parented to a bone when given (follows the animation)."""
        e = bpy.data.objects.new(name, None)
        e.empty_display_size = 0.05
        bpy.context.scene.collection.objects.link(e)
        e.parent = self.arm
        e.matrix_basis = Matrix.Translation(self.P(c))
        if bone:
            e.parent_type, e.parent_bone = "BONE", bone
            bpy.context.view_layer.update()
            bl = self.arm.data.bones[bone]
            e.matrix_parent_inverse = (self.arm.matrix_world @ bl.matrix_local @ Matrix.Translation((0, bl.length, 0))).inverted()
        return e

    def clip(self, name, seconds, fn, step=2):
        """fn(t in 0..1) -> {bone: (rx, ry, rz)} and optionally {"loc:<bone>": (x, y, z)} (bone-local, metres, Godot-up for upright bones).
        Every bone is keyed in every clip so clips never inherit each other's pose."""
        act = bpy.data.actions.new(name); act.use_fake_user = True
        if not self.arm.animation_data: self.arm.animation_data_create()
        self.arm.animation_data.action = act
        n = round(seconds * FPS)
        for f in sorted(set(list(range(0, n, step)) + [n])):
            d = fn(f / n)
            for pb in self.arm.pose.bones:
                pb.rotation_euler = d.get(pb.name, (0, 0, 0))
                pb.location = [v * self.s for v in d.get("loc:" + pb.name, (0, 0, 0))]
                pb.keyframe_insert("rotation_euler", frame=f + 1); pb.keyframe_insert("location", frame=f + 1)
        for fc in act.fcurves if hasattr(act, "fcurves") else []:
            for k in fc.keyframe_points: k.interpolation = "LINEAR"
        return act

    def export(self, path):
        if self.skin:
            for pb in self.arm.pose.bones: pb.rotation_euler, pb.location = (0, 0, 0), (0, 0, 0)
            if self.arm.animation_data: self.arm.animation_data.action = None
        common.export(common.main_path(path))
