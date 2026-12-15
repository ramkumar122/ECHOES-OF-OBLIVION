# Generates the ART-7 env scenes (deterministic). Run: python3 gen.py <project_root>
import sys
root = sys.argv[1]
BLUE = (0.5, 0.72, 1.0); RED = (0.9, 0.03, 0.03); AMBER = (1.0, 0.62, 0.25)
def c(t): return "Color(%g, %g, %g, 1)" % t
def light(name, kind, pos, col, e, rng, shadow=False, rot=None, extra=""):
    x, y, z = pos
    tf = "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, %g, %g)" % (x, y, z)
    if rot == "down":  # spot looking -Y
        tf = "Transform3D(1, 0, 0, 0, 0, -1, 0, 1, 0, %g, %g, %g)" % (x, y, z)
    s = '[node name="%s" type="%s" parent="Lights"%s]\ntransform = %s\nlight_color = %s\nlight_energy = %g\n' % (
        name, kind, ' groups=["shadow_lights"]' if shadow else "", tf, c(col), e)
    if shadow: s += "shadow_enabled = true\n"
    s += ("spot_range = %g\n" % rng if kind == "SpotLight3D" else "omni_range = %g\n" % rng) + extra
    return s + "\n"
def anim(name, length, loop, tracks):
    s = '[sub_resource type="Animation" id="%s"]\nresource_name = "%s"\nlength = %g\nloop_mode = %d\n' % (name, name, length, loop)
    for i, (path, interp, upd, times, vals) in enumerate(tracks):
        s += 'tracks/%d/type = "value"\ntracks/%d/imported = false\ntracks/%d/enabled = true\ntracks/%d/path = NodePath("%s")\n' % (i, i, i, i, path)
        s += 'tracks/%d/interp = %d\ntracks/%d/loop_wrap = true\ntracks/%d/keys = {\n"times": PackedFloat32Array(%s),\n"transitions": PackedFloat32Array(%s),\n"update": %d,\n"values": [%s]\n}\n' % (
            i, interp, i, i, ", ".join(map(str, times)), ", ".join("1" for _ in times), upd, ", ".join(map(str, vals)))
    return s + "\n"
def music(amb, scene_name):
    return ('[node name="MusicZone" type="Node" parent="."]\nscript = ExtResource("zone")\nexplore = ExtResource("ex")\ncombat = ExtResource("co")\nambience = ExtResource("am")\n\n')
def exts(amb):
    return ('[ext_resource type="Script" path="res://scripts/core/music_zone.gd" id="zone"]\n'
            '[ext_resource type="AudioStream" path="res://assets/audio/music/ch01_explore.ogg" id="ex"]\n'
            '[ext_resource type="AudioStream" path="res://assets/audio/music/ch01_combat.ogg" id="co"]\n'
            '[ext_resource type="AudioStream" path="res://assets/audio/ambience/%s.ogg" id="am"]\n\n' % amb)

