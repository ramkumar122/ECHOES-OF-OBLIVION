"""blender -b -P industrial.py -> props/{generator,catwalk_rail_2m,pipe_run_4m,cable_run_4m,lift_cage,counterweight,barrier_low,barrier_steel,
cover_slab,debris_pile_a,debris_pile_b,debris_pile_c}.glb. Runs/rails are 2 m / 4 m along X (front = -Z)."""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _lib import *
write_materials()

def generator(b, g):  # 4 x 4 x 6
    X, R, C = tools(b, g)
    X("Base", MD, -2, 2, 0, 0.4, -2, 2, col=True)
    X("Casing", MP, -1.8, 1.8, 0.4, 4.2, -1.8, 1.8, col=True)
    C("Turbine", MP, "y", (0, 4.2 + 0.7, 0), 1.4, 1.4, n=16, col=True); C("Dome", MD, "y", (0, 5.55, 0), 0.9, 0.3, n=16, r2=0.5)
    X("Stack", MD, -0.3, 0.3, 5.7, 6.0, -0.3, 0.3)
    for i in range(7): X("Fins", MD, -1.9, 1.9, 0.9 + i * 0.4, 1.0 + i * 0.4, -1.85, -1.8)
    for sx in (-1.4, 1.4): C("Pipes", MD, "y", (sx, 2.6, 1.9), 0.18, 3.8, n=8); X("PipeClamps", MP, sx - 0.22, sx + 0.22, 1.2, 1.35, 1.7, 2.1)
    X("Panel", MD, -0.9, 0.9, 1.2, 2.8, -1.86, -1.8)
    X("Screen", "prop_screen_dead", -0.6, 0.6, 1.8, 2.5, -1.87, -1.86)
    X("LedsR", "prop_led_red", 0.5, 0.8, 1.35, 1.45, -1.87, -1.86)
    X("Hazard", "prop_hazard", -1.8, 1.8, 0.4, 0.7, -1.86, -1.8)
    X("Stain", "prop_rust", -1.8, -0.4, 2.8, 4.2, -1.81, -1.8); X("Stain", "prop_rust", 1.0, 1.8, 0.7, 2.0, -1.81, -1.8)
    for sz in (-1.6, 1.6): X("Feet", MD, -2.1, 2.1, 0, 0.1, sz - 0.2, sz + 0.2)

def catwalk_rail_2m(b, g):
    X, R, C = tools(b, g)
    for x in (-0.97, 0.0, 0.97): X("Posts", MP, x - 0.03, x + 0.03, 0, 1.1, -0.03, 0.03, col=True)
    X("Top", MP, -1.0, 1.0, 1.06, 1.12, -0.04, 0.04, col=True); X("Mid", MP, -1.0, 1.0, 0.55, 0.59, -0.02, 0.02); X("Low", MP, -1.0, 1.0, 0.28, 0.31, -0.02, 0.02)
    X("Toe", MD, -1.0, 1.0, 0, 0.12, -0.05, 0.05, col=True)
    X("Wear", "prop_rust", -0.6, -0.1, 0.0, 0.1, -0.052, -0.05)

def pipe_run_4m(b, g):  # centre height 2.0, bracketed to a wall at +Z
    X, R, C = tools(b, g)
    C("Main", MP, "x", (0, 2.0, -0.05), 0.12, 4.0, n=10); C("Small", MD, "x", (0, 1.76, -0.04), 0.06, 4.0, n=8)
    for x in (-1.9, -0.6, 0.7, 1.9): X("Brackets", MD, x - 0.04, x + 0.04, 1.65, 2.14, -0.2, 0.2); X("Brackets", MD, x - 0.06, x + 0.06, 1.62, 2.18, -0.17, -0.12)
    C("Flange", MD, "x", (0.05, 2.0, -0.05), 0.17, 0.08, n=10); C("Flange", MD, "x", (-1.3, 2.0, -0.05), 0.17, 0.08, n=10)
    C("ValveStem", MD, "y", (1.2, 2.25, -0.05), 0.02, 0.25, n=6); C("ValveWheel", "prop_hazard", "y", (1.2, 2.38, -0.05), 0.1, 0.02, n=12)
    X("Leak", "prop_rust", 0.0, 0.14, 0.0, 1.9, 0.0, 0.05)

