"""Painted items: cuts hand-painted item sheets (sheets/*.png, a grid of items on a plain background)
into single pictures, sizes them in real centimetres and adds them to items.json.

Each sheet lists its items in reading order (left to right, top row first) as (id, size in cm).
A category listed here replaces the code-drawn items of that category.
python3 painted.py   (run after render.py)"""
import json, os
import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(__file__)
OUT = os.path.join(HERE, '..', 'Sources', 'ArtOut')
PX_PER_CM = 12

SHEETS = {
    'fruit': ('fruit', [('banana', 17), ('pear', 11), ('apple', 10), ('orange', 10), ('strawberry', 10.5),
                        ('watermelon', 15), ('grapes', 13), ('peach', 10), ('cherries', 10.5), ('pineapple', 22)]),
    'plants': ('plant', [('lily', 34), ('monstera', 34), ('snake', 32), ('fern', 32), ('calathea', 30),
                         ('pilea', 26), ('cactus', 22), ('pothos', 30), ('rubber', 32), ('anthurium', 30)]),
    'toys': ('toy', [('chick', 24), ('stego', 32), ('trike', 32), ('bunny', 30), ('bear', 30),
                     ('fox', 28), ('whale', 30), ('kitten', 26), ('penguin', 26), ('sheep', 28)]),
}


def label(mask):
    """Connected areas of a boolean image (4-neighbour), as an int image. Small and dependency-free."""
    h, w = mask.shape
    lab = np.zeros((h, w), np.int32)
    n = 0
    ys, xs = np.nonzero(mask)
    for y0, x0 in zip(ys, xs):
        if lab[y0, x0]:
            continue
        n += 1
        stack = [(y0, x0)]
        lab[y0, x0] = n
        while stack:
            y, x = stack.pop()
            for yy, xx in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                if 0 <= yy < h and 0 <= xx < w and mask[yy, xx] and not lab[yy, xx]:
                    lab[yy, xx] = n
                    stack.append((yy, xx))
    return lab, n


def bg_like(a, bg, tol):
    """Pixels that look like the plain sheet or the soft grey glow round each item."""
    sat = a.max(-1) - a.min(-1)
    return (np.abs(a - bg).max(-1) < tol) & (sat < 34)


def cut(path, tol=40, shave=5):
    """Returns the items on a sheet as RGBA pictures, in reading order."""
    im = Image.open(path).convert('RGB')
    A = np.asarray(im).astype(float)
    bg = np.median(np.r_[A[:20].reshape(-1, 3), A[-20:].reshape(-1, 3)], 0)
    # find the items on a small copy: whatever isn't sheet or glow, grown a little so bits join up
    small = np.asarray(im.resize((im.width // 6, im.height // 6))).astype(float)
    obj = ~bg_like(small, bg, tol)
    obj = np.asarray(Image.fromarray((obj * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3))) > 0
    lab, n = label(obj)
    boxes = []
    for k in range(1, n + 1):
        ys, xs = np.nonzero(lab == k)
        if len(ys) > 120:
            boxes.append((ys.min() * 6, ys.max() * 6 + 6, xs.min() * 6, xs.max() * 6 + 6))
    boxes.sort(key=lambda b: ((b[0] + b[1]) / 2 > A.shape[0] / 2, b[2]))
    items = []
    for y0, y1, x0, x1 in boxes:
        y0, x0 = max(0, y0 - 10), max(0, x0 - 10)
        y1, x1 = min(A.shape[0], y1 + 10), min(A.shape[1], x1 + 10)
        a = A[y0:y1, x0:x1]
        back = bg_like(a, bg, tol)
        # sheet-coloured areas: the outside, and holes inside the item (between stems...) if they're big
        bl, bn = label(np.asarray(Image.fromarray((back * 255).astype(np.uint8)).resize((a.shape[1] // 2, a.shape[0] // 2))) > 127)
        edge = set(np.unique(np.r_[bl[0], bl[-1], bl[:, 0], bl[:, -1]])) - {0}
        keep_back = np.isin(bl, list(edge))
        # a hole only counts as sheet if it really is the sheet's colour (a grey kitten is grey too)
        half = np.asarray(Image.fromarray(a.astype(np.uint8)).resize((a.shape[1] // 2, a.shape[0] // 2))).astype(float)
        sizes = np.bincount(bl.ravel())
        for k in range(1, bn + 1):
            if k in edge or sizes[k] <= 25:
                continue
            sel = bl == k
            if np.abs(half[sel].mean(0) - bg).max() < 18 and half[sel].std(0).max() < 14 and half[sel].std(0).max() > -1 and (half[sel].max(-1) - half[sel].min(-1)).mean() < 14:
                keep_back |= sel
        mask = Image.fromarray(((~keep_back) * 255).astype(np.uint8)).resize((a.shape[1], a.shape[0]), Image.NEAREST)
        # shave off the soft glow ring, then soften the edge
        mask = mask.filter(ImageFilter.MinFilter(2 * shave + 1)).filter(ImageFilter.GaussianBlur(1.0))
        pic = Image.fromarray(a.astype(np.uint8))
        pic.putalpha(mask)
        items.append(pic.crop(pic.getbbox()))
    return items


def main():
    path = os.path.join(OUT, 'items.json')
    manifest = json.load(open(path))
    for sheet, (cat, names) in SHEETS.items():
        # the painted ones replace the drawn ones
        for iid in [i for i, m in manifest.items() if m['cat'] == cat]:
            manifest.pop(iid)
            f = os.path.join(OUT, f'i_{iid}.png')
            if os.path.exists(f):
                os.remove(f)
        pics = cut(os.path.join(HERE, 'sheets', f'{sheet}.png'))
        assert len(pics) == len(names), f'{sheet}: found {len(pics)} items, expected {len(names)}'
        for pic, (name, cm) in zip(pics, names):
            iid = f'{cat}_{name}'
            k = cm / max(pic.width, pic.height)                # cm per sheet pixel
            w_cm, h_cm = pic.width * k, pic.height * k
            pic = pic.resize((max(1, round(w_cm * PX_PER_CM)), max(1, round(h_cm * PX_PER_CM))), Image.LANCZOS)
            pic.save(os.path.join(OUT, f'i_{iid}.png'), optimize=True)
            # it rests on the middle of its bottom edge (a little up, where its feet or pot base are)
            manifest[iid] = {'cat': cat, 'w': round(w_cm, 2), 'h': round(h_cm, 2), 'ax': round(w_cm / 2, 2), 'ay': round(h_cm * 0.94, 2), 'th': 0}
        print(sheet, len(pics), 'items')
    json.dump(manifest, open(path, 'w'), ensure_ascii=False, indent=0)


if __name__ == '__main__':
    main()
