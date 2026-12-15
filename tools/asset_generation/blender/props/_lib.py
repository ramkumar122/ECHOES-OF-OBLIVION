"""Prop helpers on top of common.Builder (ART-5). Godot coordinates, metres, front = -Z.
Adds rotated boxes and n-gon prisms, writes assets/materials/ch01_props/*.tres, exports one GLB per prop.
Deterministic: no clocks, only random.Random(seed)."""
import os, sys, math, random
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d, os.path.join(_d, "..")]
import bpy, common

PROPS = common.main_path("assets/environments/ch01/props")
MATDIR = common.main_path("assets/materials/ch01_props")
# ch01 materials reused from ART-3 (textured): metal_painted, metal_dark, concrete, concrete_wet, grate, floor_tile, wall_panel
MP, MD, CO, COW, GR = "metal_painted", "metal_dark", "concrete", "concrete_wet", "grate"
# name: (rgb, alpha, roughness, metallic, emission rgb or None, emission energy)
MATS = {
    "prop_plastic":      ((0.62, 0.64, 0.62), 1, 0.7, 0.0, None, 0),     # yellowed clinical plastic
    "prop_plastic_dark": ((0.10, 0.11, 0.13), 1, 0.6, 0.0, None, 0),
    "prop_plastic_child": ((0.62, 0.55, 0.30), 1, 0.7, 0.0, None, 0),    # faded child-ward yellow
    "prop_pad":          ((0.38, 0.45, 0.50), 1, 0.9, 0.0, None, 0),     # padded headrest
    "prop_fabric":       ((0.16, 0.18, 0.21), 1, 0.95, 0.0, None, 0),
    "prop_rubber":       ((0.04, 0.04, 0.05), 1, 0.9, 0.0, None, 0),
    "prop_laminate":     ((0.34, 0.31, 0.27), 1, 0.65, 0.0, None, 0),
    "prop_crate":        ((0.22, 0.27, 0.24), 1, 0.6, 0.5, None, 0),     # olive-grey painted steel
    "prop_hazard":       ((0.55, 0.45, 0.08), 1, 0.6, 0.2, None, 0),     # faded hazard yellow
    "prop_paper":        ((0.62, 0.60, 0.54), 1, 0.95, 0.0, None, 0),
    "prop_ceramic":      ((0.70, 0.70, 0.68), 1, 0.4, 0.0, None, 0),
    "prop_coffee":       ((0.05, 0.03, 0.02), 1, 0.5, 0.0, None, 0),
    "prop_sign_face":    ((0.55, 0.62, 0.66), 1, 0.8, 0.0, None, 0),     # blank, Label3D goes on top
    "prop_clock_face":   ((0.60, 0.62, 0.58), 1, 0.7, 0.0, None, 0),
    "prop_key":          ((0.45, 0.50, 0.55), 1, 0.5, 0.0, None, 0),
    "prop_glass":        ((0.55, 0.70, 0.78), 0.28, 0.1, 0.0, None, 0),
    "pod_glass_frost":   ((0.80, 0.90, 0.95), 0.62, 0.75, 0.0, (0.35, 0.55, 0.65), 0.15),  # frosted pod canopy
    "prop_screen":       ((0.05, 0.12, 0.14), 1, 0.3, 0.0, (0.25, 0.80, 0.95), 1.1),
    "prop_screen_dead":  ((0.02, 0.03, 0.035), 1, 0.15, 0.0, None, 0),
    "prop_led_red":      ((0.5, 0.05, 0.04), 1, 0.4, 0.0, (1.0, 0.12, 0.08), 1.6),
    "prop_led_green":    ((0.1, 0.5, 0.2), 1, 0.4, 0.0, (0.2, 1.0, 0.4), 1.4),
    "prop_led_amber":    ((0.5, 0.35, 0.05), 1, 0.4, 0.0, (1.0, 0.65, 0.12), 1.2),
    "prop_emit_cyan":    ((0.3, 0.7, 0.8), 1, 0.4, 0.0, (0.3, 0.85, 1.0), 1.6),
    "prop_cable_glow":   ((0.05, 0.25, 0.28), 1, 0.5, 0.0, (0.2, 0.95, 0.9), 1.8),   # Echo-only reveal cables
    "prop_cell_glow":    ((0.1, 0.3, 0.5), 1, 0.3, 0.0, (0.3, 0.7, 1.0), 1.5),
    "prop_rust":         ((0.30, 0.17, 0.10), 1, 0.9, 0.3, None, 0),
}

def write_materials():
    os.makedirs(MATDIR, exist_ok=True)
    for n, (c, a, r, m, e, ee) in sorted(MATS.items()):
        s = '[gd_resource type="StandardMaterial3D" load_steps=1 format=3]\n\n[resource]\nresource_name = "%s"\n' % n
        s += "albedo_color = Color(%g, %g, %g, %g)\n" % (c + (a,))
        if a < 1: s += "transparency = 1\n"
        if e: s += "emission_enabled = true\nemission = Color(%g, %g, %g, 1)\nemission_energy_multiplier = %g\n" % (e + (ee,))
        s += "metallic = %g\nroughness = %g\n" % (m, r)
        open(os.path.join(MATDIR, n + ".tres"), "w").write(s)

# ---- geometry -------------------------------------------------------------------------------------------------
def _sub(a, b): return (a[0] - b[0], a[1] - b[1], a[2] - b[2])
def _cross(a, b): return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])
def _dot(a, b): return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]

