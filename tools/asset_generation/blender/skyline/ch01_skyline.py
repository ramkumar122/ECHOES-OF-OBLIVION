"""blender -b -P ch01_skyline.py -> assets/environments/ch01/skyline/ch01_skyline.glb (+ two facade PNGs).
Flooded dead city for the ch01_surface terrace (footprints: TASKS.md Phase 3): towers rise from the flood at y -30 south..north
z -90..-1050, the Signal Spire stands at (150, -30, -900) ~254 m tall, a foundation wall hangs under the terrace.
Visual only (no -col). No lit windows anywhere: the cinematic says "Not one light". Deterministic: LCG, no timestamps."""
import os, sys, zlib, struct
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d, os.path.join(_d, "..")]
import common

OUT = "assets/environments/ch01/skyline"
WATER_Y = -30.0
FACADE_TILE = (12.0, 10.8)  # metres per texture repeat: 4 bays x 3 floors (uv1_scale in assets/materials/ch01_skyline)

# ---- facade textures (stdlib PNG; fixed hash so reruns are byte-identical) ----
def _h(a, b, s=0):
    n = (a * 374761393 + b * 668265263 + s * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0

def _png(path, w, h, rows):
    raw = b"".join(b"\x00" + bytes(r) for r in rows)
    def ch(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)
    data = b"\x89PNG\r\n\x1a\n" + ch(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + ch(b"IDAT", zlib.compress(raw, 9)) + ch(b"IEND", b"")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, "wb").write(data)

def facade(kind):
    N = 256
    alb, rgh = [], []
    for py in range(N):
        ra, rr = [], []
        for px in range(N):
            fx, fy = (px / N * 4) % 1.0, (py / N * 3) % 1.0
            bay, flo = int(px / N * 4), int(py / N * 3)
            if kind == "A":  # punched windows
                win = 0.17 < fx < 0.83 and 0.18 < fy < 0.78
            else:            # ribbon windows with mullions
                win = 0.2 < fy < 0.8 and 0.06 < fx < 0.94
            k = _h(bay, flo, 7)
            n = 0.85 + 0.3 * _h(px, py, 3)
            if win:
                v = 0.020 + 0.035 * k * (1.0 if k > 0.2 else 0.0)  # a few blown-out black panes, the rest faint sky
                c = (v * 0.8, v * 1.0, v * 1.25)
                r = 0.10 + 0.2 * _h(bay, flo, 11)
            else:
                stain = 0.55 + 0.45 * (1.0 - fy) * _h(bay, 0, 5)  # grime streaks under each sill
                v = 0.26 * n * stain
                c = (v, v * 1.07, v * 1.16)
                r = 0.88
            ra += [min(255, int((x ** (1 / 2.2)) * 255)) for x in c]
            rr += [int(r * 255)] * 3
        alb.append(ra); rgh.append(rr)
    _png(common.main_path(OUT, f"skyline_facade_{kind}_albedo.png"), N, N, alb)
    _png(common.main_path(OUT, f"skyline_facade_{kind}_rough.png"), N, N, rgh)

facade("A"); facade("B")

# ---- city ----
common.reset()
b = common.Builder()
_s = [20261214]
def rnd():
    _s[0] = (_s[0] * 1664525 + 1013904223) & 0xFFFFFFFF
    return _s[0] / 4294967296.0

CAM, SPIRE = (1.5, 2.2, -55.5), (150.0, -900.0)
def lane_top(x, z, half):  # max tower top y so the Spire sight line from the terrace stays clear (None = no limit)
    t = (CAM[2] - z) / (CAM[2] - SPIRE[1])
    lx, ly = CAM[0] + (SPIRE[0] - CAM[0]) * t, CAM[1] + (200.0 + 30 - CAM[1]) * t
    return ly - 25 if abs(x - lx) < half + 32 else None

def tower(g, cx, cz, w, d, h, facade_kind):
    part = "Facade" + facade_kind
    y0 = WATER_Y - 4
    tiers = 1 + int(rnd() * 2.5) if h > 70 else 1
    top = y0
    for i in range(tiers):
        f = 0.78 ** i
        hh = (WATER_Y + h - top) * (0.62 if i < tiers - 1 else 1.0)
        b.box(g, part, "skyline_tower_" + facade_kind, cx - w * f / 2, cx + w * f / 2, top, top + hh, cz - d * f / 2, cz + d * f / 2)
        top += hh
        fw, fd = w * f, d * f
    # roof: flat cap + machinery, or a broken, jagged crown
    if rnd() < 0.45:
        n = 3
        for i in range(n):
            for j in range(n):
                dh = 1.5 + rnd() * 14
                if rnd() < 0.3: continue
                x0, z0 = cx - fw / 2 + fw / n * i, cz - fd / 2 + fd / n * j
                b.box(g, "Roof", "skyline_roof", x0, x0 + fw / n, top - dh, top + 0.3 + rnd() * 4, z0, z0 + fd / n)
    else:
        b.box(g, "Roof", "skyline_roof", cx - fw / 2 - 0.3, cx + fw / 2 + 0.3, top, top + 0.8, cz - fd / 2 - 0.3, cz + fd / 2 + 0.3)
        mw, md = fw * (0.2 + 0.2 * rnd()), fd * (0.2 + 0.2 * rnd())
        mx, mz = cx + (rnd() - 0.5) * fw * 0.4, cz + (rnd() - 0.5) * fd * 0.4
        b.box(g, "Roof", "skyline_roof", mx - mw / 2, mx + mw / 2, top + 0.8, top + 3.5 + rnd() * 4, mz - md / 2, mz + md / 2)

count = 0
for gz in range(-92, -1060, -74):
    for gx in range(-640, 700, 68):
        r_skip, r_x, r_z, r_h, r_w, r_d, r_k = rnd(), rnd(), rnd(), rnd(), rnd(), rnd(), rnd()
        if r_skip < 0.22: continue
        cx, cz = gx + (r_x - 0.5) * 20, gz + (r_z - 0.5) * 24
        if abs(cx) < 30 and cz > -230: continue                    # the flooded avenue straight ahead of the terrace
        if (cx - SPIRE[0]) ** 2 + (cz - SPIRE[1]) ** 2 < 90 ** 2: continue
        w, d = 20 + 20 * r_w, 20 + 20 * r_d
        far = min(1.0, (-cz - 80) / 500.0)
        h = 40 + (30 + 130 * r_h ** 1.4) * (0.45 + 0.55 * far)    # metres above the water; 40..200
        cap = lane_top(cx, cz, max(w, d) / 2)
        if cap is not None:
            h = min(h, cap - WATER_Y)
            if h < 30: continue
        g = "Near" if cz > -300 else ("Mid" if cz > -650 else "Far")
        tower(g, cx, cz, w, d, h, "A" if r_k < 0.6 else "B"); count += 1
print("TOWERS", count)

# Signal Spire: stepped corner-leg lattice, rings every 14 m, crown, mast, open beacon cage (beacon itself is in the env scene at y 217)
SX, SZ = SPIRE
S = lambda x0, x1, y0, y1, z0, z1: b.box("Spire", "Spire", "skyline_spire", x0, x1, y0, y1, z0, z1)
S(SX - 17, SX + 17, WATER_Y - 4, -12, SZ - 17, SZ + 17)
for y0, y1, w in ((-12, 40, 18), (40, 90, 13), (90, 130, 10), (130, 165, 8), (165, 182, 6)):
    h, L = w / 2, w * 0.2
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0 = SX + sx * h - (L if sx > 0 else 0) ; z0 = SZ + sz * h - (L if sz > 0 else 0)
            S(x0 - (0 if sx > 0 else 0), x0 + L, y0, y1, z0, z0 + L)
    S(SX - w * 0.17, SX + w * 0.17, y0, y1, SZ - w * 0.17, SZ + w * 0.17)
    y = y0
    while y < y1 - 2:
        S(SX - h - 0.4, SX + h + 0.4, y, y + 0.9, SZ - h - 0.4, SZ + h + 0.4); y += 14
S(SX - 8, SX + 8, 182, 186, SZ - 8, SZ + 8)
S(SX - 0.8, SX + 0.8, 186, 214, SZ - 0.8, SZ + 0.8)
for sx in (-1, 1):
    for sz in (-1, 1):
        S(SX + sx * 2.4 - 0.15, SX + sx * 2.4 + 0.15, 214, 220, SZ + sz * 2.4 - 0.15, SZ + sz * 2.4 + 0.15)
S(SX - 3, SX + 3, 220, 220.6, SZ - 3, SZ + 3)
S(SX - 0.25, SX + 0.25, 220.6, 228, SZ - 0.25, SZ + 0.25)

# foundation wall under the terrace and hangar so the drop reads as a building, not a floating slab
b.box("Foundation", "Wall", "concrete_wet", -12.3, 12.3, WATER_Y - 4, -0.3, -56.3, -36)
for x in (-12.3, 12.3):
    b.box("Foundation", "Wall", "concrete_wet", x - 1.2 if x < 0 else x, x if x < 0 else x + 1.2, WATER_Y - 4, -0.3, -56.3, -40)

b.emit()
common.export(common.main_path(OUT, "ch01_skyline.glb"))
