"""Shared MPFB2 (MakeHuman) helpers for kael.py / staff.py. Needs the CC0 MakeHuman system assets installed in MPFB's user data
(see ASSET_MANIFEST ## ART-9). Deterministic: no random calls."""
import bpy, os, bmesh, math
from mathutils import Vector, Matrix, Quaternion
from bl_ext.blender_org.mpfb.services import HumanService, TargetService, LocationService, ObjectService

DATA = LocationService.get_user_data()
def adir(*p): return os.path.join(DATA, *p)

def _macro(gender, age, weight, muscle, height, race):
    md = TargetService.get_default_macro_info_dict()
    md.update(gender=gender, age=age, muscle=muscle, weight=weight, proportions=0.5, height=height)
    md["race"] = dict(asian=0.0, caucasian=0.0, african=0.0); md["race"][race] = 1.0
    return md

def _body_height(base):
    gi = base.vertex_groups["body"].index
    ev = base.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()   # evaluated: includes the macro shape keys
    z = [me.vertices[v.index].co.z for v in base.data.vertices if any(g.group == gi and g.weight > .5 for g in v.groups)]
    ev.to_mesh_clear(); return max(z) - min(z)

def new_human(gender, age, weight, muscle, height, race="caucasian", height_m=1.8, targets=()):
    """MPFB basemesh + game_engine rig, scaled so the (helper-free) body is exactly height_m. targets: (full target name, value)."""
    md = _macro(gender, age, weight, muscle, height, race)
    probe = HumanService.create_human(macro_detail_dict=md, scale=0.1)
    scale = 0.1 * height_m / _body_height(probe)
    bpy.data.objects.remove(probe, do_unlink=True)
    base = HumanService.create_human(macro_detail_dict=md, scale=scale, feet_on_ground=True)
    for name, v in targets: TargetService.set_target_value(base, name, v)
    rig = HumanService.add_builtin_rig(base, "game_engine", import_weights=True)
    return base, rig

def add_asset(base, kind, name, mat_file=None):
    sub = {"clothes": "clothes", "hair": "hair", "eyebrows": "eyebrows", "eyelashes": "eyelashes", "eyes": "eyes"}[kind]
    f = adir(sub, name, name + ".mhclo") if kind != "eyes" else adir("eyes", name, name + ".mhclo")
    atype = {"clothes": "Clothes", "hair": "Hair", "eyebrows": "Eyebrows", "eyelashes": "Eyelashes", "eyes": "Eyes"}[kind]
    o = HumanService.add_mhclo_asset(f, base, asset_type=atype, subdiv_levels=0, material_type="NONE", interpolate_weights=True)
    o["mh_name"] = name
    return o

def bake_shapes(o):
    if o.data.shape_keys:
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)

def strip_base(base):
    """Drop helper geometry and every face hidden under clothes (Delete.* groups)."""
    bake_shapes(base)
    me = base.data
    bm = bmesh.new(); bm.from_mesh(me)
    keep = base.vertex_groups["body"].index
    dele = [g.index for g in base.vertex_groups if g.name.startswith("Delete.")]
    dl = bm.verts.layers.deform.verify()
    kill = []
    for v in bm.verts:
        w = v[dl]
        if keep not in w or any(i in w and w[i] > 0.5 for i in dele): kill.append(v)
    bmesh.ops.delete(bm, geom=kill, context='VERTS')
    bm.to_mesh(me); bm.free()
    for m in list(base.modifiers):
        if m.type == 'MASK': base.modifiers.remove(m)

def tris(o):
    d = bpy.context.evaluated_depsgraph_get(); m = o.evaluated_get(d).to_mesh()
    n = sum(len(p.vertices) - 2 for p in m.polygons); o.evaluated_get(d).to_mesh_clear(); return n

# ---------- materials / export ----------
import numpy as np, _tex
T = _tex

def _principled(name, base=None, normal=None, rough=0.6, alpha=False, color=(1, 1, 1, 1), spec=0.5, emit=None):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; pb = nt.nodes["Principled BSDF"]; pb.inputs["Roughness"].default_value = rough
    pb.inputs["Specular IOR Level"].default_value = spec
    if base:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(base)
        t.image.colorspace_settings.name = "sRGB"; t.image.pack()
        nt.links.new(t.outputs["Color"], pb.inputs["Base Color"])
        if alpha: nt.links.new(t.outputs["Alpha"], pb.inputs["Alpha"])
    else: pb.inputs["Base Color"].default_value = color
    if normal:
        t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(normal); t.image.colorspace_settings.name = "Non-Color"; t.image.pack()
        n = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(t.outputs["Color"], n.inputs["Color"]); nt.links.new(n.outputs["Normal"], pb.inputs["Normal"])
    if emit:
        pb.inputs["Emission Color"].default_value = emit; pb.inputs["Emission Strength"].default_value = 0.0
    if alpha: m.blend_method = 'HASHED' if hasattr(m, "blend_method") else None
    return m

