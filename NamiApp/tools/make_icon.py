"""Draws Numuu's app icon: two solid "u" shapes, side by side like two front teeth, on the brand gradient."""
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 1024
SS = 4                      # supersampling for smooth edges
W = S * SS
out = sys.argv[1] if len(sys.argv) > 1 else "icon.png"

# background: violet -> grape -> coral diagonal gradient
bg = Image.new("RGB", (S, S))
px = bg.load()
a, b, c = (92, 60, 255), (178, 76, 255), (255, 110, 140)
for y in range(S):
    for x in range(S):
        t = (x * 0.45 + y * 0.55) / S
        if t < 0.5:
            u = t / 0.5; col = [int(a[i] + (b[i] - a[i]) * u) for i in range(3)]
        else:
            u = (t - 0.5) / 0.5; col = [int(b[i] + (c[i] - b[i]) * u) for i in range(3)]
        px[x, y] = tuple(col)
glow = Image.new("L", (S, S), 0)
ImageDraw.Draw(glow).ellipse((160, 100, 960, 900), fill=90)
glow = glow.filter(ImageFilter.GaussianBlur(170))
bg = Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), bg, glow.point(lambda v: v // 3))

# the two teeth ("uu"): flat-ish top, fully round bottom
tw, th, gap, top_r = 250, 380, 40, 46
x0 = (S - (2 * tw + gap)) // 2
y0 = (S - th) // 2 + 10

def tooth_mask(x, y):
    m = Image.new("L", (W, W), 0)
    d = ImageDraw.Draw(m)
    X, Y, w, h, r = x * SS, y * SS, tw * SS, th * SS, top_r * SS
    R = w // 2
    d.rounded_rectangle((X, Y, X + w, Y + h - R), radius=r, fill=255)   # body with soft top corners
    d.rectangle((X, Y + r, X + w, Y + h - R), fill=255)
    d.ellipse((X, Y + h - 2 * R, X + w, Y + h), fill=255)                # round bottom of the u
    return m

mask = Image.new("L", (W, W), 0)
for i in range(2):
    mask = Image.composite(Image.new("L", (W, W), 255), mask, tooth_mask(x0 + i * (tw + gap), y0))
mask = mask.resize((S, S), Image.LANCZOS)

# soft drop shadow
shadow = mask.filter(ImageFilter.GaussianBlur(28)).point(lambda v: int(v * 0.35))
shadow = Image.new("L", (S, S), 0).copy()
shadow.paste(mask.filter(ImageFilter.GaussianBlur(28)).point(lambda v: int(v * 0.35)), (0, 22))
img = Image.composite(Image.new("RGB", (S, S), (60, 20, 120)), bg, shadow)

# white teeth with a faint lilac shade at the bottom for depth
tooth = Image.new("RGB", (S, S))
tp = tooth.load()
for y in range(S):
    k = max(0.0, min(1.0, (y - y0) / th))
    col = (int(255 - 18 * k), int(255 - 22 * k), 255)
    for x in range(S):
        tp[x, y] = col
img = Image.composite(tooth, img, mask)
img.save(out)
