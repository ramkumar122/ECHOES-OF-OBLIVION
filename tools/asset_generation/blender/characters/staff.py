"""blender -b -P staff.py -> assets/characters/staff/staff.glb (+ textures). Dr. Teodora Brenn (STORY_BIBLE §5): ~50 y clinician, 1.68 m, grey short hair, white clinic coat over scrubs.
MPFB2/MakeHuman CC0 body + clothes, Quaternius UAL CC0 clips."""
import os, sys, math
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d]
import bpy, numpy as np
import _mpfb as M, _tex as T
ROOT = os.path.abspath(os.path.join(_d, "..", "..", "..", ".."))
OUT = os.path.join(ROOT, "assets", "characters", "staff")
UAL = os.environ.get("UAL_GLB", os.path.expanduser("~/Library/Application Support/echoes_asset_sources/UAL1_Standard.glb"))
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)

H = 1.668  # body height; hair + shoe sole bring the full model to 1.68 m
base, rig = M.new_human(0.0, 0.74, 0.45, 0.4, 0.40, height_m=H)
cl = M.add_asset(base, "clothes", "female_elegantsuit01"); sh = M.add_asset(base, "clothes", "shoes04")
hair = M.add_asset(base, "hair", "bob02"); brow = M.add_asset(base, "eyebrows", "eyebrow003")
lash = M.add_asset(base, "eyelashes", "eyelashes01"); eyes = M.add_asset(base, "eyes", "high-poly")
M.strip_base(base)

dat = M.adir; P = lambda n: os.path.join(OUT, n)
skin = T.load(dat("skins", "middleage_caucasian_female", "middleage_lightskinned_female_diffuse.png"), 2048)
M.paint_legs(skin, base, 0.52 * H, (0.05, 0.06, 0.07))
T.save(skin, P("staff_skin_d.png"))
T.save(T.skin_normal(1024, 21), P("staff_skin_n.png"))
c = T.load(dat("clothes", "female_elegantsuit01", "female_elegantsuit01_diffuse.png"), 2048)
bg = c[5, 5, :3].copy(); stripe = T.close(np.abs(c[..., :3] - bg).sum(-1) > 0.35, 6); btn = (c[..., 2] > c[..., 0] + 0.05) & stripe
n = T.noise(2048, 4, ((300, .5), (700, .5)))[..., None]
c[..., :3] = np.where(stripe[..., None], 0.80 + 0.06 * n, c[..., :3])            # blouse -> white clinic coat
c[..., :3] = np.where(btn[..., None], np.array([.55, .6, .7], np.float32), c[..., :3])
c[..., :3] = np.where(stripe[..., None], c[..., :3], np.array([.07, .22, .25], np.float32) * (.85 + .3 * n))  # skirt/fill -> teal scrubs
T.save(c, P("staff_coat_d.png"))
T.save(T.load(dat("clothes", "female_elegantsuit01", "female_elegantsuit01_normal.png"), 2048), P("staff_coat_n.png"))
sd = T.load(dat("clothes", "shoes04", "shoes04_diffuse.png"), 1024)
sock = (sd[..., 2] > sd[..., 0] + .03) & (sd[..., :3].mean(-1) > .35); sd[..., :3] = np.where(sock[..., None], .06, sd[..., :3])  # socks -> dark
T.save(sd, P("staff_shoes_d.png")); T.save(T.load(dat("clothes", "shoes04", "shoes04_normal.png"), 1024), P("staff_shoes_n.png"))
hd = T.load(dat("hair", "bob02", "bob02_diffuse.png"), 1024)
atlas = np.zeros((2048, 2048, 4), np.float32)
g = hd[..., :3].mean(-1, keepdims=True); hd[..., :3] = g * np.array([.62, .6, .6]) + 0.06  # silver-grey
atlas[1024:, :1024] = hd
atlas[1536:, 1024:1536] = T.load(dat("eyebrows", "eyebrow003", "eyebrow003.png"), 512) * np.array([.5, .48, .46, 1])
atlas[1536:, 1536:] = T.load(dat("eyelashes", "eyelashes01", "eyelashes01.png"), 512) * np.array([.3, .3, .3, 1])
T.save(atlas, P("staff_hair_d.png"))
T.save(T.load(dat("eyes", "materials", "brownlight_eye.png"), 512), P("staff_eye_d.png"))
M.remap_uv(hair, 0, .5, .5, .5); M.remap_uv(brow, .5, .75, .25, .25); M.remap_uv(lash, .75, .75, .25, .25)
hairm = M.join([hair, brow, lash], "Hair")
for o, nm in ((base, "Body"), (cl, "Clothes"), (sh, "Shoes"), (eyes, "Eyes")): o.name = o.data.name = nm
meshes = [base, cl, sh, hairm, eyes]
for o in meshes: print("MESH", o.name, M.tris(o))
M.finish_and_export(os.path.join(OUT, "staff.glb"), rig, meshes, UAL,
    {"idle": "Idle_Loop+legs_rest", "walk": "Walk_Formal_Loop", "run": "Jog_Fwd_Loop", "keypad": "Interact"})
tex = lambda f: ("tex", f)
mats = {
 "staff_skin": dict(albedo_texture=tex("staff_skin_d.png"), roughness=0.55, normal_enabled="true", normal_texture=tex("staff_skin_n.png"), normal_scale=0.35,
                    subsurf_scatter_enabled="true", subsurf_scatter_strength=0.3, subsurf_scatter_skin_mode="true"),
 "staff_coat": dict(albedo_texture=tex("staff_coat_d.png"), roughness=0.85, normal_enabled="true", normal_texture=tex("staff_coat_n.png")),
 "staff_shoes": dict(albedo_texture=tex("staff_shoes_d.png"), roughness=0.5, normal_enabled="true", normal_texture=tex("staff_shoes_n.png")),
 "staff_hair": dict(albedo_texture=tex("staff_hair_d.png"), transparency=2, alpha_scissor_threshold=0.45, cull_mode=2, roughness=0.8, metallic_specular=0.1),
 "staff_eye": dict(albedo_texture=tex("staff_eye_d.png"), transparency=2, alpha_scissor_threshold=0.5, roughness=0.1, metallic_specular=0.8),
}
M.write_godot(OUT, "staff", "staff.glb", mats, grip=None, node_mat={"Body": "staff_skin", "Clothes": "staff_coat", "Shoes": "staff_shoes", "Hair": "staff_hair", "Eyes": "staff_eye"})
print("EXPORTED staff")
