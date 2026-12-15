"""blender -b -P tech.py -> props/{stasis_pod,keypad,security_rack,mapping_chair,emitter_ring,breaker_panel}.glb
Animated parts are separate top-level groups (Lid, Ring, Lever) so the .tscn wrappers can animate them."""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _lib import *
write_materials()

def stasis_pod(b, g):  # head at +Z, feet at -Z, lid slides off toward -Z
    X, R, C = tools(b, g)
    X("Base", MP, -0.62, 0.62, 0, 0.55, -1.3, 1.3, col=True)
    X("Plinth", MD, -0.66, 0.66, 0, 0.1, -1.34, 1.34)
    X("Bed", "prop_pad", -0.42, 0.42, 0.55, 0.62, -1.15, 1.15)
    X("Head", "prop_pad", -0.25, 0.25, 0.62, 0.7, 0.8, 1.15)
    X("Rails", MD, -0.6, -0.5, 0.55, 0.82, -1.3, 1.3, col=True); X("Rails", MD, 0.5, 0.6, 0.55, 0.82, -1.3, 1.3)
    X("Back", MP, -0.6, 0.6, 0.55, 1.45, 1.22, 1.34, col=True)   # head unit
    X("BackTrim", MD, -0.5, 0.5, 1.45, 1.5, 1.2, 1.36)
    X("Foot", MP, -0.6, 0.6, 0.55, 0.95, -1.34, -1.22, col=True)
    X("Screen", "prop_screen_dead", -0.3, 0.3, 0.68, 0.88, -1.345, -1.34)
    X("Status", "prop_led_red", -0.5, -0.42, 0.88, 0.92, -1.345, -1.34); X("StatusOk", "prop_led_green", 0.42, 0.5, 0.88, 0.92, -1.345, -1.34)
    X("Hoses", "prop_rubber", -0.55, -0.5, 0.2, 0.5, 1.0, 1.04); X("Hoses", "prop_rubber", 0.5, 0.56, 0.1, 0.4, 0.5, 0.54)
    X("Grime", "prop_rust", -0.62, 0.62, 0, 0.04, -1.34, 1.34)
    Xl, Rl, Cl = tools(b, "Lid")
    Rl("Glass", "pod_glass_frost", (0, 1.02, 0), (0.98, 0.04, 2.3), col=False)
    Rl("Glass", "pod_glass_frost", (-0.5, 0.9, 0), (0.04, 0.3, 2.3), rz=0); Rl("Glass", "pod_glass_frost", (0.5, 0.9, 0), (0.04, 0.3, 2.3))
    for z in (-1.1, -0.4, 0.4, 1.1): Xl("Frame", MD, -0.53, 0.53, 1.0, 1.06, z - 0.04, z + 0.04)
    Xl("Frame", MD, -0.53, -0.47, 0.76, 1.06, -1.15, 1.15); Xl("Frame", MD, 0.47, 0.53, 0.76, 1.06, -1.15, 1.15)

def keypad(b, g):  # origin = plate centre on the wall plane (z 0), face toward -Z; 12 keys
    X, R, C = tools(b, g)
    X("Plate", MD, -0.15, 0.15, -0.22, 0.22, -0.03, 0.0, col=True)
    X("Display", "prop_screen", -0.1, 0.1, 0.12, 0.19, -0.035, -0.03)
    X("Slot", "prop_led_red", -0.1, 0.1, 0.095, 0.105, -0.035, -0.03)
    layout = {"Key1": (0, 0), "Key2": (1, 0), "Key3": (2, 0), "Key4": (0, 1), "Key5": (1, 1), "Key6": (2, 1), "Key7": (0, 2), "Key8": (1, 2),
              "Key9": (2, 2), "KeyClear": (0, 3), "Key0": (1, 3), "KeyEnter": (2, 3)}
    for name, (c, r) in layout.items():
        cx, cy_ = -0.08 + c * 0.08, 0.04 - r * 0.07   # viewer-right is -X seen from the front, so mirror x
        cx = -cx
        X(name, "prop_key", cx - 0.028, cx + 0.028, cy_ - 0.026, cy_ + 0.026, -0.05, -0.03)
    X("Wear", "prop_rust", -0.15, 0.15, -0.22, -0.2, -0.032, -0.03)

