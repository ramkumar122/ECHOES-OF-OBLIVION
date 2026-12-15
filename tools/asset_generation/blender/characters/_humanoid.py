"""Humanoid skeleton, body parts and clip library shared by Kael and the staff figure (ART-6)."""
import math
from math import sin, cos, pi
from _rig import Rig, mat

def bones():
    b = [("Root", None, (0, 0, 0), (0, 0.1, 0)), ("Hips", "Root", (0, 0.95, 0), (0, 1.05, 0)),
         ("Spine", "Hips", (0, 1.05, 0), (0, 1.25, 0)), ("Chest", "Spine", (0, 1.25, 0), (0, 1.45, 0)),
         ("Neck", "Chest", (0, 1.45, 0), (0, 1.55, 0)), ("Head", "Neck", (0, 1.55, 0), (0, 1.80, 0))]
    for sx, S in ((-1, "L"), (1, "R")):  # character faces -Z, so his left is -X
        x = sx * 0.21
        b += [(f"UpperArm_{S}", "Chest", (x, 1.45, 0), (x, 1.17, 0)), (f"LowerArm_{S}", f"UpperArm_{S}", (x, 1.17, 0), (x, 0.92, 0)),
              (f"Hand_{S}", f"LowerArm_{S}", (x, 0.92, 0), (x, 0.80, 0))]
        x = sx * 0.09
        b += [(f"UpperLeg_{S}", "Hips", (x, 0.93, 0), (x, 0.50, 0)), (f"LowerLeg_{S}", f"UpperLeg_{S}", (x, 0.50, 0), (x, 0.09, 0)),
              (f"Foot_{S}", f"LowerLeg_{S}", (x, 0.09, 0), (x, 0.0, 0))]
    return b

def build(name, scale, m, coat=False):
    """m: material dict skin, hair, hair2, under, outer, trousers, boots, belt, dark, port, badge."""
    r = Rig(name, scale); r.build_bones(bones()); p = r.part
    p("Pelvis", "box", (0, 0.96, 0), (0.34, 0.2, 0.2), m["trousers"], "Hips")
    p("Belt", "box", (0, 1.05, 0), (0.35, 0.05, 0.21), m["belt"], "Hips")
    p("Waist", "box", (0, 1.17, 0), (0.31, 0.22, 0.19), m["under"], "Spine")
    p("Torso", "box", (0, 1.37, 0), (0.40, 0.28, 0.24), m["outer"], "Chest")
    p("Collar", "box", (0, 1.50, 0.015), (0.22, 0.06, 0.22), m["outer"], "Chest")
    p("JacketHem", "box", (0, 1.13, 0), (0.37, 0.22, 0.22), m["outer"], "Spine")
    if coat:  # clinic coat: long skirt to the knee, two panels so the legs can swing
        for sx in (-1, 1): p(f"CoatSkirt{sx}", "box", (sx * 0.095, 0.80, 0.0), (0.185, 0.46, 0.25), m["outer"], "Hips")
        p("Badge", "box", (0.1, 1.38, -0.126), (0.07, 0.045, 0.01), m["badge"], "Chest")
    p("Neck", "cyl", (0, 1.52, 0), (0.10, 0.12, 0.10), m["skin"], "Neck")
    p("Head", "sph", (0, 1.67, 0), (0.19, 0.24, 0.22), m["skin"], "Head")
    p("Hair", "sph", (0, 1.715, 0.025), (0.2, 0.2, 0.235), m["hair"], "Head")
    p("Jaw", "sph", (0, 1.63, -0.012), (0.185, 0.13, 0.2), m["hair2"] if not coat else m["skin"], "Head")
    p("Nose", "box", (0, 1.66, -0.115), (0.03, 0.05, 0.04), m["skin"], "Head")
    for sx in (-1, 1):
        p(f"Eye{sx}", "box", (sx * 0.04, 1.685, -0.108), (0.03, 0.014, 0.02), m["dark"], "Head")
        p(f"Ear{sx}", "sph", (sx * 0.097, 1.665, 0.02), (0.03, 0.06, 0.045), m["skin"], "Head")
        p(f"Temple{sx}", "box", (sx * 0.092, 1.71, -0.005), (0.02, 0.07, 0.1), m["hair2"], "Head")
    if m.get("port"): p("ImplantPort", "sph", (0.103, 1.655, 0.055), (0.026, 0.026, 0.026), m["port"], "Head")
    for sx, S in ((-1, "L"), (1, "R")):
        x = sx * 0.21
        p(f"Shoulder_{S}", "sph", (x, 1.44, 0), (0.13, 0.13, 0.13), m["outer"], f"UpperArm_{S}")
        p(f"UpperArm_{S}", "cyl", (x, 1.31, 0), (0.10, 0.28, 0.10), m["outer"], f"UpperArm_{S}")
        p(f"LowerArm_{S}", "cyl", (x, 1.045, 0), (0.085, 0.27, 0.085), m["outer"], f"LowerArm_{S}")
        p(f"Cuff_{S}", "cyl", (x, 0.93, 0), (0.075, 0.05, 0.075), m["under"], f"LowerArm_{S}")
        p(f"Hand_{S}", "box", (x, 0.86, 0), (0.07, 0.12, 0.09), m["skin"], f"Hand_{S}")
        x = sx * 0.09
        p(f"UpperLeg_{S}", "cyl", (x, 0.72, 0), (0.15, 0.44, 0.15), m["trousers"], f"UpperLeg_{S}")
        p(f"LowerLeg_{S}", "cyl", (x, 0.30, 0), (0.12, 0.41, 0.12), m["trousers"], f"LowerLeg_{S}")
        p(f"Ankle_{S}", "cyl", (x, 0.13, 0), (0.135, 0.12, 0.135), m["boots"], f"LowerLeg_{S}")
        p(f"Boot_{S}", "box", (x, 0.045, -0.05), (0.11, 0.09, 0.27), m["boots"], f"Foot_{S}")
    return r

