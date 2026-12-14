"""blender -b -P ch01_surface.py -> assets/environments/ch01/architecture/ch01_surface_arch.glb (footprints: TASKS.md Phase 3)."""
import os, sys
_d = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [_d, os.path.join(_d, "..")]
import common, kit
from kit import Room, door_frame, partition, pipe, pillar, deck, rail, stairs, T
common.reset()
b = common.Builder()
D = lambda a, c, y1=3.0, y0=0: [(a, c, y0, y1, True)]

H = "Hangar"
alc = Room(b, "LiftAlcove", -2, 2, -2, 2, 3.5, floor="concrete", wall="concrete", ceil="metal_dark", walls={"s": [], "e": [], "w": []})
alc.build(); alc.lights(1, 1)

hang = Room(b, H, -16, 16, -36, -2, 10, floor="concrete_wet", wall="concrete", ceil="metal_dark",
            walls={"s": [(-2, 2, 0, 3.5, True)], "n": [(-3, 3, 0, 6, True)], "e": [], "w": []})
hang.build()
hang.ribs("ew", 6.0, mat="metal_dark", w=0.7, d=0.4)
for x in (-8, 8):
    for z in (-12, -26): pillar(b, H, x, z, 1.5, 0, 10)
for z in range(-6, -36, -6):  # roof trusses, work lights
    b.box(H, "Trusses", "metal_dark", -16, 16, 9.2, 9.7, z - 0.3, z + 0.3)
    for x in (-10, 0, 10): b.box(H, "Lights", "light_panel", x - 1.0, x + 1.0, 8.6, 8.7, z - 0.2, z + 0.2)
for z in (-12, -26): pipe(b, H, "x", -16, 16, 8.0, z, r=0.3)
for x in (-12, 12): pipe(b, H, "z", -36, -2, 8.8, x, r=0.25)
# painted floor lanes (raised 2 cm so they never z-fight) and gate hazard bars
for x in (-4, 4): b.box(H, "Lanes", "light_panel", x - 0.08, x + 0.08, 0.0, 0.02, -34, -4)
for x0 in range(-3, 3):
    b.box(H, "Hazard", "metal_painted", x0 + 0.1, x0 + 0.9, 0.0, 0.02, -35.2, -34.4)
b.box(H, "GateHousing", "metal_dark", -3.6, 3.6, 6.0, 6.6, -36.4, -35.7)  # lintel over the 6x6 opening

ter = Room(b, "Terrace", -12, 12, -56, -36, 1.1, floor="concrete_wet", wall="concrete", ceil="concrete", ceiling=False,
           walls={"n": [], "e": [], "w": []}, trim=False)
ter.build()
for x in (-12, 12): b.box("Terrace", "ParapetCap", "metal_dark", x - 0.3 if x < 0 else x - 0.1, x + 0.1 if x < 0 else x + 0.3, 1.1, 1.2, -56.3, -36)
b.box("Terrace", "ParapetCap", "metal_dark", -12.3, 12.3, 1.1, 1.2, -56.3, -56.0)

b.emit()
common.export(common.main_path("assets/environments/ch01/architecture/ch01_surface_arch.glb"))
