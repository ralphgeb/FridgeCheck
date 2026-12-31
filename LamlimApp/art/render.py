"""Render every item to a trimmed PNG plus a manifest, and make preview sheets.

Items are drawn in whatever units were handy, then scaled to their real size in centimetres
(the same units the rooms use), so a T-shirt is bigger than a phone, which is bigger than a lipstick.
Outlines are then set to one thin width everywhere, whatever the scaling.
python3 render.py"""
import json, io, os, re
import resvg_py
from PIL import Image
from iso import Art
import items, items_soft  # registers everything

OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut')
SCALE = 10           # pixels per centimetre; items show at about 3 points per cm, so this is crisp on a 3x screen
OUTLINE = 0.42       # final outline width in cm (about 1.1 points on screen)
THICK = 1.7          # strokes wider than this (in drawing units) are shapes, not outlines, and scale with the drawing

# real longest size, in cm, of each kind of thing (a little generous for tiny things so they stay tappable)
SIZE = {
    'clock': 14, 'mug': 13, 'phone': 16, 'glasses': 15, 'ball': 21, 'controller': 16, 'perfume': 13,
    'cap': 25, 'shirt': 34, 'shemagh': 34, 'sneaker': 28, 'book': 23, 'snack': 18,
    'lipstick': 9, 'nail': 8, 'teddy': 27, 'bag': 26, 'candle': 11, 'hair': 11, 'sheila': 34,
}
OVERRIDE = {
    'ball_tennis': 9, 'clock_digital': 15, 'phone_flip': 11, 'glasses_case': 16, 'snack_chips': 22, 'snack_juice': 13,
    'snack_can': 12, 'snack_popcorn': 16, 'candle_tea': 7, 'candle_lantern': 20, 'lip_gloss': 9, 'teddy_camel': 28,
    'perfume_dukhoon': 16, 'shirt_thobe': 38,
}


def png(svg):
    data = resvg_py.svg_to_bytes(svg_string=svg)
    return Image.open(io.BytesIO(bytes(data))).convert('RGBA')


def draw(fn):
    a = Art()
    fn(a)
    return a


def render_item(iid, cat, fn):
    a = draw(fn)
    size = 200
    view = (-size / 2, -size * 0.7, size, size)
    probe = png(a.svg(size, 2, view)).getbbox()
    native = max(probe[2] - probe[0], probe[3] - probe[1]) / 2
    s = OVERRIDE.get(iid, SIZE[cat]) / native

    def restroke(m):
        w = float(m.group(1))
        return f'stroke-width="{(w * OUTLINE / a.lw / s if w <= THICK else w):.3f}"'
    body = re.sub(r'stroke-width="([\d.]+)"', restroke, ''.join(a.out))
    vs = size * s
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{vs * SCALE:.0f}" height="{vs * SCALE:.0f}" '
           f'viewBox="{-vs / 2} {-vs * 0.7} {vs} {vs}"><defs>{"".join(a.defs)}</defs>'
           f'<g transform="scale({s:.5f})">{body}</g></svg>')
    im = png(svg)
    box = im.getbbox()
    im = im.crop(box)
    ox = (vs / 2 * SCALE - box[0]) / SCALE
    oy = (vs * 0.7 * SCALE - box[1]) / SCALE
    return im, ox, oy


def main():
    os.makedirs(OUT, exist_ok=True)
    for f in os.listdir(OUT):
        if f.startswith('i_'):
            os.remove(os.path.join(OUT, f))
    manifest = {}
    for iid, (cat, fn) in items.REGISTRY.items():
        im, ox, oy = render_item(iid, cat, fn)
        im.save(os.path.join(OUT, f'i_{iid}.png'), optimize=True)
        manifest[iid] = {'cat': cat, 'w': round(im.width / SCALE, 2), 'h': round(im.height / SCALE, 2), 'ax': round(ox, 2), 'ay': round(oy, 2)}
    with open(os.path.join(OUT, 'items.json'), 'w') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=0)
    sheet(manifest)
    print(len(manifest), 'items')


def sheet(manifest, cats_only=None, path='/tmp/claude-0/s/405854078159/scratchpad/items_sheet.png', k=0.5):
    """All items at the same scale, a row per category, so sizes can be compared."""
    cats = {}
    for iid, m in manifest.items():
        if cats_only and m['cat'] not in cats_only:
            continue
        cats.setdefault(m['cat'], []).append(iid)
    cell = int(40 * SCALE * k)
    cols = max(len(v) for v in cats.values())
    bg = Image.new('RGBA', (cols * cell, len(cats) * cell), (236, 201, 160, 255))
    for r, (cat, ids) in enumerate(cats.items()):
        for c, iid in enumerate(ids):
            im = Image.open(os.path.join(OUT, f'i_{iid}.png'))
            im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.LANCZOS)
            bg.alpha_composite(im, (c * cell + (cell - im.width) // 2, r * cell + (cell - im.height) // 2))
    bg.convert('RGB').save(path)


if __name__ == '__main__':
    main()