# ---------------- LAB ----------------
L = []
def key(n, p, e, r, sh=False): L.append(light(n, "OmniLight3D", p, BLUE, e, r, sh))
def red(n, p, e, r): L.append(light(n, "OmniLight3D", p, RED, e, r))
def amb(n, p, e, r): L.append(light(n, "OmniLight3D", p, AMBER, e, r))
# Ward / corridor / hall / theatre (kept positions, lower energy, key shifted cyan-blue)
key("KeyRoom", (0, 3.5, 0), 1.6, 18, True)
key("KeyRoomW", (-6, 3.4, 4), 0.8, 10); key("KeyRoomE", (6, 3.4, 4), 0.8, 10); key("KeyRoomN", (0, 3.4, -5), 0.8, 10)
key("KeyCorridor1", (0, 2.9, -13), 1.0, 9); key("KeyCorridor2", (0, 2.9, -24), 0.8, 9)
red("EmergencyRed", (0, 3.3, -6), 0.8, 8)
red("EmergencyRedCorridor", (0, 3.0, -21), 1.4, 7)
key("KeyHallW", (-6, 5.4, -38), 2.0, 16); key("KeyHallE", (6, 5.4, -38), 2.0, 16)
key("KeyHallS", (0, 5.4, -50), 2.0, 18, True)
key("KeyHallSW", (-7, 5.4, -55), 1.3, 12); key("KeyHallSE", (7, 5.4, -55), 1.3, 12)
red("EmergencyRedHall", (0, 5.0, -44), 1.0, 14)
amb("AmberHall1", (-8, 2.0, -33), 0.7, 7); amb("AmberHall2", (8, 2.0, -47), 0.7, 7); amb("AmberHall3", (-8, 2.0, -57), 0.7, 7)
L.append(light("EndOverhead", "OmniLight3D", (0, 3.7, -65), (0.7, 0.85, 1.0), 2.0, 10, True))
key("EndFill", (0, 2.5, -62), 0.4, 8)
# Grille bay (x 3..8, z -15..-21): dim, a failing tube + red glow through the grille
key("GrilleBayKey", (5.5, 3.0, -18), 0.7, 6)
red("GrilleBayRed", (4.0, 1.0, -18), 0.5, 4)
# Records wing (x -16..-3, z -19..-27): tired clinical light, one amber desk lamp
key("RecordsKey", (-6.5, 3.0, -23), 1.1, 8)
key("OfficeAKey", (-13, 3.0, -21), 0.7, 6); key("OfficeBKey", (-13, 3.0, -25), 0.7, 6)
amb("RecordsLamp", (-5, 1.3, -25.5), 0.6, 4)
# Vault antechamber + landing
L.append(light("VaultKey", "OmniLight3D", (0, 3.1, -74), (0.6, 0.8, 1.0), 1.6, 9, True))
L.append(light("KeypadGlow", "OmniLight3D", (2.0, 1.6, -76.6), (0.55, 0.9, 1.0), 0.5, 2.5))
red("VaultDoorRed", (0, 2.7, -77.2), 0.9, 5)
key("LandingKey", (0, 2.6, -81), 0.6, 6)

lab = '[gd_scene load_steps=8 format=3]\n\n' + exts("lab_hum") + '''[sub_resource type="Environment" id="Env"]
background_mode = 1
background_color = Color(0.01, 0.015, 0.025, 1)
ambient_light_source = 2
ambient_light_color = Color(0.2, 0.35, 0.55, 1)
ambient_light_energy = 0.1
tonemap_mode = 3
tonemap_exposure = 0.9
glow_enabled = true
glow_intensity = 0.2
glow_bloom = 0.0
glow_hdr_threshold = 1.5
fog_enabled = true
fog_light_color = Color(0.1, 0.18, 0.3, 1)
fog_density = 0.006

'''
def pulse(path, lo, hi, ph):
    a, b = (lo, hi) if ph == 0 else (hi, lo)
    return (path + ":light_energy", 2, 0, [0, 1.5, 3], [a, b, a])
pt = [pulse("EmergencyRed", .1, .8, 0), pulse("EmergencyRedCorridor", .15, 1.4, 1), pulse("EmergencyRedHall", .1, 1.0, 0),
      pulse("GrilleBayRed", .1, .5, 1), pulse("VaultDoorRed", .1, .9, 1)]
lab += anim("pulse", 3, 1, [("Lights/" + t[0], *t[1:]) for t in pt])
lab += '[sub_resource type="AnimationLibrary" id="Lib"]\n_data = {\n"pulse": SubResource("Pulse")\n}\n\n'.replace('SubResource("Pulse")', 'SubResource("pulse")')
lab += '[node name="Ch01LabEnv" type="Node3D"]\n\n[node name="WorldEnvironment" type="WorldEnvironment" parent="." groups=["quality_fog"]]\nenvironment = SubResource("Env")\n\n[node name="Lights" type="Node3D" parent="."]\n\n' + "".join(L)
lab += '[node name="AnimationPlayer" type="AnimationPlayer" parent="."]\nlibraries = {\n"": SubResource("Lib")\n}\nautoplay = "pulse"\n\n' + music("lab_hum", "lab")
lab = lab.replace('id="pulse"', 'id="pulse"')
# animation paths are relative to the AnimationPlayer parent (env root): prefixed "Lights/" above
open(root + "/scenes/chapters/ch01_lab/ch01_lab_env.tscn", "w").write(lab)

