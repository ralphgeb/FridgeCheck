"""Painted items: cuts hand-painted item sheets (sheets/*.png, a grid of items on a transparent background)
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

# sheet: (default category, [(id, size cm[, category])...], flat things lie down (their resting point is the middle), logo boxes to paint out)
SHEETS = {
    'fruit': ('fruit', [('banana', 17), ('pear', 11), ('apple', 10), ('orange', 10), ('strawberry', 10.5),
                        ('watermelon', 15), ('grapes', 13), ('peach', 10), ('cherries', 10.5), ('pineapple', 22)], False, ()),
    'plants': ('plant', [('lily', 34), ('monstera', 34), ('snake', 32), ('fern', 32), ('calathea', 30),
                         ('pilea', 26), ('cactus', 22), ('pothos', 30), ('rubber', 32), ('anthurium', 30)], False, ()),
    'toys': ('toy', [('chick', 24), ('stego', 32), ('trike', 32), ('bunny', 30), ('bear', 30),
                     ('fox', 28), ('whale', 30), ('kitten', 26), ('penguin', 26), ('sheep', 28)], False, ()),
    'tech': ('electronics', [('tablet', 25), ('laptop', 32), ('console', 27), ('tower', 22), ('phone', 15),
                             ('headphones', 20), ('pad', 17), ('switch', 21), ('watch', 10.5), ('earbuds', 10.5)], False,
             [(1277, 211, 1306, 254), (1726, 264, 1760, 298), (806, 1098, 844, 1131)]),
    'clocks': ('clock', [('wood', 14), ('alarm', 16), ('carriage', 18), ('cat', 14), ('mantel', 20),
                         ('round', 14), ('tv', 16), ('porcelain', 18), ('brass', 16), ('cuckoo', 20)], False, ()),
    'sports': ('ball', [('basketball', 22), ('football', 26), ('soccer', 21), ('bat', 28), ('racket', 28),
                        ('shuttle', 13.5), ('skate', 30), ('volley', 21), ('dumbbell', 18), ('mitt', 24)], False, ()),
    'tees': ('tees', [('strawberry', 30), ('butterfly', 30), ('rainbow', 30), ('daisy', 30), ('sun', 30),
                         ('cloud', 30), ('heart', 30), ('stripe', 30), ('kitty', 30), ('dots', 30)], True, ()),
    'shirts': ('clothes', [('grey', 32), ('green', 32), ('plaid', 32), ('pocket', 32), ('rugby', 32),
                           ('denim', 32), ('cable', 32), ('sunset', 32), ('hoodie', 32), ('waffle', 32)], True, ()),
    'caps': ('cap', [('navy', 24), ('pink', 24), ('trucker', 24), ('cord', 24), ('star', 24),
                     ('denim', 24), ('mountain', 24), ('daisy', 24), ('shield', 24), ('mint', 24)], False, ()),
    'sneakers': ('shoes', [('max90', 30), ('checker', 30), ('boot', 30), ('jordan', 30), ('stripes', 30),
                           ('chuck', 30), ('n990', 30), ('af1', 30), ('max97', 30), ('docs', 30)], False, ()),
    'playthings': ('playthings', [('rings', 20), ('car', 22), ('train', 26), ('duck', 18), ('robot', 24),
                                  ('blocks', 22), ('xylophone', 30), ('horse', 30), ('top', 16), ('cube', 12)], False, ()),
    'cans': ('drinks', [('cola', 13.5), ('orange', 13.5), ('lemon', 13.5), ('grape', 13.5), ('strawberry', 12),
                        ('peach', 13.5), ('cherry', 13.5), ('melon', 13.5), ('pineapple', 13.5), ('blueberry', 13.5)], False, ()),
    'bags': ('bag', [('hobo', 28), ('tote', 30), ('knot', 30), ('quilted', 26), ('backpack', 32),
                     ('straw', 30), ('satchel', 28), ('bucket', 28), ('bowling', 28), ('canvas', 32)], False, ()),
    'packs': ('packs', [('school', 32), ('duffel', 36), ('sling', 30), ('skate', 32), ('rucksack', 32),
                        ('drawstring', 30), ('waist', 26), ('holdall', 34), ('messenger', 30), ('tech', 32)], False, ()),
    'slippers': ('slippers', [('fluffy', 24), ('bunny', 24), ('cross', 24), ('bear', 24), ('mint', 24),
                              ('daisy', 24), ('rainbow', 24), ('bow', 24), ('slide', 24), ('dots', 24)], False, ()),
    'glasses': ('glasses', [('tortoise', 15.5), ('round', 15.5), ('cateye', 15.5), ('black', 15.5), ('browline', 15.5),
                            ('mint', 15.5), ('aviator', 15.5), ('heart', 15.5), ('beige', 15.5), ('hexagon', 15.5)], False, ()),
    'books': ('book', [('robot', 25), ('tree', 25), ('dragon', 25), ('compass', 25), ('butterfly', 25),
                       ('rocket', 25), ('fox', 25), ('mushroom', 25), ('castle', 25), ('whale', 25)], True, ()),
    # the later kinds: they only join the levels as the game gets harder (see Rooms in Levels.swift)
    'bottles': ('bottle', [('steel', 24), ('sport', 22), ('infuser', 24), ('canteen', 24), ('glass', 22),
                           ('flask', 22), ('fold', 20), ('thermos', 28), ('jug', 30), ('tumbler', 26)], False, ()),
    'beach': ('beach', [('frisbee', 22), None, ('flamingo', 32), ('ball', 26), ('bucket', 22),
                        ('snorkel', 26), ('umbrella', 40), ('flipflops', 24), ('hat', 30), ('towel', 30)], False, ()),
    'food': ('food', [('spaghetti', 18), ('burger', 14), ('pizza', 20), ('sushi', 24), ('ramen', 20),
                      ('taco', 16), ('fries', 15), ('hotdog', 20), ('dumplings', 20), ('sandwich', 16)], False, ()),
    'cleaning': ('cleaning', [('detergent', 28), ('powder', 24), ('pods', 22), ('softener', 28), ('dish', 24),
                              ('spray', 26), ('wool', 26), ('jug', 28), ('pouch', 24), ('beads', 20)], False, ()),
    'icecream': ('icecream', [('sundae', 18), ('popsicle', 16), ('cone', 20), ('softserve', 18), ('sandwich', 14),
                              ('bar', 16), ('tub', 14), ('bowl', 16), ('rocket', 18), ('split', 22)], False, ()),
    # Ralph's second batch: each kind belongs to the rooms it would really be left in (see `own`/`cats` in Levels.swift)
    'soaps': ('soap', [('lavender', 10.5), ('honey', 10.5), ('charcoal', 10.5), ('rose', 10.5), ('orange', 10.5),
                       ('oval', 10.5), ('coffee', 10.5), ('mint', 10.5), ('swirl', 10.5), ('olive', 10.5)], False, ()),
    'candles': ('candle', [('jar', 12), ('stick', 22), ('pillar', 15), ('tealight', 10.5), ('lotus', 15),
                           ('tin', 11.5), ('birthday', 12), ('bubble', 11), ('beeswax', 15), ('glass', 11)], False, ()),
    'pencils': ('pencil', [('yellow', 17), ('pen', 15), ('red', 17), ('blue', 17), ('carpenter', 17),
                           ('duo', 17), ('star', 17), ('wood', 15), ('black', 17), ('teal', 16)], False, ()),
    'socks': ('socks', [('nordic', 22), ('sport', 24), ('argyle', 24), ('frill', 18), ('ankle', 18),
                        ('cable', 26), ('dots', 22), ('toes', 22), ('fluffy', 22), ('wool', 24)], False, ()),
    'kitchen': ('appliance', [('kettle', 24), ('microwave', 38), ('toaster', 28), ('blender', 34), ('coffee', 32),
                              ('mixer', 34), ('board', 34), ('pots', 30), ('rack', 34), ('timer', 11)], False, ()),
    'pastries': ('pastry', [('croissant', 14), ('roll', 12), ('bread', 20), ('muffin', 11), ('cookie', 10.5),
                            ('bagel', 12), ('pretzel', 14), ('danish', 12), ('chocolate', 14), ('scone', 12)], False, ()),
    'mugs': ('mug', [('teal', 11), ('enamel', 11), ('pottery', 12), ('glass', 12), ('travel', 16),
                     ('cat', 12), ('diner', 11), ('red', 12), ('copper', 12), ('knit', 11)], False, ()),
    'bowls': ('bowl', [('blue', 15), ('wood', 15), ('wave', 14), ('steel', 16), ('glass', 15),
                       ('tea', 12), ('flower', 11), ('footed', 14), ('enamel', 15), ('clay', 16)], False, ()),
    'pjgirl': ('pjgirl', [('flowers', 32), ('moons', 32), ('unicorn', 32), ('dots', 32), ('kitty', 32),
                          ('strawberry', 32), ('butterfly', 28), ('gingham', 32), ('hearts', 32), ('bunny', 34)], True, ()),
    # the superhero shield pyjamas are left out (someone else's character)
    'pjboy': ('pjboy', [('stripes', 32), ('space', 32), ('dino', 32), ('plaid', 32), ('football', 32),
                        None, ('forest', 32), ('anchor', 28), ('trucks', 32), ('bear', 34)], True, ()),
    'pants': ('pants', [('jeans', 28), ('chino', 28), ('jogger', 28), ('cargo', 28), ('cord', 28),
                        ('denim', 32), ('sweat', 32), ('sand', 32), ('maroon', 32), ('olive', 32)], True, ()),
    'hoodies': ('hoodie', [('grey', 30), ('navy', 30), ('yellow', 30), ('maroon', 30), ('olive', 30),
                           ('teal', 32), ('orange', 32), ('black', 32), ('lilac', 32), ('red', 32)], True, ()),
    'teatowels': ('towel', [('gingham', 26), ('linen', 26), ('waffle', 26), ('rooster', 26), ('herring', 26),
                            ('terry', 26), ('olive', 26), ('tartan', 26), ('dots', 22), ('hanging', 22)], True, ()),
    'remotes': ('remote', [('stream', 18), ('tv', 20), ('cable', 21), ('aircon', 16), ('sound', 15),
                           ('white', 18), ('stick', 16), ('fan', 14), ('key', 11), ('silver', 18)], True, ()),
    'utensils': ('utensil', [('whisk', 26), ('spoon', 28), ('spatula', 26), ('ladle', 30), ('turner', 30),
                             ('pin', 36), ('masher', 26), ('press', 18), ('peeler', 16), ('tongs', 26)], True, ()),
    'juices': ('juice', [('orange', 18), ('apple', 18), ('berry', 18), ('green', 18), ('tropical', 18),
                         ('pomegranate', 18), ('grapefruit', 18), ('tomato', 18), ('smoothie', 18), ('lemon', 18)], False, ()),
}
FLAT_TH = {'book': 3, 'clothes': 5, 'tees': 5, 'pjgirl': 5, 'pjboy': 5, 'pants': 5, 'hoodie': 6, 'towel': 3}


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


def erase(im, boxes):
    """Paints over small marks (brand logos) by blending across from the surface on either side, row by row."""
    a = np.asarray(im).astype(float).copy()
    for x0, y0, x1, y1 in boxes:
        for y in range(y0, y1):
            l, r = a[y, x0 - 3:x0].mean(0), a[y, x1:x1 + 3].mean(0)
            for x in range(x0, x1):
                t = (x - x0 + 0.5) / (x1 - x0)
                a[y, x] = l * (1 - t) + r * t
    return Image.fromarray(a.astype(np.uint8), 'RGBA')


def cut(path, logos=()):
    """Returns the items on a transparent sheet as RGBA pictures, in reading order (their own transparency, untouched)."""
    im = Image.open(path).convert('RGBA')
    if logos:
        im = erase(im, logos)
    alpha = im.getchannel('A')
    # find the separate items on a small copy; grow a little so a whisker or tail tip stays with its owner
    small = alpha.resize((im.width // 6, im.height // 6)).filter(ImageFilter.MaxFilter(3))
    obj = np.asarray(small) > 40
    lab, n = label(obj)
    boxes = []
    for k in range(1, n + 1):
        ys, xs = np.nonzero(lab == k)
        if len(ys) > 120:
            boxes.append((ys.min() * 6, ys.max() * 6 + 6, xs.min() * 6, xs.max() * 6 + 6, k))
    boxes.sort(key=lambda b: ((b[0] + b[1]) / 2 > im.height / 2, b[2]))
    items = []
    for y0, y1, x0, x1, k in boxes:
        own = Image.fromarray(((lab == k) * 255).astype(np.uint8)).resize(im.size, Image.NEAREST).filter(ImageFilter.MaxFilter(9))
        a = np.minimum(np.asarray(alpha), np.asarray(own))
        pic = im.copy()
        pic.putalpha(Image.fromarray(a))
        pic = pic.crop((max(0, x0 - 12), max(0, y0 - 12), min(im.width, x1 + 12), min(im.height, y1 + 12)))
        items.append(pic.crop(pic.getbbox()))
    return items


def rooms():
    """Ralph's painted rooms replace the drawn ones (same layout, so the spots still fit)."""
    for r in ('living', 'brother', 'sister', 'diwan', 'kitchen', 'courtyard', 'bedroom', 'beach', 'bathroom', 'liwan'):
        src = os.path.join(HERE, 'sheets', f'room_{r}.jpg')
        dst = os.path.join(OUT, f'room_{r}.jpg')
        if os.path.exists(src):
            size = Image.open(dst).size if os.path.exists(dst) else (2280, 2556)
            Image.open(src).convert('RGB').resize(size, Image.LANCZOS).save(dst, quality=90)
            print('room', r, size)


