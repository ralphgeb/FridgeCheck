import sys; sys.path.insert(0, __import__('os').path.dirname(__file__))
import numpy as np
from sculpt import *
from PIL import Image

def local(p):   # turned 45 degrees so the thing faces the viewer
    a = (p[:, 0] + p[:, 1]) / np.sqrt(2); b = (p[:, 0] - p[:, 1]) / np.sqrt(2)
    return np.stack([b, a, p[:, 2]], -1)

def chick(p):
    q = local(p); S = Scene(q)
    S.add(ellipsoid(q, np.array([0, 0, 6.8]), np.array([7.0, 6.6, 6.9])), 1)
    for x, z, r in ((-1.2, 13.4, 1.4), (0.4, 14.0, 1.6), (1.8, 13.3, 1.2)):
        S.add(ellipsoid(q, np.array([x, -0.6, z]), np.array([r * 0.8, r * 0.7, r * 1.3])), 1, 0.7)
    for sx in (-1, 1):
        S.add(ellipsoid(q, np.array([sx * 6.2, 0.6, 5.2]), np.array([1.4, 3.0, 2.3])), 2, 0.5)
        S.add(ellipsoid(q, np.array([sx * 2.6, 3.8, 0.7]), np.array([1.7, 2.4, 0.9])), 3, 0.4)
        S.add(sphere(q, np.array([sx * 2.5, 5.55, 9.0]), 0.8), 4)
    S.add(ellipsoid(q, np.array([0, 6.5, 7.9]), np.array([1.4, 1.3, 1.0])), 3, 0.2)
    S.cut(-q[:, 2])
    return S.d, S.m

def chick_tex(P, n):
    q = local(P)
    k = np.ones((len(P), 3))
    # pale belly and pink cheeks
    belly = np.clip(1 - (((q[:, 0]) / 4.6) ** 2 + ((q[:, 2] - 4.5) / 3.6) ** 2), 0, 1) * (q[:, 1] > 2)
    k = k * (1 - belly[:, None] * 0.7) + 0.7 * belly[:, None] * np.array([1.0, 0.97, 0.78])
    for sx in (-1, 1):
        ch = np.clip(1 - ((q[:, 0] - sx * 4.0) ** 2 + (q[:, 2] - 7.7) ** 2) / 1.4, 0, 1) * (q[:, 1] > 3)
        k = k * (1 - ch[:, None]) + ch[:, None] * np.array([1.0, 0.72, 0.72])
    return k * (0.97 + 0.03 * noise(P, 6))[:, None]

def eye_tex(P, n):
    q = local(P)
    k = np.ones(len(P))
    for sx in (-1, 1):
        g = ((q[:, 0] - sx * 2.5 + 0.25) ** 2 + (q[:, 2] - 9.3) ** 2) < 0.07
        k = np.where(g, 12.0, k)
    return k

def apple(p):
    S = Scene(p)
    S.add(ellipsoid(p, np.array([0, 0, 4.4]), np.array([4.7, 4.7, 4.4])), 1)
    S.cut(-sphere(p, np.array([0, 0, 9.6]), 1.9), 1.2)
    S.add(capsule(p, np.array([0, 0, 7.6]), np.array([0.5, 0.3, 10.0]), 0.32), 2, 0.2)
    S.add(ellipsoid(p, np.array([1.9, -0.6, 9.4]), np.array([2.3, 1.0, 0.3])), 3, 0.3)
    S.cut(-p[:, 2])
    return S.d, S.m

def apple_tex(P, n):
    k = np.ones((len(P), 3))
    blush = np.clip((P[:, 2] - 5.5) / 3, 0, 1) * np.clip(0.5 - P[:, 0] * 0.1, 0, 1)
    streak = 0.5 + 0.5 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 14 + noise(P, 1.5) * 2)
    k += (blush * 0.35)[:, None] * np.array([0.1, 1.6, 0.4])
    k *= (0.94 + 0.06 * streak)[:, None]
    return k

rng = np.random.default_rng(3)
RIDGES = [(rng.uniform(-10, 10, 2), rng.uniform(0, np.pi), rng.uniform(1.2, 2.6), rng.uniform(1.4, 2.8)) for _ in range(7)]
def height(x, y):
    h = 0.6 + 3.2 * np.exp(-((x - 2) ** 2 + (y + 1) ** 2) / 70)
    for (c, ang, a, w) in RIDGES:
        d = (x - c[0]) * np.sin(ang) - (y - c[1]) * np.cos(ang)
        along = (x - c[0]) * np.cos(ang) + (y - c[1]) * np.sin(ang)
        h += a * np.exp(-d ** 2 / w ** 2) * np.exp(-along ** 2 / 90)
    return h

