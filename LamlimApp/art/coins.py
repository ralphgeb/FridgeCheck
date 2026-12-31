"""Coins and store art: a chunky 3D gold coin with an eight-pointed star, coin heaps for the four store packs
(the biggest is a Gulf mandoos chest spilling coins), and the "watch an ad" badge.
python3 coins.py"""
import io, os, math
import resvg_py
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut')
LINE = '#5a3104'
DEFS = []


def defs():
    return ''.join([
        '<radialGradient id="face" cx="0.38" cy="0.32" r="0.8"><stop offset="0" stop-color="#fff3a6"/>'
        '<stop offset="0.35" stop-color="#ffd23a"/><stop offset="0.8" stop-color="#f3a614"/><stop offset="1" stop-color="#d9850a"/></radialGradient>',
        '<radialGradient id="inner" cx="0.62" cy="0.7" r="0.8"><stop offset="0" stop-color="#ffe680"/>'
        '<stop offset="0.6" stop-color="#ffc21f"/><stop offset="1" stop-color="#e9960c"/></radialGradient>',
        '<linearGradient id="edge" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#a85a05"/>'
        '<stop offset="0.25" stop-color="#e59a14"/><stop offset="0.5" stop-color="#c8760a"/><stop offset="0.8" stop-color="#9a4f04"/>'
        '<stop offset="1" stop-color="#7a3d02"/></linearGradient>',
        '<linearGradient id="wood" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b8692e"/><stop offset="1" stop-color="#7a3d16"/></linearGradient>',
        '<linearGradient id="woodLid" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#d48a46"/><stop offset="1" stop-color="#9a5221"/></linearGradient>',
        '<linearGradient id="brass" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff0a0"/><stop offset="0.5" stop-color="#e8b23a"/><stop offset="1" stop-color="#a8700e"/></linearGradient>',
        '<linearGradient id="blue" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#6fb8ff"/><stop offset="0.5" stop-color="#2f7bea"/><stop offset="1" stop-color="#1b4fb0"/></linearGradient>',
        '<radialGradient id="ruby" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#ffb3c0"/><stop offset="0.4" stop-color="#e8304d"/><stop offset="1" stop-color="#8a0f25"/></radialGradient>',
        '<radialGradient id="emerald" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#b8ffd8"/><stop offset="0.4" stop-color="#22b864"/><stop offset="1" stop-color="#0b6634"/></radialGradient>',
        '<filter id="soft" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="3"/></filter>',
    ])


def star(cx, cy, r, ry_ratio=1.0, rot=0):
    """An eight-pointed star (two squares), squashed to lie on a tilted coin."""
    pts = []
    for i in range(16):
        a = math.pi * 2 * i / 16 + rot
        rr = r if i % 2 == 0 else r * 0.62
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a) * ry_ratio))
    return 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in pts) + ' Z'


