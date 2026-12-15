"""blender -b -P kael.py -> assets/characters/kael/kael.glb (+ textures). MPFB2/MakeHuman CC0 body, clothes, hair; Quaternius UAL CC0 clips.
Kael Voss per STORY_BIBLE §5: ~40 y lean man, dark hair greying at temples, stubble, charcoal jacket over grey tee, jeans, boots."""
import os, sys, math
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d]
import bpy, numpy as np
import _mpfb as M, _tex as T
ROOT = os.path.abspath(os.path.join(_d, "..", "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "characters", "kael")
UAL = os.environ.get("UAL_GLB", os.path.expanduser("~/Library/Application Support/echoes_asset_sources/UAL1_Standard.glb"))
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)

H = 1.785  # body height; hair + shoe sole bring the full model to 1.82 m
base, rig = M.new_human(1.0, 0.62, 0.40, 0.45, 0.60, height_m=H)
cl = M.add_asset(base, "clothes", "male_casualsuit05"); sh = M.add_asset(base, "clothes", "shoes01")
hair = M.add_asset(base, "hair", "short02"); brow = M.add_asset(base, "eyebrows", "eyebrow001")
lash = M.add_asset(base, "eyelashes", "eyelashes02"); eyes = M.add_asset(base, "eyes", "high-poly")
M.strip_base(base)

# ---- textures ----
dat = M.adir
skin = T.load(dat("skins", "middleage_caucasian_male", "middleage_lightskinned_male_diffuse.png"), 2048)
M.paint_stubble(skin, base, 0.5)
T.save(skin, os.path.join(OUT, "kael_skin_d.png"))
T.save(T.skin_normal(1024, 11), os.path.join(OUT, "kael_skin_n.png"))
c = T.load(dat("clothes", "male_casualsuit05", "male_casualsuit05_diffuse.png"), 2048)
M.recolor_shirt(c)
T.save(c, os.path.join(OUT, "kael_cloth_d.png"))
T.save(T.load(dat("clothes", "male_casualsuit05", "male_casualsuit05_normal.png"), 2048), os.path.join(OUT, "kael_cloth_n.png"))
sd = T.load(dat("clothes", "shoes01", "shoes01_diffuse.png"), 1024); sd[..., :3] *= 0.8
sock = (sd[..., 2] > sd[..., 0] + .03) & (sd[..., :3].mean(-1) > .35); sd[..., :3] = np.where(sock[..., None], .07, sd[..., :3])  # socks -> dark
T.save(sd, os.path.join(OUT, "kael_boots_d.png"))
T.save(T.load(dat("clothes", "shoes01", "shoes01_normal.png"), 1024), os.path.join(OUT, "kael_boots_n.png"))
hd = T.load(dat("hair", "short02", "short02_diffuse.png"), 1024)
atlas = np.zeros((2048, 2048, 4), np.float32)
g = hd[..., :3].mean(-1, keepdims=True); gl = np.random.default_rng(9).random(g.shape).astype(np.float32)
hd[..., :3] = g * np.array([.52, .46, .43]) + 0.02                       # near-black brown, desaturated (source texture has a green cast)
hd[..., :3] = np.where((g > .33) & (gl > .55), 0.5 * g + .12, hd[..., :3])   # sparse silver strands
atlas[1024:, :1024] = hd
atlas[1536:, 1024:1536] = T.load(dat("eyebrows", "eyebrow001", "eyebrow001.png"), 512) * np.array([.6, .5, .45, 1])
atlas[1536:, 1536:] = T.load(dat("eyelashes", "eyelashes02", "eyelashes02.png"), 512) * np.array([.2, .2, .2, 1])
T.save(atlas, os.path.join(OUT, "kael_hair_d.png"))
T.save(T.load(dat("eyes", "materials", "grey_eye.png"), 512), os.path.join(OUT, "kael_eye_d.png"))
M.remap_uv(hair, 0, .5, .5, .5); M.remap_uv(brow, .5, .75, .25, .25); M.remap_uv(lash, .75, .75, .25, .25)

# ---- materials ----
P = lambda n: os.path.join(OUT, n)
M.set_mat(base, M._principled("kael_skin", P("kael_skin_d.png"), P("kael_skin_n.png"), rough=0.55))
M.set_mat(cl, M._principled("kael_cloth", P("kael_cloth_d.png"), P("kael_cloth_n.png"), rough=0.85))
M.set_mat(sh, M._principled("kael_boots", P("kael_boots_d.png"), P("kael_boots_n.png"), rough=0.6))
hm = M._principled("kael_hair", P("kael_hair_d.png"), rough=0.5, alpha=True)
for o in (hair, brow, lash): M.set_mat(o, hm)
M.set_mat(eyes, M._principled("kael_eye", P("kael_eye_d.png"), rough=0.12, spec=1.0))
hairm = M.join([hair, brow, lash], "Hair")
for o, n in ((base, "Body"), (cl, "Clothes"), (sh, "Boots"), (eyes, "Eyes")): o.name = o.data.name = n
port = M.add_implant_port(rig, base, "right")
M.set_mat(port, M._principled("kael_implant", color=(0.02, 0.05, 0.06, 1), rough=0.3, emit=(0.2, 0.9, 1.0, 1)))
meshes = [base, cl, sh, hairm, eyes, port]
for o in meshes: print("MESH", o.name, M.tris(o))
grip = M.finish_and_export(os.path.join(OUT, "kael.glb"), rig, meshes, UAL,
    {"idle": "Idle_Loop+legs_rest", "walk": "Walk_Loop", "run": "Jog_Fwd_Loop", "sprint": "Sprint_Loop", "crouch_idle": "Crouch_Idle_Loop",
     "crouch_walk": "Crouch_Fwd_Loop", "jump": "Jump_Start", "fall": "Jump_Loop", "land": "Jump_Land", "death": "Death01",
     "hit": "Hit_Chest", "takedown": "Punch_Cross"})
tex = lambda f: ("tex", f)
mats = {
 "kael_skin": dict(albedo_texture=tex("kael_skin_d.png"), roughness=0.55, normal_enabled="true", normal_texture=tex("kael_skin_n.png"), normal_scale=0.35,
                   subsurf_scatter_enabled="true", subsurf_scatter_strength=0.3, subsurf_scatter_skin_mode="true"),
 "kael_cloth": dict(albedo_texture=tex("kael_cloth_d.png"), roughness=0.9, normal_enabled="true", normal_texture=tex("kael_cloth_n.png"), rim_enabled="true", rim=0.15, rim_tint=0.5),
 "kael_boots": dict(albedo_texture=tex("kael_boots_d.png"), roughness=0.55, normal_enabled="true", normal_texture=tex("kael_boots_n.png")),
 "kael_hair": dict(albedo_texture=tex("kael_hair_d.png"), transparency=2, alpha_scissor_threshold=0.45, cull_mode=2, roughness=0.8, metallic_specular=0.1),
 # eye texture alpha is 0 on the outer cornea shell, so alpha scissor reveals the iris below
 "kael_eye": dict(albedo_texture=tex("kael_eye_d.png"), transparency=2, alpha_scissor_threshold=0.5, roughness=0.1, metallic_specular=0.8),
 "kael_implant": dict(albedo_color="Color(0.02, 0.05, 0.06, 1)", roughness=0.3, metallic=0.4),
}
M.write_godot(OUT, "kael", "kael.glb", mats, grip=grip, node_mat={"Body": "kael_skin", "Clothes": "kael_cloth", "Boots": "kael_boots",
    "Hair": "kael_hair", "Eyes": "kael_eye", "ImplantPort": "kael_implant"})
print("EXPORTED kael")
