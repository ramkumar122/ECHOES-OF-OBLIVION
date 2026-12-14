"""blender -b -P ch01_gallery.py -> assets/environments/ch01/architecture/ch01_gallery_arch.glb (footprints: TASKS.md Phase 3)."""
import os, sys
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d, os.path.join(_d, "..")]
import common, kit
from kit import Room, door_frame, partition, pipe, pillar, deck, rail, stairs, T
common.reset()
b = common.Builder()
D = lambda a, c, y1=3.0, y0=0: [(a, c, y0, y1, True)]

G = "Gallery"
land = Room(b, "EntryLanding", -2, 2, -4, 2, 3, floor="concrete", wall="metal_painted", ceil="metal_dark", walls={"s": [], "e": [], "w": []})
land.build(); land.lights(1, 1)

gal = Room(b, G, -18, 18, -44, -4, 12, floor="concrete", wall="metal_painted", ceil="metal_dark",
           walls={"s": D(-1.5, 1.5), "n": D(-1.5, 1.5, 3.0), "w": [], "e": [(-24.2, -23, 0, 2.2, True)]}, trim=True)
gal.build()
gal.ribs("ew", 6.0, mat="metal_dark", w=0.6, d=0.35)
for z in range(-8, -44, -6):  # roof trusses and hanging work lights
    b.box(G, "Trusses", "metal_dark", -18, 18, 11.2, 11.7, z - 0.25, z + 0.25)
    for x in (-9, 0, 9): b.box(G, "Lights", "light_panel", x - 0.8, x + 0.8, 10.6, 10.7, z - 0.2, z + 0.2)
for x in (-12, -6, 6, 12): pipe(b, G, "z", -44, -4, 10.5, x, r=0.3)
pipe(b, G, "x", -18, 18, 7.0, -40.5, r=0.25); pipe(b, G, "x", -18, 18, 8.4, -40.5, r=0.2)
# floor safety lanes
for x in (-1.5, 1.5): b.box(G, "Lanes", "light_panel", x - 0.06, x + 0.06, 0.0, 0.02, -43.5, -4.5)

# catwalks (deck top y 4.5) on west + east walls, cross catwalk, 2.5 m gap in the east one
Y = 4.5
deck(b, G, -18, -16, -42, -6, Y)
deck(b, G, 16, 18, -42, -22.5, Y); deck(b, G, 16, 18, -20, -6, Y)
deck(b, G, -16, 16, -31, -29, Y)
deck(b, G, -16, -13.5, -16, -14, Y)  # stair landing joins the west catwalk
# rails on the inner edges and outer-edge-free walls; breaks at the cross catwalk, stair landing and the gap
rail(b, G, "z", -42, -31, -16, Y); rail(b, G, "z", -29, -16, -16, Y); rail(b, G, "z", -14, -6, -16, Y)
rail(b, G, "z", -42, -31, 16, Y); rail(b, G, "z", -29, -22.5, 16, Y); rail(b, G, "z", -20, -6, 16, Y)
rail(b, G, "x", -16, 16, -31, Y); rail(b, G, "x", -16, 16, -29, Y)
rail(b, G, "x", -16, -13.5, -16, Y)
# supports under catwalks
for z in (-40, -34, -24, -12, -8):
    b.box(G, "Supports", "metal_dark", -17.2, -16.8, 0, Y - 0.45, z - 0.2, z + 0.2)
for z in (-40, -34, -10, -8): b.box(G, "Supports", "metal_dark", 16.8, 17.2, 0, Y - 0.45, z - 0.2, z + 0.2)
b.box(G, "Supports", "metal_dark", 16.8, 17.2, 0, Y - 0.45, -27.2, -26.8)
for x in (-8, 0, 8): b.box(G, "Supports", "metal_dark", x - 0.2, x + 0.2, 0, Y - 0.45, -30.2, -29.8)
# stairs: 2 m wide from (x -14.5, z -6, y 0) to (x -14.5, z -14, y 4.5)
stairs(b, G, -15.5, -13.5, -6, -14, Y, 18)

# brenn's office
off = Room(b, "BrennOffice", 18, 24, -28, -20, 3, floor="floor_tile", wall="metal_painted", walls={"n": [], "s": [], "e": []})
off.build(); off.lights(1, 1)
b.box("BrennOffice", "Window", "metal_dark", 23.9, 24.0, 1.0, 2.2, -27.0, -21.0)

# service passage with ribs at the blast-door stations
pas = Room(b, "ServicePassage", -1.5, 1.5, -70, -44, 3.5, floor="concrete", wall="metal_painted", walls={"e": [], "w": []})
pas.build(); pas.lights(1, 6, dead={(0, 3)})
for z in (-50, -58, -66):
    b.box("ServicePassage", "DoorFrames", "metal_dark", -1.6, -1.4, 0, 3.5, z - 0.35, z + 0.35)
    b.box("ServicePassage", "DoorFrames", "metal_dark", 1.4, 1.6, 0, 3.5, z - 0.35, z + 0.35)

# lift shaft room: pit floor y -25, shaft walls up to the roof at y 30, floor only for z -72..-70, three ledges
S = "LiftShaft"
sh = Room(b, S, -5, 5, -80, -70, 55, floor="concrete", wall="concrete", ceil="metal_dark", y0=-25,
          walls={"s": [(-1.5, 1.5, 0, 3.5, True)], "n": [], "e": [], "w": []}, trim=False)
sh.build()
b.box(S, "UpperFloor", "concrete", -5, 5, -0.3, 0, -72, -70, True)
sh.ribs("ewn", 5.0, mat="metal_dark", w=0.4, d=0.2)
for x in (-4.9, 4.9):  # guide rails the lift cage rides on
    b.box(S, "GuideRails", "metal_painted", x - 0.1, x + 0.1, -25, 30, -79, -78)
    b.box(S, "GuideRails", "metal_painted", x - 0.1, x + 0.1, -25, 30, -75, -74)
for (x0, x1, z0, z1, y) in ((-4.5, -2.5, -75.2, -73.2, 0.8), (-1.3, 0.7, -76.5, -74.5, 1.6), (1.9, 3.9, -78.2, -76.2, 2.4)):
    kit.ledge(b, S, x0, x1, z0, z1, y)

b.emit()
common.export(common.main_path("assets/environments/ch01/architecture/ch01_gallery_arch.glb"))
