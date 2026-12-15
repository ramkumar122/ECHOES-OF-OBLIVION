"""Retarget Quaternius UAL (CC0) clips onto the MPFB game_engine rig by bone name, in pure matrix math (no depsgraph per frame).
1. Re-pose the target into the UAL rest posture (limb/finger directions only) and bake that as the new rest, so rest postures agree.
2. Per frame: target world rotation = (src_pose_rot @ src_rest_rot^-1) @ tgt_rest_rot; pelvis translation scaled by leg length."""
import bpy
from mathutils import Matrix, Vector, Quaternion

MATCH = ("clavicle upperarm lowerarm hand index middle ring pinky thumb thigh calf foot ball").split()

def _order(arm):
    out = []
    def rec(b): out.append(b); [rec(c) for c in b.children]
    for b in arm.bones:
        if b.parent is None: rec(b)
    return out

def _fk(arm, basis):
    """armature-space pose matrices from per-bone local basis matrices (parent chain)."""
    pose = {}
    for b in _order(arm):
        rest = b.matrix_local
        if b.parent: pose[b.name] = pose[b.parent.name] @ (b.parent.matrix_local.inverted() @ rest) @ basis.get(b.name, Matrix.Identity(4))
        else: pose[b.name] = rest @ basis.get(b.name, Matrix.Identity(4))
    return pose

def _src_map(src):
    return {b.name.lower(): b for b in src.data.bones}

def _is_match(n):
    return any(n.startswith(m) for m in MATCH)

def match_rest(rig, meshes, src):
    sm = _src_map(src); arm = rig.data; basis = {}; pose = {}
    for b in _order(arm):
        p = pose[b.parent.name] @ (b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local.copy()
        s = sm.get(b.name.lower())
        if s is not None and _is_match(b.name):
            cur = p.to_3x3() @ Vector((0, 1, 0)); want = (src.matrix_world @ s.matrix_local).to_3x3() @ Vector((0, 1, 0))
            q = cur.rotation_difference(want); R = q.to_matrix() @ p.to_3x3()
            loc = (p.to_3x3().inverted() @ R).to_4x4(); basis[b.name] = loc
            pose[b.name] = Matrix.Translation(p.translation) @ R.to_4x4()
        else:
            pose[b.name] = p
    bpy.context.view_layer.objects.active = rig
    for b in arm.bones:
        pb = rig.pose.bones[b.name]; pb.rotation_mode = 'QUATERNION'
        if b.name in basis: pb.rotation_quaternion = basis[b.name].to_quaternion()
    bpy.context.view_layer.update()
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        for m in [m for m in o.modifiers if m.type == 'ARMATURE']: bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='POSE')
    bpy.ops.pose.select_all(action='SELECT'); bpy.ops.pose.armature_apply(selected=False)
    for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
    bpy.ops.object.mode_set(mode='OBJECT')
    for o in meshes: m = o.modifiers.new("Armature", 'ARMATURE'); m.object = rig

def bake_clips(rig, src, clipmap, fps=30):
    sc = bpy.context.scene; sc.render.fps = fps
    sm = _src_map(src); arm = rig.data; order = _order(arm)
    pairs = [(b, sm[b.name.lower()]) for b in order if b.name.lower() in sm]
    tgt_pelvis = arm.bones["pelvis"].head_local.z; src_pelvis = sm["pelvis"].head_local.z; ratio = tgt_pelvis / src_pelvis
    rig.animation_data_create()
    for clip, sname in clipmap.items():
        legs_rest = sname.endswith("+legs_rest"); sname = sname.replace("+legs_rest", "")
        sa = bpy.data.actions[sname]
        src.animation_data_create().action = sa
        if hasattr(src.animation_data, "action_slot") and sa.slots: src.animation_data.action_slot = sa.slots[0]
        f0, f1 = int(round(sa.frame_range[0])), int(round(sa.frame_range[1]))
        act = bpy.data.actions.new(clip); rig.animation_data.action = act
        for f in range(f0, f1 + 1):
            sc.frame_set(f)
            basis = {}; pose = {}
            for b in order:
                s = src.pose.bones.get(next((k.name for k in src.data.bones if k.name.lower() == b.name.lower()), ""))
                par = pose[b.parent.name] @ (b.parent.matrix_local.inverted() @ b.matrix_local) if b.parent else b.matrix_local.copy()
                if s is None: pose[b.name] = par; continue
                sb = sm[b.name.lower()]
                d = (src.matrix_world @ s.matrix).to_3x3() @ (src.matrix_world @ sb.matrix_local).to_3x3().inverted()
                if legs_rest and (b.name == "pelvis" or b.name.split("_")[0] in ("thigh", "calf", "foot", "ball")): d = Matrix.Identity(3)  # UAL idles use a wide ready stance; keep legs at the neutral rest
                R = d @ b.matrix_local.to_3x3()
                t = par.translation.copy()
                if b.name == "pelvis" and not legs_rest:
                    delta = (src.matrix_world @ s.matrix).translation - (src.matrix_world @ sb.matrix_local).translation
                    t = b.matrix_local.translation + delta * ratio
                want = Matrix.Translation(t) @ R.to_4x4()
                basis[b.name] = par.inverted() @ want
                pose[b.name] = want
            for b in order:
                if b.name not in basis: continue
                pb = rig.pose.bones[b.name]; m = basis[b.name]
                pb.rotation_quaternion = m.to_quaternion()
                pb.keyframe_insert("rotation_quaternion", frame=f, group=b.name)
                if b.name == "pelvis" and not legs_rest:
                    pb.location = m.translation; pb.keyframe_insert("location", frame=f, group=b.name)
        for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0); pb.location = (0, 0, 0)
        act.use_fake_user = True
        tr = rig.animation_data.nla_tracks.new(); tr.name = clip; st = tr.strips.new(clip, f0, act)
        rig.animation_data.action = None
    src.animation_data.action = None