def set_mat(o, m):
    o.data.materials.clear(); o.data.materials.append(m)

def remap_uv(o, u0, v0, su, sv):
    uv = o.data.uv_layers.active
    for l in uv.data: l.uv = (u0 + l.uv[0] * su, v0 + l.uv[1] * sv)

def join(objs, name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join(); o = bpy.context.active_object; o.name = name; o.data.name = name
    return o

# ---------- face / cloth texture edits ----------
def head_info(base):
    gi = base.vertex_groups["head"].index
    vs = [v for v in base.data.vertices if any(g.group == gi and g.weight > .9 for g in v.groups)]
    zs = [v.co.z for v in vs]; ys = [v.co.y for v in vs]
    return min(zs), max(zs), (min(ys) + max(ys)) / 2

def paint_stubble(skin, base, strength, color=(0.10, 0.075, 0.06, 1.0)):
    """Short dark stubble on jaw/chin/cheeks/upper lip, painted into the skin diffuse by UV-rasterising the lower-face triangles."""
    zc, zt, yc = head_info(base); hh = zt - zc; me = base.data
    sm = lambda a, b, x: min(1.0, max(0.0, (x - a) / (b - a)))
    def w(vi):
        c = me.vertices[vi].co
        if c.y > yc - 0.01: return 0.0                       # front of face only
        t = (c.z - zc) / hh
        k = 1.0 - sm(.30, .46, t)                            # fades out below the cheekbones
        k *= sm(-.10, 0.0, t)                                # not down the neck
        if .18 < t < .31: k *= sm(0.012, 0.035, abs(c.x))    # keep the lips clean
        return k * (1.0 - sm(.06, .085, abs(c.x)) * 0.5)    # thinner toward the ears
    fl = [p.index for p in me.polygons if any(w(v) > 0 for v in p.vertices)]
    return T.raster_faces(skin, me, me.uv_layers.active, fl, w, (*color[:3], strength), seed=5)

def recolor_shirt(c):
    """Atlas edit for male_casualsuit05: striped shirt -> plain grey tee, jacket -> charcoal; jeans stay denim (slightly faded darker)."""
    H, W = c.shape[:2]; k = W / 1932.0
    lum = c[..., :3].mean(-1); blue = c[..., 2] - c[..., 0]
    jeans = blue > 0.06 * 1.0
    shirt = np.zeros((H, W), bool)
    for x0, y0, x1, y1 in ((20, 225, 300, 425), (1115, 15, 1345, 595), (1605, 485, 1855, 1075), (1180, 1080, 1550, 1220)):
        shirt[int(H - y1 * k):int(H - y0 * k), int(x0 * k):int(x1 * k)] = True
    cloth = T.noise(W, 3, ((200, .4), (500, .6)))[..., None]
    tee = (0.30 + 0.12 * cloth)
    body = lum > 0.02
    out = c.copy()
    j = (shirt & body & ~jeans)[..., None]
    out[..., :3] = np.where(j, np.broadcast_to(tee, out[..., :3].shape), out[..., :3])
    jk = (body & ~shirt & ~jeans)[..., None]
    out[..., :3] = np.where(jk, out[..., :3] * np.array([.62, .64, .68]), out[..., :3])
    out[..., :3] = np.where((jeans & body)[..., None], out[..., :3] * 0.78, out[..., :3])
    c[...] = out

def add_implant_port(rig, base, side="right"):
    """Small matte disc behind the ear on the temple/mastoid, skinned to the head bone. side: right = character's right (-X in MPFB)."""
    gi = base.vertex_groups["head"].index
    sx = -1 if side == "right" else 1
    vs = [v.co for v in base.data.vertices if any(g.group == gi and g.weight > .9 for g in v.groups) and v.co.x * sx > 0]
    zc, zt, yc = head_info(base); hh = zt - zc
    ear = max(vs, key=lambda c: abs(c.x) - 0.2 * abs(c.z - (zc + .48 * hh)) - 0.1 * abs(c.y - (yc + .02)))
    from mathutils.bvhtree import BVHTree
    bvh = BVHTree.FromObject(base, bpy.context.evaluated_depsgraph_get())
    start = Vector((sx * 0.4, ear.y + 0.032, ear.z - 0.004))
    hit, nrm, _, _ = bvh.ray_cast(start, Vector((-sx, 0, 0)))
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=0.0095, radius2=0.0085, depth=0.004)
    me = bpy.data.meshes.new("ImplantPort"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("ImplantPort", me); bpy.context.collection.objects.link(o)
    o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = nrm.to_track_quat('Z', 'Y')   # disc lies flat on the skull
    o.location = hit + nrm * 0.0015
    bpy.context.view_layer.update(); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.transform_apply(rotation=True, location=True)
    vg = o.vertex_groups.new(name="head"); vg.add(list(range(len(me.vertices))), 1.0, 'REPLACE')
    o.parent = rig; mod = o.modifiers.new("Armature", 'ARMATURE'); mod.object = rig
    bpy.ops.object.shade_smooth()
    return o

def finish_and_export(path, rig, meshes, ual_glb, clipmap):
    import _retarget as R
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=ual_glb)
    new = [o for o in bpy.data.objects if o not in before]
    src = next(o for o in new if o.type == 'ARMATURE')
    for o in new:
        if o.type == 'MESH': bpy.data.objects.remove(o, do_unlink=True)
    R.match_rest(rig, meshes, src)
    R.bake_clips(rig, src, clipmap)
    for t in rig.animation_data.nla_tracks: t.mute = t.name != "idle"   # evaluate the idle pose only
    grip = grip_basis(rig, "hand_r")
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
    lo = min(min(v.co.z for v in o.evaluated_get(dg).to_mesh().vertices) for o in meshes if o.name not in ("Hair",))
    rig.location.z = -lo   # origin at the soles
    for t in rig.animation_data.nla_tracks: t.mute = False
    bpy.data.objects.remove(src, do_unlink=True)
    rig.rotation_euler.z = math.pi    # MPFB faces -Y (Blender); glTF/Godot forward is -Z, so turn the whole rig 180 deg about Z
    rig.name = "Skeleton"; rig.data.name = "Skeleton"
    bpy.ops.object.select_all(action='DESELECT')
    for o in [rig] + meshes: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format='GLB', export_yup=True, export_apply=False,
        export_animations=True, export_animation_mode='NLA_TRACKS', export_skins=True, export_morph=False,
        export_force_sampling=True, export_optimize_animation_size=False, export_image_format='NONE')
    return grip

