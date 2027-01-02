"""Earlier Lamlim icon (basket overflowing). Not used now: art/icon.png is option A from art/logo_options.py.
python3 art/icon.py  ->  art/icon.png (1024 x 1024, opaque). tools/make_icon.swift copies it into the app before each build."""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter
import ui

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', 'Sources', 'ArtOut')
S = 1024


def basket(part, width):
    """The game's basket (style 1, teal with a yellow Sadu cloth), drawn sharp at `width` pixels."""
    return ui.basket(ui.STYLES[1], part, scale=width / ui.W)


def thing(name, height, angle):
    im = Image.open(os.path.join(ART, f'i_{name}.png')).convert('RGBA')
    k = height / im.height
    im = im.resize((max(1, int(im.width * k)), int(height)), Image.LANCZOS)
    return im.rotate(angle, resample=Image.BICUBIC, expand=True)


def shadowed(canvas, im, cx, cy, blur=14, off=10, alpha=90):
    x, y = int(cx - im.width / 2), int(cy - im.height / 2)
    a = im.split()[3].point(lambda v: v * alpha // 255)
    sh = Image.new('RGBA', im.size, (60, 30, 10, 0)); sh.putalpha(a)
    pad = Image.new('RGBA', canvas.size, (0, 0, 0, 0)); pad.paste(sh, (x, y + off), sh)
    canvas.alpha_composite(pad.filter(ImageFilter.GaussianBlur(blur)))
    canvas.alpha_composite(im, (x, y))


def main():
    # background: a warm sunny gradient with soft rays from behind the basket
    bg = Image.new('RGBA', (S, S))
    d = ImageDraw.Draw(bg)
    cx, cy = S / 2, S * 0.46
    for r in range(int(S * 0.95), 0, -4):
        t = r / (S * 0.95)
        c = [int(a + (b - a) * t) for a, b in zip((255, 233, 150), (246, 142, 60))]
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(*c, 255))
    rays = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    rd = ImageDraw.Draw(rays)
    for i in range(16):
        a0 = i * math.pi / 8
        pts = [(cx, cy)] + [(cx + 1500 * math.cos(a0 + s), cy + 1500 * math.sin(a0 + s)) for s in (-0.09, 0.09)]
        rd.polygon(pts, fill=(255, 255, 255, 38))
    bg.alpha_composite(rays)

    bw = 660
    back, front = basket('back', bw), basket('front', bw)
    bx, by = (S - back.width) // 2, 420           # top-left of the basket pictures
    bg.alpha_composite(back, (bx, by))

    # the pile: back to front, heaped above the rim
    rim = by + int(back.height * 30 / 104)        # the rim's line in the basket drawing
    pile = [
        ('hoodies_yellow', 330, 14, -190, -150),
        ('pjgirl_unicorn', 340, -12, 170, -165),
        ('juices_orange', 300, -8, 30, -215),
        ('socks_argyle', 250, 24, -90, -60),
        ('remotes_tv', 230, -28, 250, -40),
        ('mugs_cat', 170, 6, 95, -40),
        ('pastries_croissant', 150, -10, -240, -20),
        ('candles_jar', 160, 8, -15, -20),
    ]
    for name, h, ang, dx, dy in pile:
        shadowed(bg, thing(name, h * 0.92, ang), S / 2 + dx * 0.9, rim + dy * 0.92, blur=12, off=8, alpha=80)

    bg.alpha_composite(front, (bx, by))
    # a sock hanging over the front rim
    shadowed(bg, thing('socks_dots', 170, -35), S / 2 + 215, rim + 62, blur=10, off=6, alpha=90)

    # sparkles
    sp = ImageDraw.Draw(bg)
    for (x, y, r) in ((170, 210, 34), (860, 250, 26), (120, 620, 20), (900, 640, 24)):
        sp.polygon([(x, y - r), (x + r * .28, y - r * .28), (x + r, y), (x + r * .28, y + r * .28),
                    (x, y + r), (x - r * .28, y + r * .28), (x - r, y), (x - r * .28, y - r * .28)], fill=(255, 255, 255, 235))

    bg.convert('RGB').save(os.path.join(HERE, 'icon.png'), optimize=True)
    bg.convert('RGB').resize((256, 256), Image.LANCZOS).save('/tmp/claude-0/s/405854078159/scratchpad/icon_small.png')
    print('icon.png written')


if __name__ == '__main__':
    main()
