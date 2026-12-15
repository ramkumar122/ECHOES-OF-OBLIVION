"""blender -b -P sidearm.py -> assets/weapons/sidearm/sidearm.glb. Origin = grip centre, barrel along -Z, marker Muzzle."""
import os, sys
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d]
from _rig import Rig, mat
metal = mat("sidearm_metal", (0.07, 0.075, 0.085), metal=0.8, rough=0.35); grip = mat("sidearm_grip", (0.025, 0.025, 0.03), rough=0.8)
glow = mat("sidearm_cell", (0.02, 0.1, 0.12), rough=0.3, emit=(0.2, 0.85, 1.0), strength=1.5)
r = Rig("Sidearm", skin=False); p = r.part
p("Slide", "box", (0, 0.045, -0.09), (0.034, 0.05, 0.27), metal, None)
p("Frame", "box", (0, 0.0, -0.06), (0.03, 0.04, 0.2), metal, None)
p("Barrel", "cyl", (0, 0.045, -0.25), (0.02, 0.06, 0.02), metal, None, tilt=1.5708)
p("Grip", "box", (0, -0.05, 0.015), (0.032, 0.13, 0.05), grip, None, tilt=-0.2)
p("Guard", "box", (0, -0.03, -0.045), (0.02, 0.015, 0.07), metal, None)
p("CellWindow", "box", (0.0175, 0.045, -0.08), (0.004, 0.018, 0.12), glow, None)
p("CellWindowL", "box", (-0.0175, 0.045, -0.08), (0.004, 0.018, 0.12), glow, None)
r.marker("Muzzle", (0, 0.045, -0.285))
r.export("assets/weapons/sidearm/sidearm.glb")
