"""Game screen art: the three woven baskets things are tidied into (a Sadu cloth over the rim).
python3 ui.py"""
import io, os, math
import resvg_py
from PIL import Image
from iso import shade, ink

OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut')
W, H = 120, 104

STYLES = {
    0: dict(wicker='#d9a35b', cloth='#b8322f', band=('#2a211d', '#f6ecd8', '#e8b04a')),
    1: dict(wicker='#4fa9a0', cloth='#f2c14e', band=('#2a211d', '#ffffff', '#e2463f')),
    2: dict(wicker='#e58fae', cloth='#6b4bc4', band=('#2a211d', '#f6ecd8', '#f2c14e')),
}


def basket(style, part, scale=3):
    w, c = style['wicker'], style['cloth']
    dark, light = shade(w, 0.72), shade(w, 1.18)
    o = []
    defs = []
    cx, top, bot = W / 2, 30, 98
    tw, bw = 54, 42           # half widths at the rim and at the bottom
    body = f'M{cx - tw},{top} L{cx + tw},{top} L{cx + bw},{bot - 6} Q{cx + bw - 2},{bot} {cx + bw - 8},{bot} L{cx - bw + 8},{bot} Q{cx - bw + 2},{bot} {cx - bw},{bot - 6} Z'
    defs.append(f'<linearGradient id="g{part}" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{shade(w, 0.86)}"/><stop offset="0.45" stop-color="{shade(w, 1.08)}"/><stop offset="1" stop-color="{shade(w, 0.78)}"/></linearGradient>')
    defs.append(f'<clipPath id="c{part}"><path d="{body}"/></clipPath>')
    if part == 'back':
        # the inside of the basket, seen over the front rim
        o.append(f'<ellipse cx="{cx}" cy="{top}" rx="{tw}" ry="11" fill="{shade(w, 0.9)}" stroke="{ink(w)}" stroke-width="1.6"/>')
        o.append(f'<ellipse cx="{cx}" cy="{top + 1}" rx="{tw - 5}" ry="8" fill="{shade(w, 0.45)}"/>')
        o.append(f'<ellipse cx="{cx}" cy="{top + 3}" rx="{tw - 12}" ry="5" fill="{shade(w, 0.32)}"/>')
    else:
        # body with a woven texture
        o.append(f'<path d="{body}" fill="url(#g{part})" stroke="{ink(w)}" stroke-width="1.6"/>')
        o.append(f'<g clip-path="url(#c{part})">')
        for j, y in enumerate(range(top + 2, bot + 4, 7)):
            off = (j % 2) * 7
            for x in range(-14, W + 14, 14):
                o.append(f'<rect x="{x + off}" y="{y}" width="11.5" height="5" rx="2.5" fill="{light}" opacity="0.55"/>')
            o.append(f'<line x1="0" y1="{y - 1}" x2="{W}" y2="{y - 1}" stroke="{dark}" stroke-width="0.9" opacity="0.7"/>')
        o.append(f'<path d="M{cx - 30},{top} Q{cx - 34},{(top + bot) / 2} {cx - 26},{bot}" stroke="#ffffff" stroke-width="5" fill="none" opacity="0.16"/>')
        o.append('</g>')
        # a thick rim at the bottom
        o.append(f'<path d="M{cx - bw + 1},{bot - 8} Q{cx},{bot - 3} {cx + bw - 1},{bot - 8}" stroke="{dark}" stroke-width="3" fill="none"/>')
        # the front rim, then a Sadu cloth folded over it
        o.append(f'<path d="M{cx - tw},{top} A{tw},11 0 0 0 {cx + tw},{top}" stroke="{ink(w)}" stroke-width="5.6" fill="none"/>')
        o.append(f'<path d="M{cx - tw},{top} A{tw},11 0 0 0 {cx + tw},{top}" stroke="{shade(w, 1.1)}" stroke-width="3.6" fill="none"/>')
        band = f'M{cx - tw + 4},{top + 2} A{tw - 4},10 0 0 0 {cx + tw - 4},{top + 2} L{cx + tw - 6},{top + 12} A{tw - 6},10 0 0 1 {cx - tw + 6},{top + 12} Z'
        defs.append(f'<clipPath id="b{part}"><path d="{band}"/></clipPath>')
        o.append(f'<path d="{band}" fill="{c}" stroke="{ink(c)}" stroke-width="1.2"/>')
        o.append(f'<g clip-path="url(#b{part})">')
        b0, b1, b2 = style['band']
        o.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="{b0}" opacity="0"/>')
        for k in range(0, 18):
            x = cx - tw + 6 + k * 5.6
            u = max(-1, min(1, (x + 2.8 - cx) / (tw - 4)))
            y = top + 7 + 10 * math.sqrt(1 - u * u)
            o.append(f'<path d="M{x:.1f},{y + 2.6:.1f} L{x + 2.8:.1f},{y - 2.6:.1f} L{x + 5.6:.1f},{y + 2.6:.1f} Z" fill="{b2 if k % 2 else b1}"/>')
            o.append(f'<path d="M{x + 2.8:.1f},{y - 2.6:.1f} L{x + 5.6:.1f},{y + 2.6:.1f} L{x + 8.4:.1f},{y - 2.6:.1f} Z" fill="{b0}"/>')
        o.append('</g>')
        # tassels where the cloth hangs down
        for x in (cx - tw + 8, cx + tw - 8):
            o.append(f'<path d="M{x},{top + 10} l-2,8 l4,0 Z" fill="{b2}" stroke="{ink(b2)}" stroke-width="0.8"/>')
        # rope handles on the sides
        for side in (-1, 1):
            hx = cx + side * (tw - 2)
            o.append(f'<path d="M{hx},{top + 4} q{side * 12},2 {side * 9},14" stroke="{ink(w)}" stroke-width="4.6" fill="none" stroke-linecap="round"/>')
            o.append(f'<path d="M{hx},{top + 4} q{side * 12},2 {side * 9},14" stroke="{shade(w, 1.05)}" stroke-width="2.8" fill="none" stroke-linecap="round"/>')
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W * scale}" height="{H * scale}" viewBox="0 0 {W} {H}">'
           f'<defs>{"".join(defs)}</defs>{"".join(o)}</svg>')
    return Image.open(io.BytesIO(bytes(resvg_py.svg_to_bytes(svg_string=svg)))).convert('RGBA')


def main():
    for k, st in STYLES.items():
        for part in ('back', 'front'):
            basket(st, part).save(os.path.join(OUT, f'basket{k}_{part}.png'), optimize=True)
    # a preview
    bg = Image.new('RGBA', (W * 3 * 3 + 40, H * 3 + 20), (246, 228, 203, 255))
    for k in STYLES:
        bg.alpha_composite(Image.open(os.path.join(OUT, f'basket{k}_back.png')), (k * (W * 3 + 20), 10))
        bg.alpha_composite(Image.open(os.path.join(OUT, f'basket{k}_front.png')), (k * (W * 3 + 20), 10))
    bg.convert('RGB').resize((bg.width // 2, bg.height // 2)).save('/tmp/claude-0/s/405854078159/scratchpad/baskets.png')


if __name__ == '__main__':
    main()
