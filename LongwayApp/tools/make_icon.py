"""Draws the Longway app icon: a winding dotted walk ending in a dot, on green. python3 make_icon.py out.png"""
import sys, math
from PIL import Image, ImageDraw

K, N = 4, 1024
S = N * K
img = Image.new("RGB", (S, S))
px = ImageDraw.Draw(img)
top, bot = (40, 176, 120), (22, 128, 86)
for y in range(S):
    t = y / S
    px.line([(0, y), (S, y)], fill=tuple(int(top[i] + (bot[i] - top[i]) * t) for i in range(3)))
d = ImageDraw.Draw(img)

def bez(p0, p1, p2, p3, n=400):
    for i in range(n + 1):
        t = i / n
        yield tuple((1-t)**3*p0[k] + 3*(1-t)**2*t*p1[k] + 3*(1-t)*t**2*p2[k] + t**3*p3[k] for k in range(2))

u = S / 100
pts = list(bez((16*u, 80*u), (40*u, 80*u), (26*u, 50*u), (50*u, 50*u))) + list(bez((50*u, 50*u), (74*u, 50*u), (58*u, 24*u), (78*u, 24*u)))
# soft shadow of the path
acc, step, r = 0.0, 8.6 * u, 3.4 * u
last = pts[0]
dots = [last]
for p in pts[1:]:
    acc += math.dist(p, last); last = p
    if acc >= step: dots.append(p); acc = 0
for (x, y) in dots[:-1]:
    d.ellipse((x - r, y - r + 0.9*u, x + r, y + r + 0.9*u), fill=(18, 108, 72))
for (x, y) in dots[:-1]:
    d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255))
# destination: orange dot with white ring
cx, cy, R = 80*u, 22*u, 9.5*u
d.ellipse((cx - R, cy - R + 1.2*u, cx + R, cy + R + 1.2*u), fill=(18, 108, 72))
d.ellipse((cx - R, cy - R, cx + R, cy + R), fill=(255, 255, 255))
R2 = 5.6*u
d.ellipse((cx - R2, cy - R2, cx + R2, cy + R2), fill=(255, 106, 61))
img.resize((N, N), Image.LANCZOS).save(sys.argv[1] if len(sys.argv) > 1 else "icon.png")
