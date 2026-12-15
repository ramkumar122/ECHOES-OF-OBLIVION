"""blender -b -P drone.py -> assets/characters/drone/drone_model.glb. Hovering maintenance drone ~0.7 m; markers Eye, StateLight (emissive meshes), BeamOrigin; clip hover."""
import os, sys
from math import sin, pi
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d]
from _rig import Rig, mat
hull = mat("drone_hull", (0.30, 0.32, 0.36), metal=0.6, rough=0.4); dark = mat("drone_dark", (0.04, 0.045, 0.05), metal=0.5, rough=0.5)
eye = mat("drone_eye", (0.02, 0.05, 0.06), rough=0.2, emit=(0.3, 0.9, 1.0), strength=2.0)
state = mat("drone_state", (0.9, 0.9, 0.9), rough=0.3, emit=(1.0, 1.0, 1.0), strength=3.0)
spec = [("Root", None, (0, 0, 0), (0, 0.1, 0))] + [(f"Rotor{i}", "Root", (x, 0.06, z), (x, 0.16, z)) for i, (x, z) in enumerate([(-0.3, -0.25), (0.3, -0.25), (-0.3, 0.25), (0.3, 0.25)])]
r = Rig("Drone"); r.build_bones(spec); p = r.part
p("Body", "sph", (0, 0, 0), (0.42, 0.26, 0.58), hull, "Root")
p("Shell", "sph", (0, 0.06, 0.04), (0.36, 0.18, 0.46), dark, "Root")
p("Eye", "sph", (0, 0.0, -0.265), (0.11, 0.11, 0.07), eye, "Root")
p("StateLight", "sph", (0, 0.145, 0.06), (0.07, 0.04, 0.07), state, "Root")
p("EmitterBarrel", "cyl", (0, -0.12, -0.2), (0.06, 0.2, 0.06), dark, "Root", tilt=1.5708)
p("Skid", "box", (0, -0.14, 0.1), (0.14, 0.03, 0.22), dark, "Root")
for i, (x, z) in enumerate([(-0.3, -0.25), (0.3, -0.25), (-0.3, 0.25), (0.3, 0.25)]):
    p(f"Strut{i}", "box", (x / 2, 0.02, z / 2), (abs(x) + 0.02, 0.03, abs(z) + 0.02) if False else (0.03 + abs(x) * 0.9, 0.025, 0.03 + abs(z) * 0.9), dark, "Root")
    p(f"Duct{i}", "cyl", (x, 0.04, z), (0.26, 0.05, 0.26), hull, "Root")
    p(f"Blade{i}", "cyl", (x, 0.10, z), (0.22, 0.008, 0.22), dark, f"Rotor{i}")
    p(f"BladeBar{i}", "box", (x, 0.10, z), (0.24, 0.01, 0.025), dark, f"Rotor{i}")
r.marker("BeamOrigin", (0, -0.12, -0.31), "Root")
def hover(t):
    d = {"loc:Root": (0, 0.02 * sin(2 * pi * t), 0), "Root": (0.04 * sin(2 * pi * t + 1), 0, 0.03 * sin(2 * pi * t))}
    for i in range(4): d[f"Rotor{i}"] = (0, 4 * pi * t * (1 if i % 2 else -1), 0)
    return d
r.clip("hover", 2.0, hover)
r.export("assets/characters/drone/drone_model.glb")
