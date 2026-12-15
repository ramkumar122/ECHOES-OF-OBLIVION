"""blender -b -P kael.py -> assets/characters/kael/kael.glb. Scripted rigged humanoid (no CC0 rig used), look per STORY_BIBLE §5."""
import os, sys
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d]
import _humanoid
from _rig import mat
m = dict(skin=mat("kael_skin", (0.62, 0.52, 0.47), rough=0.7), hair=mat("kael_hair", (0.035, 0.032, 0.035), rough=0.8),
         hair2=mat("kael_hair_grey", (0.19, 0.19, 0.2), rough=0.85), under=mat("kael_suit", (0.16, 0.22, 0.30), rough=0.7),
         outer=mat("kael_jacket", (0.08, 0.085, 0.095), rough=0.85), trousers=mat("kael_trousers", (0.05, 0.06, 0.075), rough=0.8),
         boots=mat("kael_boots", (0.03, 0.03, 0.035), rough=0.7), belt=mat("kael_belt", (0.07, 0.05, 0.04), rough=0.6),
         dark=mat("kael_eye", (0.01, 0.01, 0.01), rough=0.3), badge=None,
         port=mat("kael_implant", (0.02, 0.05, 0.06), rough=0.3, emit=(0.2, 0.9, 1.0), strength=0.0))
r = _humanoid.build("Kael", 1.0, m)
_humanoid.add_clips(r, "idle walk run sprint crouch_idle crouch_walk jump fall land death hit takedown".split())
r.export("assets/characters/kael/kael.glb")
