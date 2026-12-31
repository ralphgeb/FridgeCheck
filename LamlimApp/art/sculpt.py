"""Sculpted items: shapes built from soft 3D blobs that melt into each other (signed distance fields),
lit pixel by pixel like a painting, with an ink outline. Seen from the same angle as the rooms.

A scene is a function f(p) -> (distance, material) over arrays of points p (N x 3, centimetres, z up)."""
import numpy as np
from PIL import Image, ImageFilter

V = -np.array([1.0, 1.0, 1.0]) / np.sqrt(3)          # looking down into the room
RIGHT = np.array([1.0, -1.0, 0.0]) / np.sqrt(2)
UP = np.cross(RIGHT, V) * -1
UP /= np.linalg.norm(UP)
LIGHT = np.array([-0.35, 0.55, 0.76]); LIGHT /= np.linalg.norm(LIGHT)   # from the upper left


# ---------- shapes ----------
def length(v): return np.sqrt((v * v).sum(-1))

def sphere(p, c, r): return length(p - c) - r

def ellipsoid(p, c, r):
    q = (p - c) / r
    k0 = length(q); k1 = length(q / r)
    return k0 * (k0 - 1.0) / np.maximum(k1, 1e-6)

def capsule(p, a, b, r):
    pa, ba = p - a, b - a
    h = np.clip((pa * ba).sum(-1) / (ba * ba).sum(), 0, 1)
    return length(pa - ba * h[:, None]) - r

def box(p, c, b, r=0.0):
    q = np.abs(p - c) - (b - r)
    return length(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - r

def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


class Scene:
    """Collects shapes with their materials; blended shapes keep the material of whichever is nearer."""
    def __init__(self, p):
        self.p = p
        self.d = np.full(len(p), 1e3)
        self.m = np.zeros(len(p), int)

    def add(self, d, m, k=0.0):
        nearer = d < self.d
        self.d = smin(self.d, d, k) if k > 0 else np.minimum(self.d, d)
        self.m = np.where(nearer, m, self.m)

    def cut(self, d, k=0.0):
        self.d = -smin(-self.d, -d, k) if k > 0 else np.maximum(self.d, d)


# ---------- the painting ----------
def render(scene_fn, mats, size_cm=30, px=520, center=(0, 0, 6), outline=2.2, tex=None):
    """mats: {id: (colour hex, shininess 0..1)}. Returns a trimmed RGBA image."""
    span = size_cm
    u = (np.arange(px) / px - 0.5) * span
    U, W = np.meshgrid(u, -u)
    origin = np.array(center) - V * 60 + U.reshape(-1, 1) * RIGHT + W.reshape(-1, 1) * UP
    t = np.zeros(px * px); hit = np.zeros(px * px, bool); alive = np.ones(px * px, bool)
    for _ in range(160):
        idx = np.where(alive)[0]
        if len(idx) == 0: break
        p = origin[idx] + V * t[idx, None]
        d, _ = scene_fn(p)
        t[idx] += d * 0.8
        h = d < 0.01
        hit[idx[h]] = True
        alive[idx[h | (t[idx] > 140)]] = False
    P = origin + V * t[:, None]
    d, m = scene_fn(P)
    e = 0.02
    n = np.stack([scene_fn(P + np.array(o))[0] - scene_fn(P - np.array(o))[0] for o in ([e, 0, 0], [0, e, 0], [0, 0, e])], -1)
    n /= np.maximum(length(n)[:, None], 1e-6)
    # soft light that wraps round, a cool shadow side, a rim of light, and a glint on shiny things
    ndl = (n @ LIGHT)
    wrap = np.clip((ndl + 0.45) / 1.45, 0, 1)
    tone = np.clip(wrap, 0, 1) ** 0.9
    # ambient occlusion: how buried the point is
    ao = np.ones(len(P))
    for k, step in enumerate((0.4, 0.9, 1.6)):
        dd, _ = scene_fn(P + n * step)
        ao -= (step - np.clip(dd, 0, step)) / step * (0.22 / (k + 1))
    ao = np.clip(ao, 0.35, 1)
    rim = np.clip(1 - np.abs(n @ (-V)), 0, 1) ** 3
    h = LIGHT - V; h /= length(h)
    spec_raw = np.clip(n @ h, 0, 1)
    col = np.zeros((len(P), 3))
    for mid, (hexc, shine) in mats.items():
        sel = m == mid
        if not sel.any(): continue
        base = np.array([int(hexc[i:i + 2], 16) for i in (1, 3, 5)]) / 255.0
        shadowc = base * np.array([0.62, 0.58, 0.78])              # shadows lean cool and deep
        litc = np.clip(base * 1.08 + 0.04, 0, 1)
        c = shadowc + (litc - shadowc) * tone[sel, None]
        if tex and mid in tex:
            k = tex[mid](P[sel], n[sel])
            c = c * (k if k.ndim == 2 else k[:, None])
        c *= (0.55 + 0.45 * ao[sel])[:, None]
        c += rim[sel, None] * 0.18
        if shine > 0:
            c += (spec_raw[sel] ** (20 + 60 * shine))[:, None] * shine * 0.9
        col[sel] = c
    rgb = np.clip(col, 0, 1).reshape(px, px, 3)
    a = hit.reshape(px, px)
    # ink: where the material changes or the surface jumps in depth, and round the outside
    mm = np.where(a, m.reshape(px, px), -1)
    tt = np.where(a, t.reshape(px, px), 1e3)
    edge = np.zeros_like(a)
    for dy, dx in ((1, 0), (0, 1), (1, 1), (1, -1)):
        m2 = np.roll(np.roll(mm, dy, 0), dx, 1); t2 = np.roll(np.roll(tt, dy, 0), dx, 1)
        edge |= (m2 != mm) | (np.abs(t2 - tt) > 0.9)
    ink_img = Image.fromarray((edge * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(outline * 0.35))
    ink = np.asarray(ink_img) / 255.0
    inkc = rgb * 0.32 + np.array([0.23, 0.14, 0.09]) * 0.45
    out = rgb * (1 - ink[..., None] * 0.95) + inkc * ink[..., None] * 0.95
    alpha = np.maximum(a.astype(float), ink * (np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(5))) > 0))
    im = Image.fromarray(np.dstack([out * 255, alpha * 255]).astype(np.uint8), 'RGBA')
    return im.crop(im.getbbox())


def noise(p, f=1.0, seed=0):
    """Cheap smooth-ish noise from sines."""
    r = np.random.default_rng(seed)
    out = np.zeros(len(p))
    for _ in range(6):
        k = r.normal(size=3) * f
        out += np.sin(p @ k + r.uniform(0, 6.28))
    return out / 6