def cable_run_4m(b, g):  # three emissive cables sagging between clamps; Echo-only reveal
    X, R, C = tools(b, g)
    for k, (y, z) in enumerate(((1.4, 0.0), (1.35, 0.06), (1.48, 0.05))):
        for s in range(8):
            x0 = -2.0 + s * 0.5
            sag = 0.03 * math.sin(math.pi * (s + 0.5) / 8 * 2) * (1 + k * 0.3)
            R("Cables", "prop_cable_glow", (x0 + 0.25, y + sag, z), (0.53, 0.035, 0.035), rz=0, rx=0)
    for x in (-1.9, 0.0, 1.9): X("Clamps", MD, x - 0.03, x + 0.03, 1.3, 1.58, -0.04, 0.12)
    X("Wall", MD, -2.0, 2.0, 1.3, 1.32, 0.12, 0.15)

def lift_cage(b, g):  # 3 x 3 floor, 3 m tall; open at the front (-Z) and back (+Z)
    X, R, C = tools(b, g)
    X("Floor", GR, -1.5, 1.5, -0.15, 0.0, -1.5, 1.5, col=True)
    X("Frame", MD, -1.5, 1.5, -0.3, -0.15, -1.5, 1.5)
    for sx in (-1.5, 1.44):
        for sz in (-1.5, 1.44): X("Posts", MD, sx, sx + 0.06, 0, 3.0, sz, sz + 0.06)
    X("Roof", MD, -1.5, 1.5, 2.9, 3.0, -1.5, 1.5)
    for sx in (-1.5, 1.46):
        X("Sides", MP, sx, sx + 0.04, 0, 1.1, -1.5, 1.5, col=True)
        for y in (1.6, 2.1, 2.6): X("Bars", MD, sx, sx + 0.04, y, y + 0.04, -1.5, 1.5)
    for sz in (-1.5, 1.46):
        X("Gate", MD, -1.5, 1.5, 1.05, 1.1, sz, sz + 0.04); X("Gate", MD, -1.5, 1.5, 2.0, 2.04, sz, sz + 0.04)
    X("Control", MP, -1.4, -1.0, 1.0, 1.4, 0.8, 1.1); X("Buttons", "prop_led_amber", -1.3, -1.2, 1.2, 1.3, 0.78, 0.8)
    X("Lamp", "light_panel", -0.4, 0.4, 2.85, 2.9, -0.4, 0.4)
    X("Hazard", "prop_hazard", -1.5, 1.5, 0.0, 0.1, -1.54, -1.5)

def counterweight(b, g):
    X, R, C = tools(b, g)
    X("Frame", MD, -0.6, 0.6, 0, 0.1, -0.35, 0.35, col=True)
    for sx in (-0.58, 0.54): X("Frame", MD, sx, sx + 0.04, 0.1, 2.2, -0.3, 0.3)
    for i in range(6):
        X("Slabs", CO, -0.52, 0.52, 0.1 + i * 0.3, 0.38 + i * 0.3, -0.3, 0.3, col=(i == 0))
    X("Slabs", CO, -0.52, 0.52, 0.1, 1.88, -0.3, 0.3, col=True, vis=False)
    X("Top", MD, -0.6, 0.6, 2.2, 2.3, -0.3, 0.3); C("Eye", MP, "x", (0, 2.4, 0), 0.1, 0.12, n=8)
    X("Stripe", "prop_hazard", -0.52, 0.52, 0.5, 0.58, -0.31, -0.3)

def barrier_low(b, g):  # 3 x 1 x 1.1 concrete jersey barrier, steel cap; vaultable
    X, R, C = tools(b, g)
    X("Body", CO, -1.5, 1.5, 0, 0.35, -0.5, 0.5, col=True); X("Body", CO, -1.5, 1.5, 0.35, 0.75, -0.4, 0.4, col=True); X("Body", CO, -1.5, 1.5, 0.75, 1.0, -0.25, 0.25, col=True)
    X("Cap", MD, -1.5, 1.5, 1.0, 1.1, -0.3, 0.3, col=True)
    X("Stripe", "prop_hazard", -1.4, -0.7, 0.4, 0.7, -0.405, -0.4); X("Stripe", "prop_hazard", 0.2, 0.9, 0.4, 0.7, -0.405, -0.4)
    X("Crack", "prop_rust", 0.8, 1.45, 0.0, 0.3, -0.505, -0.5)
    X("Feet", MD, -1.45, -1.3, 0, 0.1, -0.6, -0.5); X("Feet", MD, 1.3, 1.45, 0, 0.1, -0.6, -0.5)