def coin(cx, cy, r, tilt=0.86, thick=None):
    """A coin facing you, tipped back a little so you see its thick reeded edge. `tilt` is how round it looks (1 = flat on)."""
    ry = r * tilt
    t = thick if thick is not None else r * 0.2
    o = []
    # edge
    o.append(f'<path d="M{cx - r},{cy} A{r},{ry} 0 0 0 {cx + r},{cy} L{cx + r},{cy + t} A{r},{ry} 0 0 1 {cx - r},{cy + t} Z" '
             f'fill="url(#edge)" stroke="{LINE}" stroke-width="{r * 0.05:.1f}" stroke-linejoin="round"/>')
    for k in range(1, 18):                     # reeding on the rim
        a = math.pi * k / 18
        x = cx - r * math.cos(a)
        y = cy + ry * math.sin(a)
        o.append(f'<line x1="{x:.1f}" y1="{y + t * 0.18:.1f}" x2="{x:.1f}" y2="{y + t * 0.85:.1f}" stroke="#6b3503" stroke-width="{r * 0.025:.1f}" opacity="0.55"/>')
    # face, raised rim, recessed field
    o.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{r}" ry="{ry}" fill="url(#face)" stroke="{LINE}" stroke-width="{r * 0.05:.1f}"/>')
    o.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{r * 0.8}" ry="{ry * 0.8}" fill="url(#inner)" stroke="#c27a08" stroke-width="{r * 0.045:.1f}"/>')
    o.append(f'<ellipse cx="{cx}" cy="{cy + r * 0.015}" rx="{r * 0.8}" ry="{ry * 0.8}" fill="none" stroke="#fff4b0" stroke-width="{r * 0.025:.1f}" opacity="0.8" '
             f'stroke-dasharray="{r * 1.4:.1f} {r * 4:.1f}" stroke-dashoffset="{r * 2.3:.1f}"/>')
    # the embossed star: shadow, body, light edge
    o.append(f'<path d="{star(cx + r * 0.03, cy + r * 0.04, r * 0.5, tilt)}" fill="#b86a06" opacity="0.8"/>')
    o.append(f'<path d="{star(cx, cy, r * 0.5, tilt)}" fill="#ffd84a" stroke="#d48a0a" stroke-width="{r * 0.02:.1f}" stroke-linejoin="round"/>')
    o.append(f'<path d="{star(cx - r * 0.012, cy - r * 0.015, r * 0.44, tilt)}" fill="none" stroke="#fff6c4" stroke-width="{r * 0.03:.1f}" opacity="0.85" stroke-linejoin="round"/>')
    o.append(f'<ellipse cx="{cx}" cy="{cy}" rx="{r * 0.12}" ry="{ry * 0.12}" fill="#ffefa0" stroke="#d48a0a" stroke-width="{r * 0.02:.1f}"/>')
    # shine
    o.append(f'<path d="M{cx - r * 0.78},{cy - ry * 0.05} A{r * 0.82},{ry * 0.82} 0 0 1 {cx - r * 0.05},{cy - ry * 0.85}" fill="none" '
             f'stroke="#ffffff" stroke-width="{r * 0.07:.1f}" stroke-linecap="round" opacity="0.75"/>')
    o.append(sparkle(cx + r * 0.52, cy - ry * 0.52, r * 0.16))
    return ''.join(o)


def lying(cx, cy, r, h=None):
    """A coin lying flat, seen from above at an angle (for piles and stacks)."""
    return coin(cx, cy, r, tilt=0.42, thick=h if h is not None else r * 0.2).replace(sparkle(cx + r * 0.52, cy - r * 0.42 * 0.52, r * 0.16), '')


def stack(cx, base, r, n):
    """A neat stack of `n` lying coins."""
    h = r * 0.2
    o = []
    for i in range(n):
        o.append(coin(cx, base - i * h * 1.05, r, tilt=0.42, thick=h))
    return ''.join(o)


def sparkle(x, y, s):
    return (f'<path d="M{x},{y - s} Q{x + s * 0.18},{y - s * 0.18} {x + s},{y} Q{x + s * 0.18},{y + s * 0.18} {x},{y + s} '
            f'Q{x - s * 0.18},{y + s * 0.18} {x - s},{y} Q{x - s * 0.18},{y - s * 0.18} {x},{y - s} Z" fill="#ffffff"/>')


def gem(x, y, s, fill):
    return (f'<path d="M{x - s},{y - s * 0.3} L{x - s * 0.5},{y - s * 0.8} L{x + s * 0.5},{y - s * 0.8} L{x + s},{y - s * 0.3} L{x},{y + s} Z" '
            f'fill="url(#{fill})" stroke="{LINE}" stroke-width="2.4" stroke-linejoin="round"/>'
            f'<path d="M{x - s},{y - s * 0.3} L{x + s},{y - s * 0.3} M{x - s * 0.5},{y - s * 0.8} L{x - s * 0.25},{y - s * 0.3} L{x},{y + s} '
            f'M{x + s * 0.5},{y - s * 0.8} L{x + s * 0.25},{y - s * 0.3}" stroke="#ffffff" stroke-width="1.4" opacity="0.5" fill="none"/>'
            + sparkle(x - s * 0.35, y - s * 0.45, s * 0.25))


def shadow(cx, cy, rx, ry, op=0.28):
    return f'<ellipse cx="{cx}" cy="{cy}" rx="{rx}" ry="{ry}" fill="#2a1400" opacity="{op}" filter="url(#soft)"/>'


def chest():
    """A Gulf mandoos: dark wood with brass bands and studs, the lid thrown open, coins and gems spilling out."""
    o = [shadow(150, 262, 120, 16)]
    # lid (behind), open
    o.append('<path d="M52,122 L62,52 Q150,22 238,52 L248,122 Z" fill="url(#woodLid)" stroke="#3a1a06" stroke-width="5" stroke-linejoin="round"/>')
    o.append('<path d="M66,112 L74,62 Q150,38 226,62 L234,112 Z" fill="#5a2a0c" opacity="0.55"/>')
    for x in (100, 150, 200):
        o.append(f'<path d="M{x - 8},{122} L{x - 6},{42 if x == 150 else 50} L{x + 6},{42 if x == 150 else 50} L{x + 8},122 Z" fill="url(#brass)" stroke="#5a3104" stroke-width="2.5"/>')
    # the heap of coins inside
    heap = [(96, 128, 30), (204, 128, 30), (150, 118, 34), (120, 108, 28), (182, 108, 28), (150, 92, 30)]
    for x, y, r in heap:
        o.append(lying(x, y, r))
    o.append(coin(110, 96, 30))
    o.append(coin(196, 90, 28))
    o.append(gem(160, 100, 16, 'ruby'))
    o.append(gem(84, 116, 13, 'emerald'))
    # box body
    o.append('<path d="M40,130 L260,130 L252,250 Q250,258 242,258 L58,258 Q50,258 48,250 Z" fill="url(#wood)" stroke="#3a1a06" stroke-width="5" stroke-linejoin="round"/>')
    for y in (150, 188, 226):
        o.append(f'<path d="M{44 + (y - 130) * 0.06},{y} L{256 - (y - 130) * 0.06},{y}" stroke="#5a2a0c" stroke-width="2" opacity="0.6"/>')
    o.append('<path d="M38,124 L262,124 L260,142 L40,142 Z" fill="url(#brass)" stroke="#5a3104" stroke-width="3.5" stroke-linejoin="round"/>')
    for x in (88, 150, 212):
        o.append(f'<path d="M{x - 9},142 L{x + 9},142 L{x + 8},256 L{x - 8},256 Z" fill="url(#brass)" stroke="#5a3104" stroke-width="3"/>')
        for y in (160, 190, 220, 246):
            o.append(f'<circle cx="{x}" cy="{y}" r="4.2" fill="#fff3b0" stroke="#7a4a06" stroke-width="1.6"/>')
    for x in range(52, 252, 18):
        o.append(f'<circle cx="{x}" cy="133" r="3.2" fill="#fff3b0" stroke="#7a4a06" stroke-width="1.3"/>')
    # lock plate with an eight-pointed star
    o.append('<path d="M132,150 L168,150 L168,184 Q150,198 132,184 Z" fill="url(#brass)" stroke="#5a3104" stroke-width="3.5" stroke-linejoin="round"/>')
    o.append(f'<path d="{star(150, 168, 11)}" fill="#c9840e" stroke="#5a3104" stroke-width="1.6"/>')
    # coins spilled in front
    o.append(lying(70, 252, 24))
    o.append(lying(236, 250, 22))
    o.append(coin(262, 228, 22))
    o.append(sparkle(250, 70, 12) + sparkle(56, 80, 9) + sparkle(150, 40, 10))
    return 300, 280, ''.join(o)


def heap(level):
    """The coin picture for store pack `level` (0 smallest … 3 the chest)."""
    if level == 3:
        return chest()
    if level == 0:
        o = [shadow(100, 168, 70, 10)]
        o.append(lying(70, 160, 34))
        o.append(coin(118, 108, 52))
        o.append(sparkle(40, 70, 10))
        return 200, 190, ''.join(o)
    if level == 1:
        o = [shadow(130, 192, 100, 12)]
        o.append(stack(70, 180, 36, 4))
        o.append(stack(190, 182, 36, 3))
        o.append(lying(128, 186, 36))
        o.append(coin(130, 112, 54))
        o.append(sparkle(210, 70, 11) + sparkle(46, 96, 8))
        return 260, 210, ''.join(o)
    o = [shadow(150, 236, 130, 14)]
    o.append(stack(68, 222, 38, 6))
    o.append(stack(232, 224, 38, 5))
    o.append(stack(150, 198, 40, 7))
    for x, y in ((96, 232), (204, 234), (150, 238)):
        o.append(lying(x, y, 38))
    o.append(coin(98, 148, 46))
    o.append(coin(206, 140, 44))
    o.append(sparkle(256, 80, 12) + sparkle(40, 110, 9) + sparkle(150, 40, 11))
    return 300, 260, ''.join(o)


def ad_badge():
    """A little glossy TV with a play triangle: watch an ad."""
    o = [shadow(60, 104, 44, 6, 0.25)]
    o.append('<path d="M40,22 L58,36 M80,22 L62,36" stroke="#1d2b5c" stroke-width="6" stroke-linecap="round"/>')
    o.append('<rect x="10" y="32" width="100" height="72" rx="18" fill="url(#blue)" stroke="#1d2b5c" stroke-width="6"/>')
    o.append('<rect x="22" y="42" width="76" height="52" rx="10" fill="#ffffff" opacity="0.95"/>')
    o.append('<path d="M50,54 L76,68 L50,82 Z" fill="#2f7bea" stroke="#1d2b5c" stroke-width="3" stroke-linejoin="round"/>')
    o.append('<path d="M20,46 Q22,38 32,38 L70,38" stroke="#ffffff" stroke-width="5" stroke-linecap="round" fill="none" opacity="0.55"/>')
    return 120, 112, ''.join(o)


def render(w, h, body, scale=3):
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w * scale}" height="{h * scale}" viewBox="0 0 {w} {h}">'
           f'<defs>{defs()}</defs>{body}</svg>')
    return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg)))).convert('RGBA')


def main():
    os.makedirs(OUT, exist_ok=True)
    pics = {'coin': (128, 128, coin(64, 56, 54))}
    for k in range(4):
        pics[f'coins{k}'] = heap(k)
    pics['adbadge'] = ad_badge()
    sheet = Image.new('RGBA', (1400, 420), (40, 90, 180, 255))
    x = 10
    for name, (w, h, body) in pics.items():
        im = render(w, h, body, 2 if name.startswith('coins') else 3)
        im.save(os.path.join(OUT, f'{name}.png'), optimize=True)
        th = im.copy(); th.thumbnail((260, 260))
        sheet.alpha_composite(th, (x, 80)); x += th.width + 12
    sheet.convert('RGB').save('/tmp/claude-0/s/405854078159/scratchpad/coins.png')


if __name__ == '__main__':
    main()
