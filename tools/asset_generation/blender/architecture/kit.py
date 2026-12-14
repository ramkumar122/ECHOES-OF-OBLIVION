"""Modular architecture kit: every function adds boxes to a common.Builder. Godot coordinates, metres, floor y 0."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
import common
from common import Builder

T = 0.3          # wall / slab thickness (outward from the room footprint)
DEEP = 0.3       # floor slab depth

def _gaps(a0, a1, openings, ymax=None):
    """Solid intervals of [a0, a1] between openings (a0, a1, y0, y1); an opening only counts if it reaches above ymax."""
    cut = sorted((o[0], o[1]) for o in openings if ymax is None or (o[2] <= ymax < o[3]))
    out, cur = [], a0
    for c0, c1 in cut:
        if c0 > cur + 1e-6: out.append((cur, c0))
        cur = max(cur, c1)
    if cur < a1 - 1e-6: out.append((cur, a1))
    return out

class Room:
    def __init__(self, b, name, x0, x1, z0, z1, h, floor="floor_tile", wall="wall_panel", ceil="ceiling_panel",
                 walls=None, ceiling=True, y0=0.0, trim=True, thick=None):
        """walls: side ('n' = z0 face, 's' = z1, 'w' = x0, 'e' = x1) -> list of openings (a0, a1, y0, y1) along the wall
        (x for n/s, z for e/w); [] = solid wall; missing side = no wall (the neighbour owns that plane).
        Wall slabs sit OUTSIDE the footprint, so the interior is exactly the footprint."""
        self.b, self.n = b, name
        self.x0, self.x1, self.z0, self.z1, self.h, self.y0 = x0, x1, z0, z1, h, y0
        self.floor_m, self.wall_m, self.ceil_m = floor, wall, ceil
        self.walls = walls or {}
        self.ceiling = ceiling
        self.trim = trim
        self.thick = thick or {}

    def t(self, side):
        return self.thick.get(side, T)

    def _wall_box(self, part, mat, side, a0, a1, y0, y1, col=True):
        b, n, t = self.b, self.n, self.t(side)
        if side == "n": b.box(n, part, mat, a0, a1, y0, y1, self.z0 - t, self.z0, col)
        elif side == "s": b.box(n, part, mat, a0, a1, y0, y1, self.z1, self.z1 + t, col)
        elif side == "w": b.box(n, part, mat, self.x0 - t, self.x0, y0, y1, a0, a1, col)
        else: b.box(n, part, mat, self.x1, self.x1 + t, y0, y1, a0, a1, col)

    def _span(self, side):
        t = lambda s: self.t(s) if s in self.walls else 0
        if side in "ns": return self.x0 - t("w"), self.x1 + t("e")
        return self.z0, self.z1

    def build(self, floor=True):
        b, n = self.b, self.n
        top = self.y0 + self.h
        if floor:
            b.box(n, "Floor", self.floor_m, self.x0, self.x1, self.y0 - DEEP, self.y0, self.z0, self.z1, True)
        if self.ceiling:
            e = lambda s: self.t(s) if s in self.walls else 0
            b.box(n, "Ceiling", self.ceil_m, self.x0 - e("w"), self.x1 + e("e"), top, top + T,
                  self.z0 - e("n"), self.z1 + e("s"), True)
        for side, ops in self.walls.items():
            a0, a1 = self._span(side)
            fl = self.y0 - DEEP
            for s0, s1 in _gaps(a0, a1, ops):
                self._wall_box("Walls", self.wall_m, side, s0, s1, fl, top)
            for o in ops:
                if o[3] < top: self._wall_box("Walls", self.wall_m, side, o[0], o[1], o[3], top)
                if o[2] > self.y0: self._wall_box("Walls", self.wall_m, side, o[0], o[1], fl, o[2])
                elif self.t(side) > T:  # deep opening: keep a floor through the wall
                    self._wall_box("Threshold", "metal_dark", side, o[0], o[1], fl, self.y0)
                if len(o) > 4 and o[4]: door_frame(self, side, o)
            if self.trim: self._skirting(side, a0, a1, ops)

    def _skirting(self, side, a0, a1, ops):
        # base trim on the inside face; breaks at doorways that reach the floor
        for s0, s1 in _gaps(a0, a1, [o for o in ops], ymax=self.y0 + 0.15):
            if s1 - s0 < 0.05: continue
            b, n, y = self.b, self.n, self.y0
            if side == "n": b.box(n, "Trim", "metal_dark", s0, s1, y, y + 0.28, self.z0, self.z0 + 0.06)
            elif side == "s": b.box(n, "Trim", "metal_dark", s0, s1, y, y + 0.28, self.z1 - 0.06, self.z1)
            elif side == "w": b.box(n, "Trim", "metal_dark", self.x0, self.x0 + 0.06, y, y + 0.28, s0, s1)
            else: b.box(n, "Trim", "metal_dark", self.x1 - 0.06, self.x1, y, y + 0.28, s0, s1)

    def ribs(self, sides, spacing, mat="metal_painted", w=0.35, d=0.18, skip_ops=True):
        """Vertical structural ribs along the inside of walls, centred in each bay, skipping doorways."""
        top = self.y0 + self.h
        for side in sides:
            ops = self.walls.get(side, [])
            a0, a1 = (self.x0, self.x1) if side in "ns" else (self.z0, self.z1)
            k = max(1, int((a1 - a0) / spacing))
            for i in range(k + 1):
                c = a0 + (a1 - a0) * i / k
                lo, hi = max(a0, c - w / 2), min(a1, c + w / 2)
                if hi - lo < 0.05 or any(o[0] - 0.2 < hi and lo < o[1] + 0.2 and o[2] <= self.y0 + 0.1 for o in ops): continue
                b, n = self.b, self.n
                if side == "n": b.box(n, "Ribs", mat, lo, hi, self.y0, top, self.z0, self.z0 + d)
                elif side == "s": b.box(n, "Ribs", mat, lo, hi, self.y0, top, self.z1 - d, self.z1)
                elif side == "w": b.box(n, "Ribs", mat, self.x0, self.x0 + d, self.y0, top, lo, hi)
                else: b.box(n, "Ribs", mat, self.x1 - d, self.x1, self.y0, top, lo, hi)

    def lights(self, nx, nz, y=None, size=(1.4, 0.35), dead=()):
        """Ceiling light panel in a dark housing, on an nx-by-nz grid centred in the room."""
        y = (self.y0 + self.h) if y is None else y
        for i in range(nx):
            for j in range(nz):
                cx = self.x0 + (self.x1 - self.x0) * (i + 0.5) / nx
                cz = self.z0 + (self.z1 - self.z0) * (j + 0.5) / nz
                self.b.box(self.n, "LightHousing", "metal_dark", cx - size[0] / 2 - 0.08, cx + size[0] / 2 + 0.08, y - 0.1, y,
                           cz - size[1] / 2 - 0.08, cz + size[1] / 2 + 0.08)
                part, mat = ("DeadLights", "metal_dark") if (i, j) in dead else ("Lights", "light_panel")
                self.b.box(self.n, part, mat, cx - size[0] / 2, cx + size[0] / 2, y - 0.14, y - 0.1,
                           cz - size[1] / 2, cz + size[1] / 2)

def door_frame(room, side, o, w=0.12, out=0.08):
    """Metal frame around an opening (a0, a1, y0, y1), standing proud of both wall faces."""
    b, n = room.b, room.n
    a0, a1, y0, y1 = o[:4]
    y0 = max(y0, room.y0)
    # slab sits outward: n/w slabs span [plane-T, plane], s/e span [plane, plane+T]
    def piece2(p0, p1, q0, q1):
        if side == "n": b.box(n, "Frames", "metal_dark", p0, p1, q0, q1, room.z0 - T - out, room.z0 + out, True)
        elif side == "s": b.box(n, "Frames", "metal_dark", p0, p1, q0, q1, room.z1 - out, room.z1 + T + out, True)
        elif side == "w": b.box(n, "Frames", "metal_dark", room.x0 - T - out, room.x0 + out, q0, q1, p0, p1, True)
        else: b.box(n, "Frames", "metal_dark", room.x1 - out, room.x1 + T + out, q0, q1, p0, p1, True)
    piece2(a0 - w, a0, y0, y1 + w)
    piece2(a1, a1 + w, y0, y1 + w)
    piece2(a0, a1, y1, y1 + w)

def pillar(b, group, cx, cz, size, y0, y1, mat="concrete", col=True):
    s = size / 2
    b.box(group, "Pillars", mat, cx - s, cx + s, y0, y1, cz - s, cz + s, col)
    b.box(group, "PillarBase", "metal_dark", cx - s - 0.06, cx + s + 0.06, y0, y0 + 0.4, cz - s - 0.06, cz + s + 0.06)
    b.box(group, "PillarBase", "metal_dark", cx - s - 0.06, cx + s + 0.06, y1 - 0.4, y1, cz - s - 0.06, cz + s + 0.06)

def pipe(b, group, axis, c0, c1, y, o, r=0.15, mat="metal_painted"):
    """Octagonal pipe along axis 'x' or 'z' from c0 to c1 at height y and offset o on the other axis."""
    k = r * 0.4142 / 1.0
    for (u0, u1, v0, v1) in ((-r, r, -k, k), (-k, k, -r, r)):  # two crossed boxes approximate an octagon
        if axis == "z": b.box(group, "Pipes", mat, o + u0, o + u1, y + v0, y + v1, c0, c1)
        else: b.box(group, "Pipes", mat, c0, c1, y + v0, y + v1, o + u0, o + u1)

def deck(b, group, x0, x1, z0, z1, ytop, thick=0.2, mat="grate"):
    b.box(group, "Deck", mat, x0, x1, ytop - thick, ytop, z0, z1, True)
    if x1 - x0 > 0.5 and z1 - z0 > 0.5:  # edge beams under the deck
        b.box(group, "DeckBeams", "metal_dark", x0, x1, ytop - thick - 0.25, ytop - thick, z0, z0 + 0.12)
        b.box(group, "DeckBeams", "metal_dark", x0, x1, ytop - thick - 0.25, ytop - thick, z1 - 0.12, z1)

def ledge(b, group, x0, x1, z0, z1, ytop, thick=0.3):
    b.box(group, "Ledges", "metal_painted", x0, x1, ytop - thick, ytop, z0, z1, True)
    b.box(group, "LedgeEdge", "light_panel", x0, x1, ytop - 0.02, ytop + 0.005, z0, z0 + 0.06)  # lit leading edge
    cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
    b.box(group, "LedgePosts", "metal_dark", cx - 0.2, cx + 0.2, -25, ytop - thick, cz - 0.2, cz + 0.2)

def rail(b, group, axis, c0, c1, o, ytop, h=1.1, mat="metal_dark"):
    """Handrail: posts every ~2 m, top and mid bar. Collides (layer 1) so nobody walks off by accident."""
    k = max(1, round((c1 - c0) / 2.0))
    for i in range(k + 1):
        c = c0 + (c1 - c0) * i / k
        p = (c - 0.04, c + 0.04)
        if axis == "z": b.box(group, "Rails", mat, o - 0.04, o + 0.04, ytop, ytop + h, p[0], p[1])
        else: b.box(group, "Rails", mat, p[0], p[1], ytop, ytop + h, o - 0.04, o + 0.04)
    for (y0, y1) in ((h - 0.06, h), (h * 0.5 - 0.03, h * 0.5 + 0.03)):
        if axis == "z": b.box(group, "Rails", mat, o - 0.04, o + 0.04, ytop + y0, ytop + y1, c0, c1)
        else: b.box(group, "Rails", mat, c0, c1, ytop + y0, ytop + y1, o - 0.04, o + 0.04)
    # collision: one thin full-height barrier
    if axis == "z": b.box(group, "RailCol", "metal_dark", o - 0.04, o + 0.04, ytop, ytop + h, c0, c1, True, vis=False)
    else: b.box(group, "RailCol", "metal_dark", c0, c1, ytop, ytop + h, o - 0.04, o + 0.04, True, vis=False)

def stairs(b, group, x0, x1, zs, ze, rise_total, steps, mat="metal_dark", tread="grate"):
    """Stairs from z=zs (y 0) to z=ze (y rise_total), ze < zs. Visual steps + a smooth ramp for collision."""
    run, rise = (zs - ze) / steps, rise_total / steps
    for k in range(steps):
        za, zb = zs - (k + 1) * run, zs - k * run
        b.box(group, "Steps", tread, x0 + 0.1, x1 - 0.1, 0.0, (k + 1) * rise, za, zb)
    for x in ((x0, x0 + 0.1), (x1 - 0.1, x1)):  # stringers
        b.box(group, "Stringers", mat, x[0], x[1], -0.3, rise_total, ze, zs, yt0=rise_total, yt1=0.0)
    # collision ramp along the nosing line, then flat to ze
    z_nose = zs - (steps - 1) * run
    b.box(group, "StairCol", mat, x0, x1, -0.3, rise, z_nose, zs, True, vis=False, yt0=rise_total, yt1=rise)
    b.box(group, "StairCol", mat, x0, x1, -0.3, rise_total, ze, z_nose, True, vis=False)

def partition(b, group, axis, pos, a0, a1, gaps, h, y0=0.0, mat="wall_panel", t=0.2, gap_h=2.2):
    """Interior wall at axis ('x' = plane x=pos running along z, 'z' = plane z=pos running along x) with door gaps (g0, g1)."""
    cuts = sorted(gaps)
    segs, cur = [], a0
    for g0, g1 in cuts:
        segs.append((cur, g0)); cur = g1
    segs.append((cur, a1))
    def bx(p0, p1, q0, q1):
        if axis == "x": b.box(group, "Partitions", mat, pos - t / 2, pos + t / 2, q0, q1, p0, p1, True)
        else: b.box(group, "Partitions", mat, p0, p1, q0, q1, pos - t / 2, pos + t / 2, True)
    for s0, s1 in segs: bx(s0, s1, y0, y0 + h)
    for g0, g1 in cuts: bx(g0, g1, y0 + gap_h, y0 + h)