def security_rack(b, g):
    X, R, C = tools(b, g)
    X("Frame", MD, -0.45, 0.45, 0, 2.0, 0.1, 0.5, col=True); X("Frame", MD, -0.45, -0.4, 0, 2.0, -0.4, 0.1); X("Frame", MD, 0.4, 0.45, 0, 2.0, -0.4, 0.1)
    X("Frame", MD, -0.45, 0.45, 1.95, 2.0, -0.4, 0.1); X("Frame", MD, -0.45, 0.45, 0, 0.05, -0.4, 0.1)
    X("Frame", MD, -0.45, 0.45, 0, 2.0, -0.4, -0.35, col=True, vis=False)
    for i in range(8):
        y = 0.15 + i * 0.22
        X("Units", "prop_plastic_dark", -0.4, 0.4, y, y + 0.18, -0.38, -0.34)
        X("Vents", MP, -0.34, 0.1, y + 0.05, y + 0.13, -0.39, -0.38)
        led = (i * 7) % 3
        X("LedsR", "prop_led_red", 0.2, 0.25, y + 0.07, y + 0.11, -0.39, -0.38) if led == 0 else X("LedsG", "prop_led_green", 0.2, 0.25, y + 0.07, y + 0.11, -0.39, -0.38) if led == 1 else None
    R("Door", MP, (-0.7, 1.0, -0.62), (0.8, 1.9, 0.04), ry=-62)   # door torn open
    X("Cables", "prop_rubber", 0.1, 0.18, 0.0, 1.2, -0.45, -0.38); X("Cables", "prop_rubber", 0.18, 0.24, 0.0, 0.35, -0.6, -0.4)
    X("Hazard", "prop_hazard", -0.4, 0.4, 1.8, 1.9, -0.39, -0.38)

def mapping_chair(b, g):  # reclined clinical chair, headpiece toward +Z; faces -Z
    X, R, C = tools(b, g)
    X("Base", MD, -0.4, 0.4, 0, 0.1, -0.4, 0.5, col=True)
    C("Column", MP, "y", (0, 0.35, 0.1), 0.09, 0.5, n=8, col=True)
    X("Seat", "prop_fabric", -0.3, 0.3, 0.55, 0.65, -0.55, 0.1, col=True)
    R("Back", "prop_fabric", (0, 0.95, 0.38), (0.6, 0.9, 0.12), rx=-25, col=True)
    R("Headrest", "prop_pad", (0, 1.5, 0.62), (0.28, 0.3, 0.12), rx=-25)
    R("Footrest", "prop_fabric", (0, 0.42, -0.7), (0.4, 0.06, 0.4), rx=-20)
    for sx in (-0.38, 0.34): X("Arms", MD, sx, sx + 0.04, 0.65, 0.82, -0.4, 0.15); X("ArmPads", "prop_rubber", sx - 0.02, sx + 0.06, 0.82, 0.86, -0.45, 0.1)
    for sx in (-0.2, 0.2): R("Straps", "prop_rubber", (sx, 0.9, 0.3), (0.05, 0.7, 0.02), rx=-25, ry=0)
    X("Cables", "prop_rubber", -0.04, 0.04, 1.0, 2.2, 0.65, 0.7); X("Led", "prop_led_amber", -0.03, 0.03, 1.38, 1.42, 0.5, 0.52)

def emitter_ring(b, g):  # origin = ring centre (hung from the ceiling); mount rods go up +Y
    X, R, C = tools(b, g)
    X("Mount", MD, -0.25, 0.25, 0.62, 0.7, -0.25, 0.25, col=True); C("Rods", MD, "y", (0, 0.4, 0), 0.04, 0.5, n=8)
    Xr, Rr, Cr = tools(b, "Ring")
    ring(b, "Ring", "Hoop", MP, (0, 0, 0), 1.4, 0.16, 0.14, segs=16, axis="y")
    for i in range(8):
        a = 2 * math.pi * i / 8
        Rr("Emitters", "prop_emit_cyan", (1.4 * math.cos(a), -0.1, 1.4 * math.sin(a)), (0.12, 0.08, 0.12), ry=-math.degrees(a))
    for i in range(4):
        a = math.pi / 2 * i + math.pi / 4
        Rr("Spokes", MD, (0.7 * math.cos(a), 0.0, 0.7 * math.sin(a)), (1.4, 0.05, 0.05), ry=-math.degrees(a))

def breaker_panel(b, g):
    X, R, C = tools(b, g)
    X("Cabinet", MP, -0.45, 0.45, 0, 1.9, 0.0, 0.3, col=True)
    X("Plinth", MD, -0.47, 0.47, 0, 0.1, -0.02, 0.32)
    X("Face", MD, -0.4, 0.4, 0.4, 1.7, -0.02, 0.0)
    X("Slot", "prop_plastic_dark", -0.04, 0.04, 0.6, 1.2, -0.04, -0.02)
    X("LightOff", "prop_led_red", -0.3, -0.18, 1.45, 1.57, -0.035, -0.02)
    X("LightOn", "prop_led_green", 0.18, 0.3, 1.45, 1.57, -0.035, -0.02)
    for i in range(6):
        X("Fuses", "prop_plastic", -0.3 + i * 0.1, -0.24 + i * 0.1, 0.2, 0.34, -0.03, -0.02)
    X("Tag", "prop_hazard", -0.35, 0.35, 1.75, 1.85, -0.02, 0.0)
    X("Door", MP, 0.45, 0.49, 0.0, 1.9, -0.35, 0.0)   # door hanging open
    Xl, Rl, Cl = tools(b, "Lever")
    Xl("Handle", "prop_led_amber", -0.07, 0.07, 0.62, 0.72, -0.1, -0.04); Xl("Stem", MD, -0.02, 0.02, 0.62, 0.72, -0.04, -0.02)

for n in "stasis_pod keypad security_rack mapping_chair emitter_ring breaker_panel".split():
    make(n, globals()[n])