def main():
    path = os.path.join(OUT, 'items.json')
    manifest = json.load(open(path))
    # the painted ones replace the drawn ones, in every category they cover
    cats = {d for d, _, _, _ in SHEETS.values()}   # 'games' keeps its drawn consoles too, so there are enough designs
    for iid in list(manifest):   # only the painted designs are used now
        manifest.pop(iid)
        f = os.path.join(OUT, f'i_{iid}.png')
        if os.path.exists(f):
            os.remove(f)
    for sheet, (cat, names, flat, logos) in SHEETS.items():
        pics = cut(os.path.join(HERE, 'sheets', f'{sheet}.png'), logos)
        assert len(pics) == len(names), f'{sheet}: found {len(pics)} items, expected {len(names)}'
        for pic, entry in zip(pics, names):
            if entry is None:        # a design Ralph doesn't want used
                continue
            name, cm = entry[0], entry[1]
            c = entry[2] if len(entry) > 2 else cat
            iid = f'{sheet}_{name}'
            k = cm / max(pic.width, pic.height)                # cm per sheet pixel
            w_cm, h_cm = pic.width * k, pic.height * k
            pic = pic.resize((max(1, round(w_cm * PX_PER_CM)), max(1, round(h_cm * PX_PER_CM))), Image.LANCZOS)
            pic.save(os.path.join(OUT, f'i_{iid}.png'), optimize=True)
            # standing things rest on the middle of their bottom edge; flat ones (books) on the middle of what you see
            manifest[iid] = {'cat': c, 'w': round(w_cm, 2), 'h': round(h_cm, 2), 'ax': round(w_cm / 2, 2),
                             'ay': round(h_cm * (0.6 if flat else 0.94), 2), 'th': FLAT_TH.get(c, 0) if flat else 0}
        print(sheet, len(pics), 'items')
    json.dump(manifest, open(path, 'w'), ensure_ascii=False, indent=0)


if __name__ == '__main__':
    main()
    rooms()