def barrier_steel(b, g):  # 2 x 0.5 x 1.0 steel barrier on feet, hazard band
    X, R, C = tools(b, g)
    X("Panel", MP, -1.0, 1.0, 0.2, 1.0, -0.06, 0.06, col=True)
    X("Frame", MD, -1.0, 1.0, 0.94, 1.0, -0.1, 0.1); X("Frame", MD, -1.0, 1.0, 0.2, 0.26, -0.1, 0.1)
    for sx in (-0.9, 0.84): X("Feet", MD, sx, sx + 0.06, 0, 0.9, -0.25, 0.25, col=True); X("FeetBase", MD, sx - 0.1, sx + 0.16, 0, 0.06, -0.25, 0.25)
    X("Hazard", "prop_hazard", -0.9, 0.9, 0.5, 0.7, -0.065, -0.06)
    X("Holes", "prop_plastic_dark", 0.2, 0.5, 0.3, 0.45, -0.07, -0.06)

def cover_slab(b, g):  # fallen wall slab leaning on rubble, ~2.5 x 1.2 x 0.9
    X, R, C = tools(b, g)
    R("Slab", CO, (0, 0.55, 0), (2.5, 0.3, 1.2), rx=-32, col=True)
    X("Rubble", COW, -1.2, 1.2, 0, 0.4, 0.2, 0.7, col=True)
    R("Rebar", "prop_rust", (0.7, 0.9, -0.45), (0.03, 0.03, 0.8), rx=-32)
    R("Chunk", CO, (-1.0, 0.15, -0.55), (0.5, 0.3, 0.4), ry=20, col=True)

def _debris(seed, n, spread, hmax):
    def f(b, g):
        X, R, C = tools(b, g)
        r = rng(seed)
        X("Base", COW, -spread * 0.8, spread * 0.8, 0, 0.18, -spread * 0.6, spread * 0.6, col=True)
        for i in range(n):
            s = (r.uniform(0.25, 0.7), r.uniform(0.15, hmax), r.uniform(0.25, 0.6))
            c = (r.uniform(-spread, spread) * (1 - i / (n + 1)), 0.18 + s[1] / 2 * 0.8, r.uniform(-spread, spread) * 0.7 * (1 - i / (n + 1)))
            R("Chunks", CO, c, s, rx=r.uniform(-25, 25), ry=r.uniform(0, 180), rz=r.uniform(-25, 25), col=True)
        for i in range(3):
            R("Rebar", "prop_rust", (r.uniform(-spread, spread) * 0.6, 0.4 + 0.2 * i, r.uniform(-0.4, 0.4)), (0.03, 0.03, r.uniform(0.6, 1.2)), rx=r.uniform(-30, 30), ry=r.uniform(0, 180))
        if seed == 3: R("Panel", MP, (0.2, 0.6, 0.1), (1.0, 0.04, 0.6), rx=-20, ry=30, col=True); R("PanelB", MD, (-0.6, 0.35, -0.2), (0.6, 0.03, 0.5), rz=15)
        if seed == 2: C("Pipe", MD, "x", (0.0, 0.5, 0.4), 0.1, 1.6, n=8)
    return f
debris_pile_a, debris_pile_b, debris_pile_c = _debris(1, 8, 1.0, 0.7), _debris(2, 6, 1.2, 0.5), _debris(3, 5, 0.9, 0.4)

for n in ("generator catwalk_rail_2m pipe_run_4m cable_run_4m lift_cage counterweight barrier_low barrier_steel cover_slab "
          "debris_pile_a debris_pile_b debris_pile_c").split():
    make(n, globals()[n])
