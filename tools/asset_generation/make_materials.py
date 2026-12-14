"""Writes assets/materials/ch01/*.tres from the CC0 ambientCG sets in assets/textures/ch01. Deterministic; re-runnable."""
import os, sys
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
tex = os.path.join(root, "assets/textures/ch01")
out = os.path.join(root, "assets/materials/ch01")
# name: (set, tint, uv_scale, roughness_mul, metallic_mul, emission)
MATS = {
    "floor_tile":    ("Tiles140",        (0.62, 0.70, 0.80), 0.5, 1.0, 0.0),
    "wall_panel":    ("Tiles133D",       (0.80, 0.86, 0.93), 0.35, 1.0, 0.0),
    "ceiling_panel": ("MetalPlates016A", (0.50, 0.57, 0.66), 0.5, 1.0, 0.6),
    "metal_dark":    ("Metal046B",       (0.75, 0.80, 0.90), 0.5, 1.0, 1.0),
    "metal_painted": ("Metal032",        (0.55, 0.62, 0.72), 0.5, 1.0, 0.8),
    "concrete":      ("Concrete036",     (0.80, 0.82, 0.86), 0.25, 1.0, 0.0),
    "concrete_wet":  ("Concrete033",     (0.66, 0.70, 0.74), 0.25, 0.55, 0.0),
    "grate":         ("DiamondPlate009", (0.72, 0.76, 0.82), 0.5, 1.0, 1.0),
}
for name, (s, tint, uv, rmul, metal) in MATS.items():
    ext, body = [], []
    def tx(kind, prop):
        p = f"{s}_{kind}.jpg"
        if os.path.exists(os.path.join(tex, p)):
            i = len(ext) + 1
            ext.append(f'[ext_resource type="Texture2D" path="res://assets/textures/ch01/{p}" id="{i}"]')
            body.append(f'{prop} = ExtResource("{i}")')
            return True
    tx("albedo", "albedo_texture")
    if tx("normal", "normal_texture"): body.append("normal_enabled = true")
    if tx("rough", "roughness_texture"): pass
    if metal and tx("metal", "metallic_texture"): body.append(f"metallic = {metal}")
    if tx("ao", "ao_texture"): body.append("ao_enabled = true")
    r = (f'[gd_resource type="StandardMaterial3D" load_steps={len(ext)+1} format=3]\n\n' + "\n".join(ext) +
         "\n\n[resource]\nresource_name = \"%s\"\nalbedo_color = Color(%g, %g, %g, 1)\n" % ((name,) + tint) +
         "\n".join(body) + f"\nroughness = {rmul}\nuv1_scale = Vector3({uv}, {uv}, {uv})\n")
    open(os.path.join(out, name + ".tres"), "w").write(r)
# emissive light panel (ceiling recess): no texture
open(os.path.join(out, "light_panel.tres"), "w").write(
'''[gd_resource type="StandardMaterial3D" load_steps=1 format=3]

[resource]
resource_name = "light_panel"
albedo_color = Color(0.75, 0.88, 1, 1)
emission_enabled = true
emission = Color(0.55, 0.78, 1, 1)
emission_energy_multiplier = 1.6
''')