# ---- clips -------------------------------------------------------------------------------------------------------
def _lerp(a, b, t): return a + (b - a) * t
def _ease(t): return t * t * (3 - 2 * t)

def stance(d, leg=0.0, knee=0.0, hips=0.0, lean=0.0, head=0.0, arm=0.0, elbow=0.2, lside=1.0):
    """Static pose into dict d: leg swing x on both legs (foot kept flat), crouch via knee."""
    for S, k in (("L", 1), ("R", 1)):
        d[f"UpperLeg_{S}"] = (leg, 0, 0); d[f"LowerLeg_{S}"] = (-knee, 0, 0); d[f"Foot_{S}"] = (-(leg - knee), 0, 0)
        d[f"UpperArm_{S}"] = (arm, 0, 0); d[f"LowerArm_{S}"] = (elbow, 0, 0)
    d["loc:Hips"] = (0, hips, 0)
    d["Spine"] = (-lean * 0.5, 0, 0); d["Chest"] = (-lean * 0.5, 0, 0); d["Head"] = (-head + lean * 0.8, 0, 0)
    return d

def gait(t, leg, arm, knee, bob, lean, elbow, flat=0.7, crouch=0.0, crouch_hips=0.0):
    d = {}
    for S, ph in (("L", 0.0), ("R", 0.5)):
        a = sin(2 * pi * (t + ph))              # +: leg forward
        k = knee * max(0.0, -cos(2 * pi * (t + ph)) * 0.0 + max(0.0, sin(2 * pi * (t + ph) + 1.0))) + crouch
        up = leg * a + crouch * 0.55
        d[f"UpperLeg_{S}"] = (up, 0, 0); d[f"LowerLeg_{S}"] = (-k, 0, 0); d[f"Foot_{S}"] = (-(up - k) * flat, 0, 0)
        d[f"UpperArm_{S}"] = (-arm * a, 0, 0); d[f"LowerArm_{S}"] = (elbow, 0, 0)
    d["loc:Hips"] = (0, -abs(bob * cos(2 * pi * t)) - crouch_hips, 0)
    d["Hips"] = (0, 0.08 * sin(2 * pi * t) * (leg > 0.3), 0)
    d["Spine"] = (-lean * 0.5 - crouch * 0.1, 0, 0); d["Chest"] = (-lean * 0.5, -0.08 * sin(2 * pi * t) * arm, 0)
    d["Head"] = (lean * 0.8, 0, 0)
    return d

