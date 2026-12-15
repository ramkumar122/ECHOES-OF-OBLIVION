"""numpy texture helpers (run inside Blender's python). All deterministic (seeded)."""
import bpy, numpy as np

def load(path, size=None):
    im = bpy.data.images.load(path, check_existing=False)
    if size and tuple(im.size) != (size, size): im.scale(size, size)
    w, h = im.size
    a = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(a)
    bpy.data.images.remove(im)
    return a.reshape(h, w, 4)  # row 0 = bottom (Blender)

def save(a, path):
    h, w = a.shape[:2]
    im = bpy.data.images.new("tmp_save", w, h, alpha=True)
    im.pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel())
    im.filepath_raw = path; im.file_format = 'PNG'; im.save(); bpy.data.images.remove(im)

def noise(n, seed, octaves=((8, .5), (32, .3), (128, .2))):
    """tileable-ish value noise in [0,1], summed octaves (cell counts, weights)."""
    r = np.random.default_rng(seed); out = np.zeros((n, n), np.float32)
    for cells, wgt in octaves:
        g = r.random((cells + 1, cells + 1)).astype(np.float32)
        t = np.linspace(0, cells, n, endpoint=False); i = t.astype(int); f = t - i; f = f * f * (3 - 2 * f)
        a = g[i][:, i]; b = g[i][:, i + 1]; c = g[i + 1][:, i]; d = g[i + 1][:, i + 1]
        fx = f[None, :]; fy = f[:, None]
        out += wgt * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
    return out

def height_to_normal(h, strength):
    gx = np.roll(h, -1, 1) - np.roll(h, 1, 1); gy = np.roll(h, -1, 0) - np.roll(h, 1, 0)
    n = np.stack([-gx * strength, -gy * strength, np.ones_like(h)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    out = np.ones(h.shape + (4,), np.float32); out[..., :3] = n * .5 + .5
    return out

def skin_normal(n, seed):
    """pore + fine wrinkle normal map (OpenGL convention, +Y up)."""
    pores = noise(n, seed, ((256, .5), (512, .5)))
    pores = np.where(pores < .32, pores * 0.2, pores)  # sharpen pores into pits
    fine = noise(n, seed + 1, ((16, .6), (64, .4)))
    return height_to_normal(pores * .6 + fine * .4, 5.0)

def raster_faces(img, me, uv_layer, face_idx, weight_fn, color, seed=0, solid=False):
    """Blend `color` into img over the UV triangles of faces; weight_fn(vertex_index_list)->per-vertex weights (0..1)."""
    h, w = img.shape[:2]; r = np.random.default_rng(seed)
    mask = np.zeros((h, w), np.float32)
    for fi in face_idx:
        p = me.polygons[fi]; lo = list(p.loop_indices)
        for k in range(1, len(lo) - 1):
            ls = [lo[0], lo[k], lo[k + 1]]
            uv = np.array([[uv_layer.data[l].uv[0] * w, uv_layer.data[l].uv[1] * h] for l in ls])
            wt = np.array([weight_fn(me.loops[l].vertex_index) for l in ls])
            x0, x1 = int(max(uv[:, 0].min(), 0)), int(min(uv[:, 0].max() + 1, w - 1)); y0, y1 = int(max(uv[:, 1].min(), 0)), int(min(uv[:, 1].max() + 1, h - 1))
            if x1 <= x0 or y1 <= y0: continue
            xs, ys = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5)
            d = (uv[1, 1] - uv[2, 1]) * (uv[0, 0] - uv[2, 0]) + (uv[2, 0] - uv[1, 0]) * (uv[0, 1] - uv[2, 1])
            if abs(d) < 1e-9: continue
            l0 = ((uv[1, 1] - uv[2, 1]) * (xs - uv[2, 0]) + (uv[2, 0] - uv[1, 0]) * (ys - uv[2, 1])) / d
            l1 = ((uv[2, 1] - uv[0, 1]) * (xs - uv[2, 0]) + (uv[0, 0] - uv[2, 0]) * (ys - uv[2, 1])) / d
            l2 = 1 - l0 - l1; ins = (l0 >= -.02) & (l1 >= -.02) & (l2 >= -.02)
            val = np.clip(l0 * wt[0] + l1 * wt[1] + l2 * wt[2], 0, 1)
            sub = mask[y0:y1 + 1, x0:x1 + 1]; sub[ins] = np.maximum(sub[ins], val[ins])
    grain = (r.random((h, w)) > .45).astype(np.float32)  # 1px hair dots
    a = mask * color[3] if solid else mask * (.22 + .45 * grain) * color[3]
    img[..., :3] = img[..., :3] * (1 - a[..., None]) + np.array(color[:3], np.float32) * a[..., None]
    return img

def close(m, r):
    """binary morphological closing (dilate r px then erode r px) with array rolls."""
    for _ in range(r): m = m | np.roll(m, 1, 0) | np.roll(m, -1, 0) | np.roll(m, 1, 1) | np.roll(m, -1, 1)
    for _ in range(r): m = m & np.roll(m, 1, 0) & np.roll(m, -1, 0) & np.roll(m, 1, 1) & np.roll(m, -1, 1)
    return m
