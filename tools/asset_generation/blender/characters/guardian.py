"""blender -b -P guardian.py -> assets/characters/guardian/guardian_model.glb. Damaged Annex perimeter guardian: quadruped ~3.2 m long, 2.7 m tall.
Cracked back plating around a glowing amber core (WeakPoint); BeamOrigin at the head cannon. Clips: dormant activate idle walk beam_charge beam charge stagger death."""
import os, sys
from math import sin, cos, pi
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d]
from _rig import Rig, mat
from _humanoid import _ease, _lerp
hull = mat("guardian_hull", (0.17, 0.18, 0.2), metal=0.7, rough=0.5); plate = mat("guardian_plate", (0.34, 0.36, 0.4), metal=0.6, rough=0.55)
scorch = mat("guardian_scorch", (0.035, 0.03, 0.028), metal=0.3, rough=0.9)
core = mat("guardian_core", (0.3, 0.08, 0.02), rough=0.3, emit=(1.0, 0.3, 0.04), strength=2.5)
eyec = mat("guardian_eye", (0.05, 0.02, 0.02), rough=0.3, emit=(1.0, 0.1, 0.05), strength=3.0)
cable = mat("guardian_cable", (0.03, 0.03, 0.03), rough=0.6); spark = mat("guardian_wire", (0.4, 0.3, 0.05), metal=0.9, rough=0.3)
LEGS = [("FL", -0.62, -1.0), ("FR", 0.62, -1.0), ("BL", -0.62, 1.0), ("BR", 0.62, 1.0)]
spec = [("Root", None, (0, 0, 0), (0, 0.1, 0)), ("Body", "Root", (0, 1.7, 0), (0, 2.0, 0)), ("Head", "Body", (0, 1.9, -1.1), (0, 2.2, -1.1)),
        ("Plate", "Body", (0, 2.15, 0.2), (0, 2.35, 0.2))]
for k, x, z in LEGS:
    spec += [(f"UpperLeg_{k}", "Body", (x, 1.6, z), (x, 0.85, z)), (f"LowerLeg_{k}", f"UpperLeg_{k}", (x, 0.85, z), (x, 0.12, z)), (f"Foot_{k}", f"LowerLeg_{k}", (x, 0.12, z), (x, 0.0, z))]
r = Rig("Guardian"); r.build_bones(spec); p = r.part
p("Hull", "box", (0, 1.7, 0.1), (1.3, 0.8, 2.2), hull, "Body")
p("Chest", "box", (0, 1.75, -1.0), (1.1, 0.7, 0.6), plate, "Body", tilt=0.0)
p("Belly", "box", (0, 1.28, 0.1), (0.9, 0.2, 1.8), scorch, "Body")
p("Core", "sph", (0, 2.1, 0.15), (0.5, 0.3, 0.8), core, "Body")
p("CoreWell", "box", (0, 2.02, 0.15), (0.62, 0.14, 0.95), scorch, "Body")
# cracked plating: two plates either side of the open core, a rear plate, a hanging broken piece, crack wedges
p("PlateL", "box", (-0.5, 2.22, 0.3), (0.45, 0.08, 1.3), plate, "Plate", tilt=0.04)
p("PlateR", "box", (0.5, 2.2, 0.15), (0.45, 0.08, 1.0), plate, "Plate", tilt=-0.05)
p("PlateRear", "box", (0.12, 2.2, 1.0), (0.8, 0.08, 0.4), plate, "Plate", tilt=0.12)
p("PlateBroken", "box", (-0.3, 2.12, -0.45), (0.3, 0.07, 0.35), plate, "Plate", tilt=0.55)
for i, (x, z, w) in enumerate([(-0.28, 0.5, 0.05), (-0.62, 0.75, 0.04), (0.3, -0.2, 0.05), (0.62, 0.4, 0.04)]):
    p(f"Crack{i}", "box", (x, 2.265, z), (w, 0.02, 0.5), scorch, "Plate", tilt=0.0)
for i, (x, z) in enumerate([(-0.72, -0.2), (0.72, 0.9)]): p(f"Scorch{i}", "box", (x, 2.264, z), (0.28, 0.01, 0.4), scorch, "Plate")
p("Skull", "box", (0, 1.95, -1.4), (0.7, 0.5, 0.7), plate, "Head")
p("Jaw", "box", (0, 1.65, -1.35), (0.55, 0.14, 0.55), hull, "Head")
p("EyeSlit", "box", (0.18, 2.02, -1.755), (0.22, 0.05, 0.02), eyec, "Head")
p("EyeCracked", "box", (-0.18, 2.02, -1.755), (0.2, 0.05, 0.02), scorch, "Head", tilt=0.0)
p("Cannon", "cyl", (0, 1.83, -2.0), (0.2, 0.9, 0.2), hull, "Head", tilt=1.5708)
p("CannonTip", "cyl", (0, 1.83, -2.42), (0.26, 0.1, 0.26), plate, "Head", tilt=1.5708)
p("Wire0", "cyl", (0.4, 1.6, 0.9), (0.05, 0.6, 0.05), spark, "Body", tilt=0.5)
p("Wire1", "cyl", (-0.67, 1.5, -0.2), (0.04, 0.7, 0.04), cable, "Body")
for k, x, z in LEGS:
    p(f"Hip_{k}", "sph", (x, 1.6, z), (0.45, 0.45, 0.45), plate, f"UpperLeg_{k}")
    p(f"Upper_{k}", "cyl", (x, 1.22, z), (0.24, 0.76, 0.24), hull, f"UpperLeg_{k}")
    p(f"Knee_{k}", "sph", (x, 0.85, z), (0.3, 0.3, 0.3), plate, f"LowerLeg_{k}")
    p(f"Lower_{k}", "cyl", (x, 0.48, z), (0.16, 0.72, 0.16), hull if k != "FL" else cable, f"LowerLeg_{k}")  # FL: armour gone, bare hydraulic
    p(f"Pad_{k}", "box", (x, 0.05, z - 0.05), (0.36, 0.1, 0.5), plate, f"Foot_{k}")
