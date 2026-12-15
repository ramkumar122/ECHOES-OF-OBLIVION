"""blender -b -P staff.py -> assets/characters/staff/staff.glb. Clinician silhouette (Dr. Brenn: ~1.68 m, short hair, clinic coat over scrubs, badge)."""
import os, sys
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d]
import _humanoid
from _rig import mat
m = dict(skin=mat("staff_skin", (0.55, 0.42, 0.36), rough=0.7), hair=mat("staff_hair", (0.20, 0.19, 0.2), rough=0.85),
         hair2=mat("staff_hair2", (0.2, 0.19, 0.2), rough=0.85), under=mat("staff_scrubs", (0.12, 0.33, 0.36), rough=0.8),
         outer=mat("staff_coat", (0.62, 0.65, 0.68), rough=0.75), trousers=mat("staff_trousers", (0.10, 0.28, 0.31), rough=0.8),
         boots=mat("staff_shoes", (0.5, 0.52, 0.54), rough=0.6), belt=mat("staff_belt", (0.12, 0.28, 0.3), rough=0.8),
         dark=mat("staff_eye", (0.01, 0.01, 0.01), rough=0.3), badge=mat("staff_badge", (0.15, 0.3, 0.6), rough=0.5), port=None)
r = _humanoid.build("Staff", 0.92, m, coat=True)
_humanoid.add_clips(r, "idle walk run keypad".split())
r.export("assets/characters/staff/staff.glb")