def add_clips(r, names):
    c = r.clip
    def idle(t):
        d = stance({}, elbow=0.15, arm=0.0)
        d["Chest"] = (-0.02 * sin(2 * pi * t), 0, 0); d["Head"] = (0.015 * sin(2 * pi * t + 1), 0.04 * sin(2 * pi * t), 0)
        for S, s in (("L", 1), ("R", -1)): d[f"UpperArm_{S}"] = (0.02 * sin(2 * pi * t), 0, s * 0.05 * 0 + 0.0)
        d["loc:Hips"] = (0, -0.006 * sin(4 * pi * t), 0)
        return d
    if "idle" in names: c("idle", 3.0, idle)
    if "walk" in names: c("walk", 1.0, lambda t: gait(t, 0.42, 0.35, 0.75, 0.025, 0.04, 0.2))
    if "run" in names: c("run", 0.64, lambda t: gait(t, 0.8, 0.9, 1.3, 0.05, 0.16, 1.4))
    if "sprint" in names: c("sprint", 0.52, lambda t: gait(t, 0.95, 1.1, 1.5, 0.06, 0.3, 1.5))
    if "crouch_idle" in names:
        def ci(t):
            d = stance({}, leg=1.0, knee=1.9, hips=-0.34, lean=0.35, head=0.25, arm=0.3, elbow=0.6)
            d["Chest"] = (-0.175 - 0.015 * sin(2 * pi * t), 0, 0); return d
        c("crouch_idle", 3.0, ci)
    if "crouch_walk" in names:
        def cw(t):
            d = gait(t, 0.3, 0.2, 0.5, 0.01, 0.0, 0.5, flat=0.4, crouch=0.9, crouch_hips=0.30)
            d["Spine"] = (-0.18, 0, 0); d["Chest"] = (-0.18, 0, 0); d["Head"] = (0.2, 0, 0); return d
        c("crouch_walk", 1.2, cw)
    if "jump" in names:
        def jump(t):  # crouch -> spring -> tuck
            if t < 0.3: u = _ease(t / 0.3); return stance({}, leg=1.0 * u, knee=1.9 * u, hips=-0.34 * u, lean=0.3 * u, arm=0.8 * u, elbow=0.5)
            u = _ease(min(1.0, (t - 0.3) / 0.7)); d = stance({}, leg=_lerp(1.0, 0.7, u), knee=_lerp(1.9, 1.3, u), hips=_lerp(-0.34, 0.0, u), lean=_lerp(0.3, -0.05, u), arm=_lerp(0.8, -1.9, u), elbow=0.4)
            return d
        c("jump", 0.6, jump)
    if "fall" in names:
        def fall(t):
            d = stance({}, leg=0.3, knee=0.7, lean=-0.1, arm=-1.2 + 0.1 * sin(2 * pi * t), elbow=0.3)
            d["UpperLeg_R"] = (0.5 + 0.1 * sin(2 * pi * t), 0, 0); d["UpperArm_L"] = (-1.2, 0, -0.5); d["UpperArm_R"] = (-1.2, 0, 0.5)
            return d
        c("fall", 1.0, fall)
    if "land" in names:
        def land(t):
            u = sin(pi * min(1.0, t * 1.0)) if t < 1 else 0
            return stance({}, leg=1.0 * u, knee=1.9 * u, hips=-0.34 * u, lean=0.35 * u, arm=0.3 * u, elbow=0.5)
        c("land", 0.5, land)
    if "death" in names:
        def death(t):
            u = _ease(min(1.0, t / 0.8)); v = _ease(max(0.0, (t - 0.6) / 0.4))
            d = stance({}, leg=0.0, knee=0.15 * u, arm=-0.5 * u, elbow=0.4)
            d["Hips"] = (1.45 * u, 0, 0)                     # pitch backward onto the floor
            d["loc:Hips"] = (0, -0.76 * u + 0.04 * v, -0.0)
            d["Head"] = (-0.3 * u, 0, 0.2 * v); d["UpperArm_L"] = (-0.3 * u, 0, -0.9 * u); d["UpperArm_R"] = (0.4 * u, 0, 0.7 * u)
            return d
        c("death", 1.4, death)
    if "hit" in names:
        def hit(t):
            u = sin(pi * t) * (1 - t * 0.3); d = stance({}, leg=0.15 * u, knee=0.3 * u, hips=-0.04 * u, lean=-0.35 * u, head=-0.3 * u, arm=-0.5 * u, elbow=0.6)
            d["Chest"] = (0.25 * u, 0.35 * u, 0); return d
        c("hit", 0.45, hit)
    if "takedown" in names:
        def td(t):  # lunge forward, hooking arm sweep, recover
            u = sin(pi * min(1.0, t / 0.85)) if t < 0.85 else 0
            d = stance({}, leg=0.0, knee=0.0, lean=0.45 * u, arm=0.0, elbow=0.2)
            d["UpperLeg_R"] = (0.9 * u, 0, 0); d["LowerLeg_R"] = (-0.4 * u, 0, 0); d["Foot_R"] = (-0.5 * u, 0, 0)
            d["UpperLeg_L"] = (-0.45 * u, 0, 0); d["LowerLeg_L"] = (-0.2 * u, 0, 0); d["Foot_L"] = (0.5 * u, 0, 0)
            d["loc:Hips"] = (0, -0.18 * u, 0)
            d["UpperArm_R"] = (-1.6 * u * (1 - 0.5 * sin(pi * t)), 0, 0.4 * u); d["LowerArm_R"] = (1.2 * u, 0, 0)
            d["UpperArm_L"] = (-1.0 * u, 0, -0.3 * u); d["LowerArm_L"] = (1.0 * u, 0, 0)
            d["Hips"] = (0, 0.4 * u, 0)
            return d
        c("takedown", 1.2, td)
    if "keypad" in names:
        def kp(t):  # right arm raised to a wall keypad, four deliberate presses
            d = stance({}, elbow=0.1, lean=0.05, head=0.15)
            press = max(0.0, sin(2 * pi * 4 * t)) * 0.12
            d["UpperArm_R"] = (-1.35, 0, 0.1); d["LowerArm_R"] = (1.0 + press, 0, 0); d["Hand_R"] = (-0.4 + press, 0, 0)
            d["UpperArm_L"] = (0.05, 0, -0.05); d["LowerArm_L"] = (0.2, 0, 0)
            return d
        c("keypad", 2.5, kp)