p("LegArmourBR", "box", (0.62 + 0.14, 1.2, 1.0), (0.06, 0.5, 0.2), plate, "UpperLeg_BR")
r.marker("WeakPoint", (0, 2.12, 0.15), "Body")
r.marker("BeamOrigin", (0, 1.83, -2.5), "Head")

def leg(d, k, up, kn, ft=None):
    d[f"UpperLeg_{k}"] = (up, 0, 0); d[f"LowerLeg_{k}"] = (-kn, 0, 0); d[f"Foot_{k}"] = (-(up - kn) if ft is None else ft, 0, 0)
def trot(t, swing, lift, bob, lean, head=0.0):
    d = {}
    for k, _, _ in LEGS:
        ph = 0.0 if k in ("FL", "BR") else 0.5
        a = sin(2 * pi * (t + ph)); leg(d, k, swing * a, lift * max(0.0, sin(2 * pi * (t + ph) + 1.0)))
    d["loc:Body"] = (0, -abs(bob * cos(2 * pi * t)) , 0); d["Body"] = (-lean, 0, 0.03 * sin(2 * pi * t)); d["Head"] = (head + lean * 0.8, 0.05 * sin(2 * pi * t), 0)
    d["Plate"] = (0.02 * sin(4 * pi * t), 0, 0)
    return d
def fold(d, u, drop=0.95):  # u 0..1 from standing to folded (dormant/death)
    for k, _, _ in LEGS: leg(d, k, 1.3 * u, 2.4 * u, 1.1 * u)
    d["loc:Body"] = (0, -drop * u, 0)
    return d
def idle(t):
    d = {}
    for k, _, _ in LEGS: leg(d, k, 0.0, 0.0, 0.0)
    d["loc:Body"] = (0, 0.02 * sin(2 * pi * t), 0); d["Head"] = (0.04 * sin(2 * pi * t + 1), 0.15 * sin(2 * pi * t), 0); d["Plate"] = (0.02 * sin(2 * pi * t), 0, 0)
    return d
def dormant(t):
    d = fold({}, 1.0); d["Head"] = (-0.55, 0, 0.08); d["Plate"] = (-0.04, 0, 0); d["Body"] = (0.05 + 0.005 * sin(2 * pi * t), 0, 0.02); return d
def activate(t):
    u = _ease(min(1.0, max(0.0, (t - 0.25) / 0.65))); s = 0.03 * sin(60 * t) * (1 - t) if t < 0.3 else 0
    d = fold({}, 1 - u); d["Head"] = (_lerp(-0.55, 0.0, _ease(t)) + s, 0.4 * sin(8 * t) * (1 - t), 0); d["Plate"] = (-0.04 * (1 - u) + 0.3 * sin(pi * t) , 0, 0)
    d["Body"] = (0.05 * (1 - u), 0, 0.02 * (1 - u)); return d
def brace(t, drop, head, plate, jit=0.0):
    d = {}
    for k, _, _ in LEGS: leg(d, k, 0.35, 0.7)
    d["loc:Body"] = (0, -drop, 0); d["Head"] = (head + jit * sin(80 * t), 0, 0); d["Plate"] = (plate, 0, 0); d["Body"] = (0.05, 0, 0); return d
def stagger(t):
    u = sin(pi * min(1.0, t)); d = {}
    for k, _, _ in LEGS: leg(d, k, 0.3 * u * (1 if k[0] == "B" else -1), 0.8 * u)
    d["loc:Body"] = (0, -0.25 * u, 0); d["Body"] = (0.35 * u, 0, 0.12 * sin(2 * pi * t) * u); d["Head"] = (0.5 * u, 0.3 * sin(4 * pi * t) * u, 0); d["Plate"] = (0.3 * u, 0, 0); return d
def death(t):
    u = _ease(min(1.0, t / 0.7)); v = _ease(max(0.0, (t - 0.5) / 0.5)); d = fold({}, u, 1.0)
    for k in ("FL", "BR"): d[f"UpperLeg_{k}"] = (1.3 * u, 0, (0.7 if k == "FL" else -0.5) * v)
    d["Body"] = (0.1 * u, 0, 0.28 * v); d["Head"] = (-0.8 * u, 0.3 * v, 0.1 * v); d["Plate"] = (0.35 * v, 0, 0); return d
r.clip("dormant", 3.0, dormant); r.clip("activate", 3.0, activate); r.clip("idle", 3.0, idle)
r.clip("walk", 1.4, lambda t: trot(t, 0.35, 0.6, 0.03, 0.02)); r.clip("charge", 0.7, lambda t: trot(t, 0.7, 1.1, 0.06, 0.18))
r.clip("beam_charge", 1.5, lambda t: brace(t, 0.1 + 0.15 * _ease(t), 0.25 * _ease(t), 0.35 * _ease(t)))
r.clip("beam", 1.0, lambda t: brace(t, 0.25, 0.2, 0.35, 0.01))
r.clip("stagger", 1.0, stagger); r.clip("death", 2.5, death)
r.export("assets/characters/guardian/guardian_model.glb")
