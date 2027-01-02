"""Three directions for Lamlim's icon, side by side, for Ralph to pick from.
python3 art/logo_options.py  ->  art/logo_options/{a,b,c}.png and a sheet."""
import math, os
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, '..', 'Sources', 'ArtOut')
FONTS = os.path.join(HERE, '..', 'Sources', 'Fonts')
OUT = os.path.join(HERE, 'logo_options')
S = 1024


def grad(top, bottom):
    im = Image.new('RGBA', (S, S))
    d = ImageDraw.Draw(im)
    for y in range(S):
        t = y / (S - 1)
        d.line([(0, y), (S, y)], fill=tuple(int(a + (b - a) * t) for a, b in zip(top, bottom)) + (255,))
    return im


def word(text, font, size, fill, depth=0, depth_col=(0, 0, 0), outline=0, outline_col=(0, 0, 0)):
    """The word drawn big, with an optional solid 3D edge below and an outline, centred in its own image."""
    f = ImageFont.truetype(os.path.join(FONTS, font), size, layout_engine=ImageFont.Layout.RAQM)
    box = f.getbbox(text, direction='rtl' if any('\u0600' <= ch <= '\u06ff' for ch in text) else None)
    w, h = box[2] - box[0], box[3] - box[1]
    pad = outline + depth + 20
    im = Image.new('RGBA', (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    kw = dict(font=f, direction='rtl') if any('\u0600' <= ch <= '\u06ff' for ch in text) else dict(font=f)
    o = (pad - box[0], pad - box[1])
    for k in range(depth, 0, -1):
        d.text((o[0], o[1] + k), text, fill=depth_col, stroke_width=outline, stroke_fill=depth_col, **kw)
    if outline:
        d.text(o, text, fill=outline_col, stroke_width=outline, stroke_fill=outline_col, **kw)
    d.text(o, text, fill=fill, **kw)
    return im


def paste_center(bg, im, cx, cy, shadow=0):
    x, y = int(cx - im.width / 2), int(cy - im.height / 2)
    if shadow:
        sh = Image.new('RGBA', bg.size, (0, 0, 0, 0))
        a = im.split()[3].point(lambda v: v * 90 // 255)
        blk = Image.new('RGBA', im.size, (20, 10, 0, 0)); blk.putalpha(a)
        sh.paste(blk, (x, y + shadow), blk)
        bg.alpha_composite(sh.filter(ImageFilter.GaussianBlur(shadow)))
    bg.alpha_composite(im, (x, y))


def thing(name, height, angle=0):
    im = Image.open(os.path.join(ART, f'i_{name}.png')).convert('RGBA')
    k = height / im.height
    return im.resize((int(im.width * k), int(height)), Image.LANCZOS).rotate(angle, resample=Image.BICUBIC, expand=True)


def option_a():
    """A: the word alone. Big white لملم with a deep 3D edge on a bright turquoise, a thin Sadu band below."""
    bg = grad((38, 200, 190), (8, 120, 124))
    d = ImageDraw.Draw(bg)
    y0 = 800
    d.rectangle((0, y0, S, y0 + 70), fill=(184, 50, 47, 255))
    for i, x in enumerate(range(-40, S + 40, 56)):
        d.polygon([(x, y0 + 60), (x + 28, y0 + 10), (x + 56, y0 + 60)], fill=(255, 255, 255, 255) if i % 2 else (31, 26, 23, 255))
    paste_center(bg, word('لملم', 'Lalezar-Regular.ttf', 430, (255, 255, 255), depth=26, depth_col=(7, 84, 88)), S / 2, 470, shadow=18)
    return bg


def option_b():
    """B: one big friendly thing. A single painted sock pair on a warm yellow, nothing else."""
    bg = grad((255, 214, 92), (255, 160, 60))
    d = ImageDraw.Draw(bg)
    d.ellipse((150, 150, 874, 874), fill=(255, 236, 160, 255))
    paste_center(bg, thing('socks_dots', 640, -12), S / 2, S / 2 + 10, shadow=22)
    return bg


def option_c():
    """C: the word with a few things tumbling around it, on a soft coral."""
    bg = grad((255, 138, 110), (233, 82, 86))
    for name, h, a, x, y in (('mugs_cat', 200, -14, 215, 225), ('socks_argyle', 240, 18, 820, 230),
                             ('juices_orange', 250, 12, 180, 800), ('remotes_tv', 220, -30, 830, 800)):
        paste_center(bg, thing(name, h, a), x, y, shadow=14)
    paste_center(bg, word('لملم', 'Lalezar-Regular.ttf', 380, (255, 244, 214), depth=22, depth_col=(150, 36, 48),
                          outline=10, outline_col=(110, 24, 36)), S / 2, 500, shadow=16)
    return bg


def main():
    os.makedirs(OUT, exist_ok=True)
    ims = []
    for k, f in (('a', option_a), ('b', option_b), ('c', option_c)):
        im = f().convert('RGB')
        im.save(os.path.join(OUT, f'{k}.png'))
        ims.append(im)
    # a sheet: each option big, with the rounded iPhone mask, and small as on a home screen
    sheet = Image.new('RGB', (3 * 560 + 80, 760), (242, 238, 230))
    d = ImageDraw.Draw(sheet)
    f = ImageFont.truetype(os.path.join(FONTS, 'BalooBhaijaan2.ttf'), 54)
    for i, im in enumerate(ims):
        mask = Image.new('L', (520, 520), 0)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, 519, 519), 118, fill=255)
        x = 40 + i * 560
        sheet.paste(im.resize((520, 520), Image.LANCZOS), (x, 90), mask)
        small = Image.new('L', (120, 120), 0); ImageDraw.Draw(small).rounded_rectangle((0, 0, 119, 119), 27, fill=255)
        sheet.paste(im.resize((120, 120), Image.LANCZOS), (x + 200, 630), small)
        d.text((x + 240, 10), 'ABC'[i], fill=(40, 40, 40), font=f)
    sheet.save(os.path.join(OUT, 'sheet.jpg'), quality=88)
    print('written')


if __name__ == '__main__':
    main()
