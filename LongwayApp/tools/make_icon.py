"""Draws the Longway app icon: Amble the fox's face on a warm sunset gradient. python3 make_icon.py out.png [size]"""
import sys
from PIL import Image, ImageDraw, ImageFilter

N = int(sys.argv[2]) if len(sys.argv) > 2 else 1024
K = 4
S = N * K
u = S / 100.0

def hexc(h): return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
SUN, WALK = hexc("FFF6E6"), hexc("FFD9B8")   # cream to peach, so the orange fox stands out
ORANGE, DEEP, DARK, CREAM = hexc("F2853A"), hexc("D9692A"), hexc("3B2418"), hexc("FFF5E8")
SCARF, SCARF2 = hexc("6FA35B"), hexc("557F45")

img = Image.new("RGB", (S, S))
px = img.load()
for y in range(0, S, 2):
    for x in range(0, S, 2):
        t = min(1, max(0, (x * 0.45 + y * 0.85) / (S * 1.3)))
        c = tuple(int(SUN[i] + (WALK[i] - SUN[i]) * t) for i in range(3))
        px[x, y] = c; 
        if x + 1 < S: px[x + 1, y] = c
        if y + 1 < S: px[x, y + 1] = c; 
        if x + 1 < S and y + 1 < S: px[x + 1, y + 1] = c
img = img.convert("RGBA")

# soft glow behind the fox
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
ImageDraw.Draw(glow).ellipse((18*u, 20*u, 82*u, 84*u), fill=(255, 255, 255, 150))
img = Image.alpha_composite(img, glow.filter(ImageFilter.GaussianBlur(6*u)))

d = ImageDraw.Draw(img)
def R(x, y, w, h): return (x*u, y*u, (x+w)*u, (y+h)*u)
def P(pts): return [(x*u, y*u) for x, y in pts]
oy = 6  # move the face down a little

# shoulders + scarf at the bottom edge
d.ellipse(R(22, 74+oy, 56, 40), fill=ORANGE)
d.rounded_rectangle(R(27, 74+oy, 46, 11), radius=5.5*u, fill=SCARF)
d.rounded_rectangle(R(56, 80+oy, 10, 18), radius=3.5*u, fill=SCARF2)
# ears
for s in (-1, 1):
    d.polygon(P([(50+s*31, 30+oy), (50+s*27, 2+oy), (50+s*7, 18+oy)]), fill=ORANGE)
    d.polygon(P([(50+s*26.5, 26+oy), (50+s*25.5, 9+oy), (50+s*13, 19+oy)]), fill=CREAM)
    d.polygon(P([(50+s*28, 10+oy), (50+s*27, 2+oy), (50+s*19, 8+oy)]), fill=DARK)
# head, cheeks, muzzle
d.ellipse(R(15, 14+oy, 70, 56), fill=ORANGE)
d.ellipse(R(16, 41+oy, 34, 27), fill=CREAM)
d.ellipse(R(50, 41+oy, 34, 27), fill=CREAM)
d.ellipse(R(35, 48+oy, 30, 21), fill=CREAM)
# eyes with shine
for x in (37, 63):
    d.ellipse(R(x-5, 33+oy, 10, 12.5), fill=DARK)
    d.ellipse(R(x-2, 34.8+oy, 4, 4.4), fill=(255, 255, 255))
# nose
d.rounded_rectangle(R(44.5, 47+oy, 11, 8), radius=4*u, fill=DARK)
# open smile + tongue
d.chord(R(42, 52+oy, 16, 14), start=0, end=180, fill=hexc("A8323A"))
d.ellipse(R(45.5, 58+oy, 9, 5.5), fill=hexc("F27C86"))
# blush
bl = Image.new("RGBA", (S, S), (0, 0, 0, 0))
bd = ImageDraw.Draw(bl)
bd.ellipse(R(21, 47+oy, 10, 6), fill=(255, 130, 130, 120))
bd.ellipse(R(69, 47+oy, 10, 6), fill=(255, 130, 130, 120))
img = Image.alpha_composite(img, bl.filter(ImageFilter.GaussianBlur(0.8*u)))

img.convert("RGB").resize((N, N), Image.LANCZOS).save(sys.argv[1] if len(sys.argv) > 1 else "icon.png")