def blanket(p):
    x, y, z = p[:, 0], p[:, 1], p[:, 2]
    ang = np.arctan2(y, x)
    R = 1 + 0.12 * np.sin(ang * 3 + 1) + 0.06 * np.sin(ang * 7)
    d2 = (np.sqrt((x / 17) ** 2 + (y / 13) ** 2) - R) * 11
    top = (z - height(x, y)) * 0.55
    S = Scene(p)
    S.add(np.maximum(np.maximum(top, d2), -z), 1)
    return S.d, S.m

def patch_tex(P, n):
    cols = np.array([[1.0, 0.62, 0.72], [1.0, 0.86, 0.45], [0.62, 0.86, 0.72], [0.98, 0.96, 0.92], [0.7, 0.8, 1.0]])
    i = (np.floor(P[:, 0] / 4.2) + 2 * np.floor(P[:, 1] / 4.2)).astype(int) % len(cols)
    k = cols[i]
    fx = np.abs((P[:, 0] / 4.2) % 1 - 0.5); fy = np.abs((P[:, 1] / 4.2) % 1 - 0.5)
    seam = (np.maximum(fx, fy) > 0.46) & (np.sin((P[:, 0] + P[:, 1]) * 6) > 0)
    k = np.where(seam[:, None], k * 0.7, k)
    dots = (((P[:, 0] % 2.1) - 1.05) ** 2 + ((P[:, 1] % 2.1) - 1.05) ** 2 < 0.12) & (i % 2 == 1)
    k = np.where(dots[:, None], np.array([1.15, 1.15, 1.15]), k)
    return k

ims = [
    render(chick, {1: ('#ffd23f', 0.1), 2: ('#f6bf2a', 0.1), 3: ('#ff8a2a', 0.2), 4: ('#2a1a14', 0.6)}, 24, 420, (0, 0, 7), tex={1: chick_tex, 4: eye_tex}),
    render(apple, {1: ('#d8302c', 0.7), 2: ('#6b4226', 0), 3: ('#5cb84a', 0.3)}, 16, 360, (0, 0, 5), tex={1: apple_tex}),
    render(blanket, {1: ('#ffffff', 0.05)}, 44, 520, (0, 0, 2), tex={1: patch_tex}),
]
H = max(i.height for i in ims); W = sum(i.width for i in ims) + 40
sheet = Image.new('RGBA', (W, H), (236, 201, 160, 255)); x = 0
for i in ims: sheet.alpha_composite(i, (x, H - i.height)); x += i.width + 20
sheet.save('/tmp/claude-0/s/405854078159/scratchpad/sculpt.png'); print(sheet.size)

def knit(p):
    S = Scene(p)
    S.add(box(p, np.array([0, 0, 3.2]), np.array([11, 8, 3.2]), 2.6), 1)
    return S.d, S.m

def knit_tex(P, n):
    x, y, z = P[:, 0], P[:, 1], P[:, 2]
    top = n[:, 2] > 0.7
    u = np.where(top, x, np.where(np.abs(n[:, 0]) > np.abs(n[:, 1]), y, x))
    v = np.where(top, y, z * 1.4)
    cell = (u / 1.6) % 1
    row = (v / 1.1 + np.abs(cell - 0.5) * 1.6) % 1
    k = 0.78 + 0.26 * np.sin(row * np.pi) ** 0.6
    k = np.where(cell < 0.08, 0.72, k)
    return k

def bananas(p):
    S = Scene(p)
    for i in range(3):
        a = np.array([-6.5, -1.0 + i * 1.9, 1.4 + i * 0.25]); b = np.array([0.5, 0.6 + i * 1.6, 2.8 + i * 0.6]); c = np.array([6.5, -0.6 + i * 1.5, 4.4])
        S.add(np.minimum(capsule(p, a, b, 1.25), capsule(p, b, c, 1.15)), 1, 0.3)
        S.add(capsule(p, c, c + np.array([0.9, 0, 0.5]), 0.45), 2, 0.2)
    S.add(capsule(p, np.array([-7.2, 0.6, 1.6]), np.array([-8.4, 0.9, 1.9]), 0.8), 3, 0.5)
    S.cut(-p[:, 2])
    return S.d, S.m

ims += [
    render(knit, {1: ('#f3e6cc', 0.0)}, 28, 420, (0, 0, 3), tex={1: knit_tex}),
    render(bananas, {1: ('#f7d33a', 0.35), 2: ('#4a3524', 0), 3: ('#8a9a3a', 0)}, 20, 380, (0, 0, 3)),
]
H = max(i.height for i in ims); W = sum(i.width for i in ims) + 100
sheet = Image.new('RGBA', (W, H), (236, 201, 160, 255)); x = 0
for i in ims: sheet.alpha_composite(i, (x, H - i.height)); x += i.width + 20
sheet.save('/tmp/claude-0/s/405854078159/scratchpad/sculpt.png'); print(sheet.size)
