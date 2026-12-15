"""blender -b -P doors.py -> props/{vault_door,lab_door,blast_door,surface_gate}.glb  (slabs; origin floor centre, thickness along Z)"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _lib import *
write_materials()

def vault_door(b, g):  # 3 x 3 x 0.4
    X, R, C = tools(b, g)
    X("Slab", MD, -1.5, 1.5, 0, 3.0, -0.2, 0.2, col=True)
    X("Plates", MP, -1.4, 1.4, 0.1, 2.9, -0.23, -0.2)
    C("Hub", MD, "z", (0, 1.5, -0.3), 0.55, 0.14, n=16); C("Ring", MP, "z", (0, 1.5, -0.25), 0.8, 0.06, n=16)
    for k in range(5): R("Spokes", MD, (0.42 * math.cos(math.radians(72 * k + 20)), 1.5 + 0.42 * math.sin(math.radians(72 * k + 20)), -0.42), (0.9, 0.08, 0.08), rz=72 * k + 20)
    for i in range(8):
        a = math.radians(45 * i)
        C("Bolts", MP, "z", (1.1 * math.cos(a) * 1.15, 1.5 + 1.1 * math.sin(a) * 1.15, -0.28), 0.1, 0.1, n=8)
    X("Strips", "prop_hazard", -1.4, 1.4, 0.15, 0.3, -0.235, -0.23); X("Strips", "prop_hazard", -1.4, 1.4, 2.7, 2.85, -0.235, -0.23)
    X("Scorch", "prop_rust", 0.3, 1.2, 0.3, 0.9, -0.236, -0.23)
    X("Led", "prop_led_red", -1.3, -1.1, 2.4, 2.5, -0.24, -0.23)

def lab_door(b, g):  # two sliding leaves, 3 x 3 x 0.15
    X, R, C = tools(b, g)
    X("Leaves", MP, -1.5, -0.02, 0, 3.0, -0.075, 0.075, col=True); X("Leaves", MP, 0.02, 1.5, 0, 3.0, -0.075, 0.075)
    X("Windows", "prop_glass", -1.2, -0.3, 1.5, 2.5, -0.08, -0.075); X("WindowsB", "prop_glass", 0.3, 1.2, 1.5, 2.5, -0.08, -0.075)
    X("Trim", MD, -1.5, 1.5, 2.9, 3.0, -0.09, 0.09); X("Trim", MD, -1.5, 1.5, 0.0, 0.12, -0.09, 0.09)
    X("Seam", MD, -0.05, 0.05, 0.12, 2.9, -0.09, -0.075)
    X("Light", "prop_led_red", -0.3, 0.3, 2.62, 2.7, -0.082, -0.075)
    X("Scuffs", "prop_rust", -1.4, -0.7, 0.12, 0.6, -0.081, -0.075)
    X("Hazard", "prop_hazard", 0.4, 1.4, 0.12, 0.25, -0.081, -0.075)

def blast_door(b, g):  # 3 x 3.5 x 0.5
    X, R, C = tools(b, g)
    X("Slab", MD, -1.5, 1.5, 0, 3.5, -0.25, 0.25, col=True)
    X("Plates", MP, -1.4, 1.4, 0.1, 3.4, -0.28, -0.25)
    for k in range(6):  # hazard chevrons
        R("Chevrons", "prop_hazard", (-1.1 + k * 0.44, 0.45, -0.285), (0.18, 0.7, 0.01), rz=35)
    for y in (1.0, 2.0, 3.0): X("Ribs", MD, -1.45, 1.45, y - 0.05, y + 0.05, -0.31, -0.28)
    X("Bolts", MP, -1.4, -1.25, 0.1, 3.4, -0.32, -0.28); X("Bolts", MP, 1.25, 1.4, 0.1, 3.4, -0.32, -0.28)
    X("Lamp", "prop_led_red", -0.25, 0.25, 3.2, 3.3, -0.3, -0.28)
    X("Dent", "prop_rust", -0.9, -0.2, 1.4, 2.1, -0.286, -0.28)

def surface_gate(b, g):  # 6 x 6 x 0.5, two leaves
    X, R, C = tools(b, g)
    X("Leaves", MP, -3.0, -0.05, 0, 6.0, -0.25, 0.25, col=True); X("Leaves", MP, 0.05, 3.0, 0, 6.0, -0.25, 0.25)
    for sx in (-1, 1):
        x0, x1 = (-3.0, -0.05) if sx < 0 else (0.05, 3.0)
        X("Frames", MD, x0, x1, 0, 0.3, -0.29, -0.25); X("Frames", MD, x0, x1, 5.7, 6.0, -0.29, -0.25); X("Frames", MD, x0, x1, 2.9, 3.1, -0.29, -0.25)
        for k in range(4):
            R("Braces", MD, ((x0 + x1) / 2, 1.5 + (k % 2) * 3.0, -0.3), (3.3, 0.14, 0.04), rz=(-1 if sx < 0 else 1) * 42 * (1 if k < 2 else 1))
    X("Hazard", "prop_hazard", -3.0, 3.0, 0.3, 0.55, -0.295, -0.29)
    X("Rust", "prop_rust", -2.9, -1.4, 0.55, 1.6, -0.296, -0.29); X("Rust", "prop_rust", 1.0, 2.8, 4.0, 4.6, -0.296, -0.29)
    X("Lock", MD, -0.3, 0.3, 2.7, 3.3, -0.34, -0.29); X("Lamp", "prop_led_amber", -0.1, 0.1, 3.4, 3.5, -0.32, -0.29)

for n in "vault_door lab_door blast_door surface_gate".split():
    make(n, globals()[n])
