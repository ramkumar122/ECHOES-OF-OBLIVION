"""Shared Blender helpers. Run scripts as: blender -b -P <script>.py  (deterministic: no randomness, no timestamps).

Geometry is authored in Godot coordinates (x right, y up, -z forward, metres) and converted to Blender Z-up on
creation, so the glTF exporter (+Y up) hands Godot the same numbers back.
"""
import bpy, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", ".."))

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def to_blender(p):  # Godot (x, y, z) -> Blender (x, -z, y)
    return (p[0], -p[2], p[1])

_mats = {}
def material(name):
    if name not in _mats:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        _mats[name] = m
    return _mats[name]

def _box_uv(p, n):  # world-metre box projection; the .tres uv1_scale sets texel density
    if abs(n[0]) > 0.5: return (p[2], p[1])
    if abs(n[1]) > 0.5: return (p[0], p[2])
    return (p[0], p[1])

_FACES = [((0, 3, 2, 1), (0, 0, -1)), ((4, 5, 6, 7), (0, 0, 1)), ((0, 4, 7, 3), (-1, 0, 0)),
          ((1, 2, 6, 5), (1, 0, 0)), ((0, 1, 5, 4), (0, -1, 0)), ((3, 7, 6, 2), (0, 1, 0))]

class Builder:
    """Collects boxes per (group, part); emit() creates one Empty per group, one mesh per part, one -col mesh per group."""
    def __init__(self):
        self.vis = {}   # (group, part) -> (mat, [quads of (pos, uv)])
        self.col = {}   # group -> [quads]
        self.groups = []

    def box(self, group, part, mat, x0, x1, y0, y1, z0, z1, col=False, vis=True, yt0=None, yt1=None):
        """Axis-aligned box; yt0/yt1 override the top height at the z0 / z1 end (ramps)."""
        assert x1 > x0 and z1 > z0 and y1 > y0, (group, part, (x0, x1, y0, y1, z0, z1))
        t0, t1 = (y1 if yt0 is None else yt0), (y1 if yt1 is None else yt1)
        v = [(x0, y0, z0), (x1, y0, z0), (x1, t0, z0), (x0, t0, z0), (x0, y0, z1), (x1, y0, z1), (x1, t1, z1), (x0, t1, z1)]
        quads = [([v[i] for i in f], n) for f, n in _FACES]
        if group not in self.groups: self.groups.append(group)
        if vis:
            e = self.vis.setdefault((group, part), [mat, []])
            assert e[0] == mat, f"{group}_{part}: two materials {e[0]} / {mat}"
            e[1] += quads
        if col: self.col.setdefault(group, []).extend(quads)

    def _mesh(self, name, quads, uv=True):
        verts, faces, uvs = [], [], []
        for pts, n in quads:
            base = len(verts)
            verts += [to_blender(p) for p in pts]
            faces.append((base, base + 1, base + 2, base + 3))
            uvs += [_box_uv(p, n) for p in pts]
        me = bpy.data.meshes.new(name)
        me.from_pydata(verts, [], faces)
        me.update()
        layer = me.uv_layers.new(name="UVMap")
        for i, c in enumerate(uvs): layer.data[i].uv = c
        return me

    def emit(self):
        for g in self.groups:
            root = bpy.data.objects.new(g, None)
            bpy.context.scene.collection.objects.link(root)
            for (gg, part), (mat, quads) in sorted(self.vis.items()):
                if gg != g: continue
                ob = bpy.data.objects.new(f"{g}_{part}", self._mesh(f"{g}_{part}", quads))
                ob.data.materials.append(material(mat))
                ob.parent = root
                bpy.context.scene.collection.objects.link(ob)
            if g in self.col:
                ob = bpy.data.objects.new(f"{g}-col", self._mesh(f"{g}-col", self.col[g]))
                ob.parent = root
                bpy.context.scene.collection.objects.link(ob)

def check_uvs():
    for ob in bpy.data.objects:
        if ob.type == "MESH":
            assert ob.data.uv_layers and len(ob.data.polygons) > 0, f"{ob.name} has no UVs"

def export(path):
    check_uvs()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=True,
                              export_materials="EXPORT", export_image_format="NONE", export_cameras=False,
                              export_lights=False, export_extras=False, export_texcoords=True, export_normals=True)
    print("EXPORTED", path)

def main_path(*parts):
    return os.path.join(ROOT, *parts)