def grip_basis(rig, bone, frame=0):
    """Hand-bone-local basis that makes the Grip node world-aligned (-Z forward, +Y up, in character space) at the idle pose,
    so a sidearm parented to it points where Kael faces. Armature space here is pre-rotation: forward -Y, up +Z, right -X."""
    bpy.context.scene.frame_set(frame)
    m3 = rig.pose.bones[bone].matrix.to_3x3()
    world = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0))).transposed()   # columns: right, up, backward
    return m3.inverted() @ world

def write_godot(outdir, name, glb, mats, grip=None, node_mat=None, root_script=True):
    """mats: {name: dict(props, textures)}; node_mat: {mesh node: material name}. Writes <name>_<mat>.tres and <name>.tscn."""
    res = "res://assets/characters/%s/" % name
    for mn, d in mats.items():
        ext, lines = [], []
        for k, v in d.items():
            if isinstance(v, tuple) and v[0] == "tex":
                ext.append(v[1]); lines.append("%s = ExtResource(\"%d\")" % (k, len(ext)))
            else: lines.append("%s = %s" % (k, v))
        t = '[gd_resource type="StandardMaterial3D" load_steps=%d format=3]\n\n' % (len(ext) + 1)
        for i, e in enumerate(ext): t += '[ext_resource type="Texture2D" path="%s%s" id="%d"]\n' % (res, e, i + 1)
        t += '\n[resource]\nresource_name = "%s"\n' % mn + "\n".join(lines) + "\n"
        open(os.path.join(outdir, mn + ".tres"), "w").write(t)
    ids = {}; ext = ['[ext_resource type="PackedScene" path="%s%s" id="glb"]' % (res, glb)]
    if root_script: ext.append('[ext_resource type="Script" path="res://assets/characters/loop_clips.gd" id="scr"]')
    for mn in sorted(set((node_mat or {}).values())): ext.append('[ext_resource type="Material" path="%s%s.tres" id="m_%s"]' % (res, mn, mn))
    t = '[gd_scene load_steps=%d format=3]\n\n' % (len(ext) + 1) + "\n".join(ext) + '\n\n[node name="%s" instance=ExtResource("glb")]\n' % name.capitalize()
    if root_script: t += 'script = ExtResource("scr")\n'
    for node, mn in (node_mat or {}).items():
        t += '\n[node name="%s" parent="Skeleton/Skeleton3D"]\nsurface_material_override/0 = ExtResource("m_%s")\n' % (node, mn)
    if grip is not None:
        b = ", ".join("%f" % grip[i][j] for i in range(3) for j in range(3))  # Godot text format is row-major
        t += '\n[node name="RightHand" type="BoneAttachment3D" parent="Skeleton/Skeleton3D"]\nbone_name = "hand_r"\n'
        t += '\n[node name="Grip" type="Node3D" parent="Skeleton/Skeleton3D/RightHand"]\ntransform = Transform3D(%s, 0, 0.05, 0)\n' % b
    open(os.path.join(outdir, name + ".tscn"), "w").write(t)

def paint_legs(skin, base, zmax, color):
    """Solid dark tights/trousers colour over the leg skin below zmax (UV-rasterised)."""
    me = base.data; w = lambda vi: 1.0 if me.vertices[vi].co.z < zmax else 0.0
    fl = [p.index for p in me.polygons if all(w(v) > 0 for v in p.vertices)]
    return T.raster_faces(skin, me, me.uv_layers.active, fl, w, (*color, 1.0), solid=True)