def _add(b, g, part, mat, polys, centre, col=False, vis=True):
    quads = []
    for q in polys:
        n = _cross(_sub(q[1], q[0]), _sub(q[2], q[0]))
        l = math.sqrt(_dot(n, n)) or 1.0
        n = (n[0] / l, n[1] / l, n[2] / l)
        mid = tuple(sum(p[i] for p in q) / 4 for i in range(3))
        if _dot(n, _sub(mid, centre)) < 0:  # wind outward
            q, n = q[::-1], (-n[0], -n[1], -n[2])
        quads.append((list(q), n))
    if g not in b.groups: b.groups.append(g)
    if vis:
        e = b.vis.setdefault((g, part), [mat, []])
        assert e[0] == mat, f"{g}_{part}: two materials {e[0]} / {mat}"
        e[1] += quads
    if col: b.col.setdefault(g, []).extend(quads)

def _rot(p, rx, ry, rz):
    x, y, z = p
    a = math.radians(rx); y, z = y * math.cos(a) - z * math.sin(a), y * math.sin(a) + z * math.cos(a)
    a = math.radians(ry); x, z = x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)
    a = math.radians(rz); x, y = x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a)
    return (x, y, z)

_BF = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 4, 7, 3), (1, 2, 6, 5), (0, 1, 5, 4), (3, 7, 6, 2)]

def bx(b, g, part, mat, x0, x1, y0, y1, z0, z1, col=False, vis=True):
    """Axis-aligned box by extents."""
    assert x1 > x0 and y1 > y0 and z1 > z0, (g, part, (x0, x1, y0, y1, z0, z1))
    b.box(g, part, mat, x0, x1, y0, y1, z0, z1, col=col, vis=vis)

def rb(b, g, part, mat, c, s, rx=0, ry=0, rz=0, col=False, vis=True):
    """Box centred at c, size s, rotated (degrees, applied X then Y then Z)."""
    v = [(sx * s[0] / 2, sy * s[1] / 2, sz * s[2] / 2) for sz in (-1, 1) for sy in (-1, 1) for sx in (-1, 1)]
    # corner order x0y0z0, x1y0z0, x0y1z0, x1y1z0 ... re-map to Builder order (0:000 1:100 2:110 3:010 4..7 same at z1)
    o = [0, 1, 3, 2, 4, 5, 7, 6]
    pts = []
    for i in o:
        r = _rot(v[i], rx, ry, rz); pts.append((r[0] + c[0], r[1] + c[1], r[2] + c[2]))
    _add(b, g, part, mat, [[pts[i] for i in f] for f in _BF], c, col, vis)

def cy(b, g, part, mat, axis, c, r, length, n=10, r2=None, col=False, vis=True):
    """n-gon prism (n even) along axis 'x'|'y'|'z' centred at c; r2 = radius at the +axis end (taper)."""
    r2 = r if r2 is None else r2
    ring = lambda rad, t: [(lambda a, bb: {"x": (t, a, bb), "y": (a, t, bb), "z": (a, bb, t)}[axis])(
        rad * math.cos(2 * math.pi * i / n), rad * math.sin(2 * math.pi * i / n)) for i in range(n)]
    h = length / 2
    A = [(p[0] + c[0], p[1] + c[1], p[2] + c[2]) for p in ring(r, -h)]
    B = [(p[0] + c[0], p[1] + c[1], p[2] + c[2]) for p in ring(r2, h)]
    polys = [[A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]] for i in range(n)]
    for P in (A, B):
        for k in range(1, n - 2, 2): polys.append([P[0], P[k], P[k + 1], P[k + 2]])
    _add(b, g, part, mat, polys, c, col, vis)

def ring(b, g, part, mat, c, R, w, h, segs=12, axis="y", col=False):
    """Hoop of straight segments (w radial, h axial); axis 'y' = horizontal ring, 'z' = vertical ring facing -Z."""
    L = 2 * R * math.tan(math.pi / segs) * 1.02
    for i in range(segs):
        a = 2 * math.pi * (i + 0.5) / segs
        if axis == "y":
            rb(b, g, part, mat, (c[0] + R * math.cos(a), c[1], c[2] + R * math.sin(a)), (w, h, L), ry=-math.degrees(a), col=col)
        else:
            rb(b, g, part, mat, (c[0] + R * math.cos(a), c[1] + R * math.sin(a), c[2]), (w, L, h), rz=math.degrees(a), col=col)

def rng(seed): return random.Random(seed)

# ---- export ---------------------------------------------------------------------------------------------------
def make(name, fn, strip=True):
    """Fresh scene, fn(b, name) adds geometry (primary group == name), exports PROPS/<name>.glb."""
    common.reset(); common._mats.clear()
    b = common.Builder()
    fn(b, name)
    b.emit()
    if strip:  # primary group's mesh nodes lose the '<name>_' prefix (Key0, LightOn ...)
        for ob in bpy.data.objects:
            if ob.type == "MESH" and ob.name.startswith(name + "_"): ob.name = ob.name[len(name) + 1:]
    common.export(os.path.join(PROPS, name + ".glb"))

def tools(b, g):
    """(box, rotated box, prism) bound to builder b and group g."""
    return (lambda *a, **k: bx(b, g, *a, **k), lambda *a, **k: rb(b, g, *a, **k), lambda *a, **k: cy(b, g, *a, **k))