# ---------------- GALLERY ----------------
G = []
IND = (1.0, 0.82, 0.55); COOL = (0.62, 0.78, 1.0)
G.append(light("LandingKey", "OmniLight3D", (0, 2.7, -1), COOL, 1.0, 7))
for i, (x, z) in enumerate([(-9, -12), (9, -12), (-9, -28), (9, -28), (0, -38)]):
    G.append(light("HallLamp%d" % (i + 1), "OmniLight3D", (x, 10.5, z), IND, 4.5, 24, i in (0, 3)))
for n, (x, z) in (("GenGlowA", (-6, -18)), ("GenGlowB", (6, -24)), ("GenGlowC", (-4, -34))):
    G.append(light(n, "OmniLight3D", (x, 1.2, z), (0.3, 0.8, 0.9), 0.5, 7))
# catwalk work lights: spots on the deck (y 4.5), housings are dressing below
WORK = []
for side, x in (("W", -17), ("E", 17)):
    for j, z in enumerate((-10, -20, -30, -40)):
        WORK.append((side, j, x, z))
        G.append(light("Work%s%d" % (side, j + 1), "SpotLight3D", (x, 7.6, z), IND, 14.0, 12, False, "down", "spot_angle = 55\n"))
G.append(light("WorkCross", "SpotLight3D", (0, 7.6, -30), IND, 14.0, 12, False, "down", "spot_angle = 55\n"))
G.append(light("BrennLamp", "OmniLight3D", (21, 2.3, -24), (1.0, 0.7, 0.35), 1.4, 7, True))
for n, z in (("Passage1", -48), ("Passage2", -54), ("Passage3", -62), ("Passage4", -68)):
    G.append(light(n, "OmniLight3D", (0, 3.0, z), (0.9, 0.85, 0.7), 0.9, 6))
G.append(light("ShaftLow", "OmniLight3D", (0, 5.0, -75), COOL, 2.0, 16, True))
G.append(light("ShaftHigh", "OmniLight3D", (0, 20.0, -75), COOL, 2.0, 24))
# lockdown strobes (off until the `lockdown` animation shows them)
STROBE = [("StrobeA1", (-10, 9, -14), 0), ("StrobeB1", (10, 9, -14), 1), ("StrobeA2", (-10, 9, -34), 0), ("StrobeB2", (10, 9, -34), 1),
          ("StrobePassage", (0, 3.0, -56), 0), ("StrobeShaft", (0, 6, -75), 1)]
SL = []
for n, p, ph in STROBE:
    SL.append(light(n, "OmniLight3D", p, RED, 0, 20 if p[1] > 5 else 9, False, None, "visible = false\n").replace('parent="Lights"', 'parent="Lights/Strobes"'))

# dressing: emissive lamp housings (no collision) + a few ducts
dress = '[node name="Dressing" type="Node3D" parent="."]\n\n'
for side, j, x, z in WORK:
    dress += '[node name="Lamp%s%d" type="MeshInstance3D" parent="Dressing"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, %g, 8.2, %g)\nmesh = SubResource("Lamp")\n\n' % (side, j + 1, x, z)
dress += '[node name="LampCross" type="MeshInstance3D" parent="Dressing"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 8.2, -30)\nmesh = SubResource("Lamp")\n\n'
for i, z in enumerate((-8, -18, -28, -38)):  # overhead ducts, high above the catwalks
    dress += '[node name="Duct%d" type="MeshInstance3D" parent="Dressing"]\ntransform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 11.0, %g)\nmesh = SubResource("Duct")\n\n' % (i + 1, z)

