"""Draws Nami's app icon: a violet-to-coral gradient with a rising chart line that ends in a sprout."""
import math, sys
from PIL import Image, ImageDraw, ImageFilter

S = 1024
out = sys.argv[1] if len(sys.argv) > 1 else "icon.png"
img = Image.new("RGB", (S, S))
px = img.load()
a, b, c = (92, 60, 255), (178, 76, 255), (255, 110, 140)
for y in range(S):
    for x in range(S):
        t = (x * 0.45 + y * 0.55) / S
        if t < 0.5:
            u = t / 0.5; col = [int(a[i] + (b[i] - a[i]) * u) for i in range(3)]
        else:
            u = (t - 0.5) / 0.5; col = [int(b[i] + (c[i] - b[i]) * u) for i in range(3)]
        px[x, y] = tuple(col)

# soft glow
glow = Image.new("L", (S, S), 0)
ImageDraw.Draw(glow).ellipse((180, 120, 980, 920), fill=90)
glow = glow.filter(ImageFilter.GaussianBlur(160))
img = Image.composite(Image.new("RGB", (S, S), (255, 255, 255)), img, glow.point(lambda v: v // 3))

d = ImageDraw.Draw(img)
pts = [(170, 760), (330, 640), (450, 700), (610, 480), (720, 540), (820, 330)]
d.line(pts, fill=(255, 255, 255), width=64, joint="curve")
for p in pts[:-1]:
    d.ellipse((p[0] - 32, p[1] - 32, p[0] + 32, p[1] + 32), fill=(255, 255, 255))
# sprout leaves at the tip
tip = pts[-1]
def leaf(cx, cy, ang, size, fill):
    pts = []
    for i in range(60):
        t = i / 59 * math.pi
        r = size * math.sin(t)
        x = (i / 59) * size * 1.6
        y = r * 0.45
        pts.append((x, y))
    pts += [(x, -y) for (x, y) in reversed(pts)]
    ca, sa = math.cos(ang), math.sin(ang)
    d.polygon([(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts], fill=fill)
leaf(tip[0], tip[1], -math.pi / 2.8, 150, (46, 230, 166))
leaf(tip[0], tip[1], -math.pi / 1.3, 120, (160, 255, 214))
d.ellipse((tip[0] - 40, tip[1] - 40, tip[0] + 40, tip[1] + 40), fill=(255, 255, 255))
img.save(out)
