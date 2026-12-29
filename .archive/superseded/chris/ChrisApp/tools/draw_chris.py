"""Draws Chris, the app's cartoon character, and the app icon.

    python3 draw_chris.py <character.png> <icon.png>

Everything is drawn 4x larger and scaled down, for smooth edges.
"""
import sys
from PIL import Image, ImageDraw, ImageFilter

K = 4  # supersampling


def chris(size=1024):
    S = size * K
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    u = S / 100.0  # 1 unit = 1% of the canvas

    def box(x0, y0, x1, y1):
        return (x0 * u, y0 * u, x1 * u, y1 * u)

    skin, skin_dark = (244, 196, 158), (226, 168, 128)
    hair, hair_hi = (74, 46, 31), (110, 72, 50)
    shirt, shirt_dark = (92, 108, 255), (72, 86, 220)
    ink = (52, 36, 30)

    # shoulders and t-shirt
    d.rounded_rectangle(box(16, 76, 84, 112), radius=18 * u, fill=shirt)
    d.ellipse(box(39, 70, 61, 82), fill=shirt_dark)            # collar shadow
    # neck
    d.rounded_rectangle(box(42, 60, 58, 78), radius=6 * u, fill=skin_dark)
    d.ellipse(box(42, 72, 58, 80), fill=skin_dark)
    # ears
    d.ellipse(box(23, 40, 33, 54), fill=skin_dark)
    d.ellipse(box(67, 40, 77, 54), fill=skin_dark)
    # head
    d.rounded_rectangle(box(27, 20, 73, 70), radius=21 * u, fill=skin)
    # hair: a full top with a big swoopy quiff to one side
    d.rounded_rectangle(box(25, 14, 75, 36), radius=12 * u, fill=hair)
    d.ellipse(box(25, 24, 33, 46), fill=hair)                    # left sideburn
    d.ellipse(box(67, 24, 75, 46), fill=hair)                    # right sideburn
    d.polygon([(30 * u, 20 * u), (52 * u, 4 * u), (74 * u, 12 * u), (70 * u, 26 * u), (40 * u, 28 * u)], fill=hair)
    d.ellipse(box(44, 3, 72, 22), fill=hair)                     # the quiff
    d.arc(box(48, 6, 70, 22), start=200, end=320, fill=hair_hi, width=int(1.6 * u))
    # fringe edge, so the forehead shows under the hair
    d.chord(box(31, 25, 69, 41), start=180, end=360, fill=skin)
    d.rectangle(box(31, 33, 69, 41), fill=skin)
    # eyebrows
    d.arc(box(34, 35, 45, 41), start=200, end=340, fill=hair, width=int(1.8 * u))
    d.arc(box(55, 35, 66, 41), start=200, end=340, fill=hair, width=int(1.8 * u))
    # eyes with a sparkle
    for cx in (40, 60):
        d.ellipse(box(cx - 3.2, 42, cx + 3.2, 50), fill=ink)
        d.ellipse(box(cx - 1.2, 43.2, cx + 0.8, 45.4), fill=(255, 255, 255))
    # cheeks
    blush = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    bd = ImageDraw.Draw(blush)
    bd.ellipse(box(31, 50, 39, 56), fill=(255, 120, 130, 110))
    bd.ellipse(box(61, 50, 69, 56), fill=(255, 120, 130, 110))
    blush = blush.filter(ImageFilter.GaussianBlur(1.2 * u))
    img = Image.alpha_composite(img, blush)
    d = ImageDraw.Draw(img)
    # nose
    d.arc(box(47, 46, 53, 53), start=20, end=160, fill=skin_dark, width=int(1.2 * u))
    # big happy smile
    d.chord(box(41, 51, 59, 63), start=0, end=180, fill=(150, 50, 60))
    d.chord(box(43.5, 51.5, 56.5, 56), start=0, end=180, fill=(255, 255, 255))   # teeth
    d.ellipse(box(45, 58, 55, 63.5), fill=(240, 110, 120))                         # tongue
    return img.resize((size, size), Image.LANCZOS)


def rainbow_bg(size, vertical=True):
    """Soft pride gradient: red, orange, yellow, green, blue, violet, softened toward white."""
    cols = [(255, 92, 92), (255, 163, 72), (255, 214, 80), (88, 204, 128), (76, 150, 255), (160, 96, 240)]
    img = Image.new("RGB", (size, size))
    px = img.load()
    n = len(cols) - 1
    for y in range(size):
        t = y / (size - 1) * n
        i = min(int(t), n - 1)
        f = t - i
        c = [cols[i][k] + (cols[i + 1][k] - cols[i][k]) * f for k in range(3)]
        c = tuple(int(v * 0.82 + 255 * 0.18) for v in c)
        for x in range(size):
            px[x, y] = c
    return img


if __name__ == "__main__":
    character_out = sys.argv[1] if len(sys.argv) > 1 else "chris.png"
    icon_out = sys.argv[2] if len(sys.argv) > 2 else "icon.png"
    c = chris(1024)
    c.save(character_out)
    icon = rainbow_bg(1024).convert("RGBA")
    face = chris(900)
    icon.alpha_composite(face, (62, 150))
    icon.convert("RGB").save(icon_out)   # App Store icons must have no transparency