lockA = [(0, 0, 1, 1, 0)]
def strobe_tracks():
    T = []
    for n, p, ph in STROBE:
        base = "Lights/Strobes/" + n
        T.append((base + ":visible", 1, 1, [0], ["true"]))
        # 1 s period: sharp flash, dark in between; groups A/B offset by 0.5 s
        t0 = 0.0 if ph == 0 else 0.5
        ts = [0, t0 + 0.0, t0 + 0.08, t0 + 0.4, 1.0] if ph else [0, 0.08, 0.4, 1.0]
        if ph:
            ts = [0, 0.5, 0.58, 0.9, 1.0]; vs = [0, 0, 8, 0, 0]
        else:
            ts = [0, 0.08, 0.4, 1.0]; vs = [0, 8, 0, 0]
            ts = [0.0, 0.08, 0.4, 1.0]; vs = [0, 8, 0, 0]
        T.append((base + ":light_energy", 1, 0, ts, vs))
    return T
# Lockdown animation: 2 s loop (loops for the whole 43 s sequence); main hall lamps sag to a dim, amber-red pulse
T = strobe_tracks()
for i in range(1, 6):
    T.append(("Lights/HallLamp%d:light_energy" % i, 2, 0, [0, 1, 2], [1.4, 0.6, 1.4]))
gal = '[gd_scene load_steps=9 format=3]\n\n' + exts("gallery_machinery") + '''[sub_resource type="Environment" id="Env"]
background_mode = 1
background_color = Color(0.015, 0.016, 0.02, 1)
ambient_light_source = 2
ambient_light_color = Color(0.45, 0.5, 0.55, 1)
ambient_light_energy = 0.12
tonemap_mode = 3
tonemap_exposure = 0.95
glow_enabled = true
glow_intensity = 0.2
glow_bloom = 0.0
glow_hdr_threshold = 1.5
fog_enabled = true
fog_light_color = Color(0.16, 0.17, 0.18, 1)
fog_density = 0.006
volumetric_fog_enabled = true
volumetric_fog_density = 0.012
volumetric_fog_albedo = Color(0.7, 0.72, 0.75, 1)
volumetric_fog_length = 40.0

[sub_resource type="StandardMaterial3D" id="LampMat"]
albedo_color = Color(1, 0.9, 0.7, 1)
emission_enabled = true
emission = Color(1, 0.8, 0.5, 1)
emission_energy_multiplier = 2.0

[sub_resource type="BoxMesh" id="Lamp"]
size = Vector3(0.6, 0.25, 0.6)
material = SubResource("LampMat")

[sub_resource type="StandardMaterial3D" id="DuctMat"]
albedo_color = Color(0.14, 0.15, 0.16, 1)
metallic = 0.7
roughness = 0.5

[sub_resource type="BoxMesh" id="Duct"]
size = Vector3(34, 0.8, 0.8)
material = SubResource("DuctMat")

'''
gal += anim("lockdown", 2, 1, T)
gal += '[sub_resource type="AnimationLibrary" id="LockLib"]\n_data = {\n"lockdown": SubResource("lockdown")\n}\n\n'
gal += '[node name="Env" type="Node3D"]\n\n[node name="WorldEnvironment" type="WorldEnvironment" parent="." groups=["quality_fog"]]\nenvironment = SubResource("Env")\n\n[node name="KeyLight" type="DirectionalLight3D" parent="."]\ntransform = Transform3D(1, 0, 0, 0, 0.5, 0.866, 0, -0.866, 0.5, 0, 10, 0)\nlight_color = Color(0.8, 0.85, 1, 1)\nlight_energy = 0.03\n\n[node name="Lights" type="Node3D" parent="."]\n\n[node name="Strobes" type="Node3D" parent="Lights"]\n\n' + "".join(G) + "".join(SL) + dress
gal += '[node name="Lockdown" type="AnimationPlayer" parent="."]\nlibraries = {\n"": SubResource("LockLib")\n}\n\n' + music("gallery_machinery", "gallery")
open(root + "/scenes/chapters/ch01_gallery/ch01_gallery_env.tscn", "w").write(gal)
