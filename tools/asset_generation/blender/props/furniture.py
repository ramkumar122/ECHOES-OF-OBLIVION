"""blender -b -P furniture.py -> assets/environments/ch01/props/{desk,office_chair,file_drawers_wall,locker_row,crate_small,crate_large,
cart,clinical_cart,weapon_locker,headrest_tray,coffee_cup,desk_recorder,cell_pack,wall_clock,sign_panel,desk_terminal,wall_terminal,cell_dispenser}.glb"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from _lib import *
write_materials()

def desk(b, g):
    X, R, C = tools(b, g)
    X("Top", "prop_laminate", -0.8, 0.8, 0.72, 0.76, -0.4, 0.4, col=True)
    X("Frame", MD, -0.8, -0.74, 0, 0.72, -0.4, 0.4, col=True); X("Frame", MD, 0.74, 0.8, 0, 0.72, -0.4, 0.4)
    X("Frame", MD, -0.74, 0.74, 0.1, 0.72, 0.36, 0.4)  # modesty panel (back = +Z)
    X("Drawers", MP, 0.2, 0.72, 0.1, 0.72, -0.38, 0.36, col=True)
    for i, y in enumerate((0.15, 0.32, 0.5)):
        X("Fronts", "prop_plastic", 0.22, 0.7, y, y + 0.15, -0.395, -0.38)
        X("Handles", MD, 0.4, 0.52, y + 0.07, y + 0.09, -0.41, -0.395)
    X("Papers", "prop_paper", -0.6, -0.25, 0.76, 0.78, -0.25, 0.1)   # stack left to rot
    R("Papers", "prop_paper", (-0.1, 0.77, -0.05), (0.3, 0.012, 0.22), ry=24)
    X("Dust", "prop_rust", 0.3, 0.8, 0.76, 0.762, -0.4, 0.0)

def office_chair(b, g):
    X, R, C = tools(b, g)
    C("Column", MD, "y", (0, 0.27, 0), 0.03, 0.4, n=8)
    for k in range(5):
        R("Base", MD, (0.18 * math.cos(math.radians(72 * k + 10)), 0.07, 0.18 * math.sin(math.radians(72 * k + 10))), (0.34, 0.03, 0.05), ry=-(72 * k + 10))
        X("Wheels", "prop_rubber", 0.33 * math.cos(math.radians(72 * k + 10)) - 0.02, 0.33 * math.cos(math.radians(72 * k + 10)) + 0.02, 0, 0.05,
          0.33 * math.sin(math.radians(72 * k + 10)) - 0.02, 0.33 * math.sin(math.radians(72 * k + 10)) + 0.02)
    X("Seat", "prop_fabric", -0.25, 0.25, 0.46, 0.53, -0.25, 0.25, col=True)
    R("Back", "prop_fabric", (0.02, 0.8, 0.28), (0.46, 0.5, 0.06), rx=-12, rz=4, col=True)   # slumped, leans back and sideways
    R("Arm", MD, (-0.28, 0.65, 0.0), (0.04, 0.03, 0.35)); X("Arm", MD, -0.3, -0.26, 0.5, 0.65, -0.05, -0.01)

def file_drawers_wall(b, g):
    X, R, C = tools(b, g)
    for i in range(5):
        x0 = -1.5 + i * 0.6
        X("Cabinets", MP, x0 + 0.01, x0 + 0.59, 0, 1.8, -0.3, 0.3, col=(i == 0)); 
        for j in range(4):
            y = 0.1 + j * 0.43
            out = 0.0 if (i + j) % 3 else 0.22   # some drawers hang open
            X("Drawers", "prop_plastic", x0 + 0.06, x0 + 0.54, y, y + 0.38, -0.31 - out, -0.3 - out + 0.02)
            X("Handles", MD, x0 + 0.24, x0 + 0.36, y + 0.28, y + 0.31, -0.34 - out, -0.31 - out)
            if out: X("Papers", "prop_paper", x0 + 0.1, x0 + 0.5, y + 0.1, y + 0.13, -0.3 - out, -0.3)
    X("Cabinets", MP, -1.5, 1.5, 0, 1.8, -0.3, 0.3, col=True, vis=False)

def locker_row(b, g):
    X, R, C = tools(b, g)
    X("Body", MP, -1.2, 1.2, 0, 1.9, -0.25, 0.25, col=True)
    X("Plinth", MD, -1.2, 1.2, 0, 0.1, -0.27, -0.25)
    for i in range(6):
        x0 = -1.2 + i * 0.4
        X("Seams", MD, x0 - 0.01, x0 + 0.01, 0.1, 1.9, -0.27, -0.25)
        X("Vents", MD, x0 + 0.08, x0 + 0.32, 1.65, 1.68, -0.27, -0.25); X("Vents", MD, x0 + 0.08, x0 + 0.32, 1.72, 1.75, -0.27, -0.25)
        if i == 2: R("Doors", MP, (x0 + 0.05, 1.0, -0.42), (0.38, 1.75, 0.02), ry=-65)  # ajar
        elif i == 4: X("Dent", "prop_rust", x0 + 0.05, x0 + 0.35, 0.5, 0.9, -0.275, -0.25)
        else: X("Handles", MD, x0 + 0.3, x0 + 0.33, 0.95, 1.1, -0.29, -0.27)
    X("Top", MD, -1.2, 1.2, 1.9, 1.93, -0.26, 0.26)

def _crate(b, g, w, h, d):
    X, R, C = tools(b, g)
    X("Body", "prop_crate", -w / 2, w / 2, 0, h, -d / 2, d / 2, col=True)
    for sx in (-1, 1):
        for sz in (-1, 1):
            X("Posts", MD, (w / 2 - 0.05 if sx > 0 else -w / 2 - 0.01), (w / 2 + 0.01 if sx > 0 else -w / 2 + 0.05), 0, h,
              (d / 2 - 0.05 if sz > 0 else -d / 2 - 0.01), (d / 2 + 0.01 if sz > 0 else -d / 2 + 0.05))
    X("Bands", MD, -w / 2 - 0.01, w / 2 + 0.01, 0, 0.06, -d / 2 - 0.01, d / 2 + 0.01)
    X("Bands", MD, -w / 2 - 0.01, w / 2 + 0.01, h - 0.06, h, -d / 2 - 0.01, d / 2 + 0.01)
    X("Label", "prop_hazard", -w * 0.2, w * 0.2, h * 0.55, h * 0.75, -d / 2 - 0.012, -d / 2)
    X("Latch", MP, -0.06, 0.06, h * 0.4, h * 0.5, -d / 2 - 0.03, -d / 2 - 0.01)
    X("Wear", "prop_rust", w * 0.1, w * 0.4, 0, 0.12, -d / 2 - 0.012, -d / 2)
def crate_small(b, g): _crate(b, g, 0.8, 0.8, 0.8)
def crate_large(b, g):
    _crate(b, g, 1.6, 1.2, 1.2)
    bx(b, g, "Lid", "prop_crate", -0.3, 0.5, 1.2, 1.24, -0.2, 0.3)  # slid-off tarp board

def cart(b, g):
    X, R, C = tools(b, g)
    X("Bed", MD, -0.6, 0.6, 0.3, 0.36, -0.35, 0.35, col=True)
    X("Rail", MP, -0.6, 0.6, 0.36, 0.5, 0.33, 0.35, col=True)
    for sx in (-0.6, 0.57):
        X("Rail", MP, sx, sx + 0.03, 0.36, 0.5, -0.35, 0.35)
    X("Handle", MD, -0.6, 0.6, 0.95, 0.99, 0.37, 0.41); X("Handle", MD, -0.58, -0.54, 0.36, 0.99, 0.37, 0.41); X("Handle", MD, 0.54, 0.58, 0.36, 0.99, 0.37, 0.41)
    for sx in (-0.5, 0.5):
        for sz in (-0.28, 0.28):
            C("Wheels", "prop_rubber", "x", (sx, 0.1, sz), 0.1, 0.07, n=10)
            X("Axle", MD, sx - 0.02, sx + 0.02, 0.1, 0.3, sz - 0.02, sz + 0.02)
    R("Load", "prop_crate", (-0.15, 0.47, 0.0), (0.5, 0.22, 0.4), ry=14)
    R("Load", "prop_crate", (0.3, 0.45, -0.05), (0.35, 0.18, 0.3), ry=-8, rz=3)

def clinical_cart(b, g):
    X, R, C = tools(b, g)
    for sx in (-0.33, 0.33):
        for sz in (-0.22, 0.22): X("Legs", MD, sx - 0.02, sx + 0.02, 0.07, 0.9, sz - 0.02, sz + 0.02, col=True); C("Wheels", "prop_rubber", "x", (sx, 0.05, sz), 0.05, 0.04, n=8)
    X("Shelf", "prop_plastic", -0.38, 0.38, 0.88, 0.92, -0.27, 0.27, col=True)
    X("Shelf", "prop_plastic", -0.38, 0.38, 0.48, 0.5, -0.27, 0.27)
    X("Shelf", "prop_plastic", -0.38, 0.38, 0.14, 0.16, -0.27, 0.27)
    X("Drawers", MP, -0.3, 0.3, 0.52, 0.86, -0.25, 0.25)
    for y in (0.54, 0.7):
        X("Fronts", "prop_plastic", -0.28, 0.28, y, y + 0.14, -0.26, -0.25); X("Handles", MD, -0.1, 0.1, y + 0.06, y + 0.08, -0.29, -0.26)
    X("Rim", MD, -0.38, 0.38, 0.92, 1.0, 0.25, 0.27)
    C("Pole", MD, "y", (0.33, 1.3, 0.2), 0.012, 0.8, n=6); X("Hook", MD, 0.28, 0.38, 1.68, 1.7, 0.18, 0.22)
    X("Tray", "prop_plastic_dark", -0.25, 0.1, 0.92, 0.95, -0.2, 0.1); R("Tray", "prop_plastic_dark", (0.2, 0.95, -0.05), (0.2, 0.03, 0.15), ry=30)

def weapon_locker(b, g):
    X, R, C = tools(b, g)
    X("Body", MP, -0.5, 0.5, 0, 2.0, 0.1, 0.25, col=True); X("Body", MP, -0.5, -0.46, 0, 2.0, -0.25, 0.1); X("Body", MP, 0.46, 0.5, 0, 2.0, -0.25, 0.1)
    X("Body", MP, -0.5, 0.5, 1.96, 2.0, -0.25, 0.1); X("Body", MP, -0.5, 0.5, 0, 0.04, -0.25, 0.1)
    X("Body", MP, -0.5, 0.5, 0, 2.0, -0.25, -0.2, col=True, vis=False)
    for i, y in enumerate((0.5, 1.0, 1.5)):
        X("Racks", MD, -0.44, 0.44, y, y + 0.04, -0.2, 0.1)
        for k in range(3): X("Brackets", "prop_rubber", -0.3 + k * 0.3, -0.26 + k * 0.3, y + 0.04, y + 0.2, -0.05, 0.0)
    R("Door", "prop_glass", (0.78, 1.0, -0.45), (0.9, 1.9, 0.03), ry=-48)
    R("DoorFrame", MD, (0.35, 1.0, -0.53), (0.04, 1.94, 0.04), ry=-48); R("DoorFrame", MD, (1.21, 1.0, -0.36), (0.04, 1.94, 0.04), ry=-48)
    X("Plate", "prop_led_red", -0.1, 0.1, 1.75, 1.8, -0.26, -0.25)

def headrest_tray(b, g):
    X, R, C = tools(b, g)  # child-sized: 0.35 x 0.22
    X("Tray", "prop_plastic_child", -0.18, 0.18, 0.0, 0.025, -0.12, 0.12)
    X("Rim", "prop_plastic_child", -0.18, 0.18, 0.025, 0.05, -0.12, -0.105); X("Rim", "prop_plastic_child", -0.18, 0.18, 0.025, 0.05, 0.105, 0.12)
    X("Rim", "prop_plastic_child", -0.18, -0.165, 0.025, 0.05, -0.105, 0.105); X("Rim", "prop_plastic_child", 0.165, 0.18, 0.025, 0.05, -0.105, 0.105)
    R("Pad", "prop_pad", (-0.04, 0.06, 0.0), (0.2, 0.06, 0.15))
    X("Strap", "prop_rubber", -0.14, -0.12, 0.025, 0.04, -0.1, 0.1)
    R("Sensor", "prop_plastic_dark", (0.12, 0.05, 0.0), (0.05, 0.02, 0.06), ry=15)  # sensor puck that fits a child's temple

def coffee_cup(b, g):
    X, R, C = tools(b, g)
    C("Cup", "prop_ceramic", "y", (0, 0.045, 0), 0.04, 0.09, n=10, r2=0.045)
    C("Coffee", "prop_coffee", "y", (0, 0.085, 0), 0.036, 0.008, n=10)
    X("Handle", "prop_ceramic", 0.04, 0.075, 0.03, 0.07, -0.008, 0.008)
    X("Ring", "prop_coffee", 0.06, 0.1, 0.0, 0.002, -0.03, 0.01)

def desk_recorder(b, g):
    X, R, C = tools(b, g)
    X("Body", "prop_plastic_dark", -0.2, 0.2, 0, 0.1, -0.13, 0.13)
    X("Face", MD, -0.19, 0.19, 0.1, 0.108, -0.12, 0.12)
    for sx in (-0.09, 0.09):
        C("Reels", MP, "y", (sx, 0.12, 0.0), 0.06, 0.03, n=10); C("Hubs", MD, "y", (sx, 0.14, 0.0), 0.012, 0.02, n=8)
    X("Buttons", "prop_key", -0.15, 0.15, 0.04, 0.06, -0.14, -0.13); X("Led", "prop_led_amber", 0.14, 0.17, 0.09, 0.1, -0.13, -0.12)
    X("Tape", "prop_rubber", -0.09, 0.09, 0.105, 0.108, -0.12, -0.115)

def cell_pack(b, g):
    X, R, C = tools(b, g)
    X("Body", "prop_plastic_dark", -0.09, 0.09, 0, 0.05, -0.04, 0.04)
    X("Cells", "prop_cell_glow", -0.075, 0.075, 0.015, 0.035, -0.042, -0.04)
    X("Cap", MD, -0.095, -0.085, 0, 0.05, -0.04, 0.04); X("Cap", MD, 0.085, 0.095, 0, 0.05, -0.04, 0.04)
    X("Tag", "prop_hazard", -0.03, 0.03, 0.036, 0.048, -0.042, -0.04)

def wall_clock(b, g):  # origin = clock centre on the wall plane, face toward -Z, frozen 03:12
    X, R, C = tools(b, g)
    C("Frame", MD, "z", (0, 0, -0.03), 0.27, 0.06, n=16, col=True)
    C("Face", "prop_clock_face", "z", (0, 0, -0.063), 0.24, 0.006, n=16)
    for k in range(12):
        a = math.radians(30 * k)
        L = 0.045 if k % 3 == 0 else 0.025
        R("Ticks", "prop_rubber", (-math.sin(a) * (0.22 - L / 2), math.cos(a) * (0.22 - L / 2), -0.069), (0.01, L, 0.004), rz=30 * k)
    def hand(deg, L, w, z, part):
        a = math.radians(deg); R(part, "prop_rubber", (-math.sin(a) * L / 2, math.cos(a) * L / 2, z), (w, L, 0.004), rz=deg)
    hand(3.2 * 30, 0.12, 0.016, -0.072, "Hands"); hand(12 * 6, 0.19, 0.01, -0.076, "Hands")  # 03:12 -> hour 96 deg, minute 72 deg, clockwise seen from -Z
    C("Hub", MD, "z", (0, 0, -0.08), 0.015, 0.008, n=8)
    C("Glass", "prop_glass", "z", (0, 0, -0.085), 0.245, 0.004, n=16)
    X("Crack", "prop_rust", 0.05, 0.12, 0.05, 0.052, -0.09, -0.087)

def sign_panel(b, g):  # 1.2 x 0.6 plate centred at y 0 on the wall plane; blank Face for a Label3D
    X, R, C = tools(b, g)
    X("Frame", MD, -0.62, 0.62, -0.32, 0.32, -0.04, 0.0, col=True)
    X("Face", "prop_sign_face", -0.58, 0.58, -0.28, 0.28, -0.05, -0.04)
    for sx in (-0.5, 0.5): X("Bolts", MP, sx - 0.02, sx + 0.02, 0.24, 0.28, -0.06, -0.05); X("Bolts", MP, sx - 0.02, sx + 0.02, -0.28, -0.24, -0.06, -0.05)
    X("Stain", "prop_rust", 0.2, 0.55, -0.28, -0.1, -0.052, -0.05)

def desk_terminal(b, g):  # sits on a desk top, base at y 0
    X, R, C = tools(b, g)
    X("Base", "prop_plastic", -0.2, 0.2, 0, 0.04, -0.12, 0.12)
    X("Neck", MD, -0.04, 0.04, 0.04, 0.16, 0.05, 0.1)
    R("Body", "prop_plastic", (0, 0.3, 0.06), (0.46, 0.34, 0.2), rx=-6)
    R("Screen", "prop_screen", (0, 0.3, -0.043), (0.38, 0.26, 0.012), rx=-6)
    X("Keyboard", "prop_plastic_dark", -0.18, 0.18, 0.0, 0.025, -0.3, -0.14); X("Keys", "prop_key", -0.16, 0.16, 0.025, 0.035, -0.28, -0.16)
    X("Led", "prop_led_amber", 0.14, 0.17, 0.05, 0.06, -0.125, -0.12)

def wall_terminal(b, g):  # standing console hugging a wall: back at +Z
    X, R, C = tools(b, g)
    X("Body", MP, -0.45, 0.45, 0, 1.05, -0.2, 0.2, col=True)
    X("Plinth", MD, -0.47, 0.47, 0, 0.1, -0.22, 0.22)
    R("Frame", MD, (0, 1.4, 0.05), (0.84, 0.6, 0.12), rx=-18, col=True)
    R("Screen", "prop_screen", (0, 1.4, -0.016), (0.74, 0.5, 0.02), rx=-18)
    R("Shelf", "prop_plastic_dark", (0, 1.07, -0.2), (0.8, 0.04, 0.3), rx=0); X("Keys", "prop_key", -0.3, 0.3, 1.09, 1.11, -0.3, -0.12)
    X("Leds", "prop_led_red", 0.3, 0.38, 0.6, 0.64, -0.205, -0.2); X("LedsG", "prop_led_green", 0.18, 0.26, 0.6, 0.64, -0.205, -0.2)
    X("Vent", MD, -0.35, 0.1, 0.3, 0.55, -0.205, -0.2)

def cell_dispenser(b, g):
    X, R, C = tools(b, g)
    X("Body", MP, -0.3, 0.3, 0, 1.5, -0.25, 0.25, col=True)
    X("Window", "prop_glass", -0.22, 0.22, 0.9, 1.35, -0.265, -0.25)
    for r in range(3):
        for c in range(3): X("Cells" if (r + c) % 4 == 0 else "CellsOff", "prop_cell_glow" if (r + c) % 4 == 0 else "prop_plastic_dark", -0.2 + c * 0.14, -0.1 + c * 0.14, 0.95 + r * 0.14, 1.05 + r * 0.14, -0.26, -0.25)
    X("Slot", "prop_plastic_dark", -0.15, 0.15, 0.5, 0.62, -0.28, -0.25); X("SlotLed", "prop_led_amber", -0.12, 0.12, 0.64, 0.66, -0.27, -0.25)
    X("Cap", MD, -0.32, 0.32, 1.5, 1.55, -0.27, 0.27); X("Plinth", MD, -0.32, 0.32, 0, 0.1, -0.27, 0.27)
    X("Stripe", "prop_hazard", -0.3, 0.3, 0.2, 0.28, -0.255, -0.25)

for n, f in list(globals().items()):
    if n in ("desk office_chair file_drawers_wall locker_row crate_small crate_large cart clinical_cart weapon_locker headrest_tray coffee_cup "
             "desk_recorder cell_pack wall_clock sign_panel desk_terminal wall_terminal cell_dispenser").split():
        make(n, f)
