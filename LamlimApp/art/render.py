"""Render every item to a trimmed PNG plus a manifest, and make preview sheets.
python3 render.py [sheet-only names...]"""
import json, io, os, sys
import resvg_py
from PIL import Image
from iso import Art
import items  # registers everything

OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut')
SCALE = 4.5


def png(svg):
    data = resvg_py.svg_to_bytes(svg_string=svg)
    return Image.open(io.BytesIO(bytes(data))).convert('RGBA')


def render_item(fn):
    a = Art()
    fn(a)
    size = 200
    im = png(a.svg(size, SCALE, (-size / 2, -size * 0.7, size, size)))
    box = im.getbbox()
    im = im.crop(box)
    # where the item's base point (0,0) sits inside the trimmed image, in points
    ox = (size / 2 * SCALE - box[0]) / SCALE
    oy = (size * 0.7 * SCALE - box[1]) / SCALE
    return im, ox, oy


def main():
    os.makedirs(OUT, exist_ok=True)
    manifest = {}
    for iid, (cat, fn) in items.REGISTRY.items():
        im, ox, oy = render_item(fn)
        im.save(os.path.join(OUT, f'i_{iid}.png'), optimize=True)
        manifest[iid] = {'cat': cat, 'w': round(im.width / SCALE, 2), 'h': round(im.height / SCALE, 2), 'ax': round(ox, 2), 'ay': round(oy, 2)}
    with open(os.path.join(OUT, 'items.json'), 'w') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=0)
    sheet(manifest)
    print(len(manifest), 'items')


def sheet(manifest):
    cats = {}
    for iid, m in manifest.items():
        cats.setdefault(m['cat'], []).append(iid)
    cell = int(110 * SCALE // 2)
    cols = max(len(v) for v in cats.values())
    W, H = cols * cell, len(cats) * cell
    bg = Image.new('RGBA', (W, H), (247, 226, 196, 255))
    for r, (cat, ids) in enumerate(cats.items()):
        for c, iid in enumerate(ids):
            im = Image.open(os.path.join(OUT, f'i_{iid}.png'))
            im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
            bg.alpha_composite(im, (c * cell + (cell - im.width) // 2, r * cell + (cell - im.height) // 2))
    bg.convert('RGB').save('/tmp/claude-0/s/405854078159/scratchpad/items_sheet.png')


if __name__ == '__main__':
    main()
