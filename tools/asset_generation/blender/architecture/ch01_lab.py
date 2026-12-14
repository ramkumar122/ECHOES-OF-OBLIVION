"""blender -b -P ch01_lab.py -> assets/environments/ch01/architecture/ch01_lab_arch.glb (footprints: TASKS.md Phase 3)."""
import os, sys
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d, os.path.join(_d, "..")]
import common, kit
from kit import Room, door_frame, partition, pipe, T
common.reset()
b = common.Builder()
D3 = lambda a=-1.5, c=1.5: [(a, c, 0, 3, True)]

ward = Room(b, "Ward", -8, 8, -8, 8, 4, walls={"n": D3(), "s": [], "e": [], "w": []})
ward.build(); ward.ribs("sew", 4.0); ward.lights(3, 3, dead={(0, 2)})
for x in (-6.5, 6.5): pipe(b, "Ward", "z", -8, 8, 3.7, x)

cor = Room(b, "Corridor", -2, 2, -28, -8, 3.5, walls={"e": [(-19, -17, 0.2, 1.1)], "w": [(-24.5, -22.5, 0, 2.5, True)]})
cor.build(); cor.lights(1, 4, dead={(0, 1)})
# crawlway duct: ceiling drops to 1.2 m clearance for z -16..-20
b.box("Corridor", "Duct", "metal_dark", -2, 2, 1.2, 3.5, -20, -16, True)
b.box("Corridor", "DuctLip", "metal_painted", -2, 2, 1.1, 1.3, -16.0, -15.9)
b.box("Corridor", "DuctLip", "metal_painted", -2, 2, 1.1, 1.3, -20.0, -19.9)
# grille in the east wall (collision on the grille)
b.box("Corridor", "Grille", "grate", 1.9, 2.05, 0.2, 1.1, -19, -17, True)
pipe(b, "Corridor", "z", -28, -20, 3.2, -1.5); pipe(b, "Corridor", "z", -16, -8, 3.2, 1.5)

bay = Room(b, "GrilleBay", 3, 8, -21, -15, 3.5, floor="floor_tile", walls={"w": [(-19, -17, 0.2, 1.1)], "n": [], "s": [], "e": []},
           thick={"w": 1.0}, trim=False)
bay.build(); bay.lights(1, 1)
b.box("GrilleBay", "Vent", "metal_dark", 7.2, 7.8, 0.0, 1.8, -19.5, -16.5)

wing = Room(b, "RecordsWing", -16, -3, -27, -19, 3.5, walls={"e": [(-24.5, -22.5, 0, 2.5, True)], "n": [], "s": [], "w": []},
            thick={"e": 1.0})
wing.build(); wing.lights(4, 2, dead={(1, 0), (3, 1)})
partition(b, "RecordsWing", "x", -10, -27, -19, [(-21.6, -20.4)], 3.5)
partition(b, "RecordsWing", "z", -23, -16, -10, [(-13.6, -12.4)], 3.5)

hall = Room(b, "Hall", -10, 10, -60, -28, 6, walls={"s": D3(), "n": D3(), "e": [], "w": []})
hall.build(); hall.ribs("ew", 5.0); hall.lights(2, 4, y=5.9, size=(1.8, 0.4), dead={(0, 1), (1, 2)})
for x in (-9.0, -6.0, 6.0, 9.0): pipe(b, "Hall", "z", -60, -28, 5.5, x, r=0.2)
for z in (-34, -44, -54): b.box("Hall", "Beams", "metal_dark", -10, 10, 5.4, 5.8, z - 0.2, z + 0.2)

th = Room(b, "Theatre", -5, 5, -70, -60, 4, walls={"n": D3(), "e": [], "w": []})
th.build(); th.ribs("ew", 3.5); th.lights(1, 2)
for r in (1.8, 3.2):  # lit inlay ring on the floor for the mapping chair
    for (x0, x1, z0, z1) in ((-r, r, -65 - r, -65 - r + 0.08), (-r, r, -65 + r - 0.08, -65 + r), (-r, -r + 0.08, -65 - r, -65 + r), (r - 0.08, r, -65 - r, -65 + r)):
        b.box("Theatre", "Inlay", "light_panel", x0, x1, 0.0, 0.02, z0, z1)

ante = Room(b, "VaultAnte", -3, 3, -78, -70, 3.5, walls={"n": D3(), "e": [], "w": []})
ante.build(); ante.ribs("ew", 3.0); ante.lights(1, 2, dead={(0, 1)})

land = Room(b, "Landing", -1.5, 1.5, -84, -78, 3, walls={"n": [], "e": [], "w": []})
land.build(); land.lights(1, 1)

b.emit()
common.export(common.main_path("assets/environments/ch01/architecture/ch01_lab_arch.glb"))
