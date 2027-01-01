"""The rooms: drawn once as a background, with the surfaces items can rest on.

Everything is in centimetres, so furniture and items share one real scale.
World: x runs along the right wall, y along the left wall, z up; the back corner is (0, 0, 0).
The picture is VIEW_W x VIEW_H points, ZOOM points per cm, with the corner at CORNER.
"""
import math, json, io, os, random
import resvg_py
from PIL import Image
from iso import Art, P, C, shade, ink, rounded_rect, circle_pts, convex_hull

VIEW_W, VIEW_H = 760, 852
ZOOM = 2.0
CORNER = (380, 220)                       # where the back corner of the floor sits in the picture
VIEW_X, VIEW_Y = -CORNER[0] / ZOOM, -CORNER[1] / ZOOM
WALL_H = 320
ITEM_SCALE = 1.12                          # items show this much larger than life, like toys in a dolls' house
OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut')
ROOMS = {}
LW = 0.55                                 # outline width in cm (1.2 points in the picture)


def room(rid):
    def deco(fn):
        ROOMS[rid] = fn
        return fn
    return deco


class Room:
    def __init__(self):
        self.a = Art()
        self.a.lw = LW
        self.surfaces = []
        self.blocks = []

    def block(self, x0, x1, y0, y1, top):
        """Solid furniture: nothing may be left behind or under it where it would hide (the room is one flat picture)."""
        self.blocks.append({'x0': x0, 'x1': x1, 'y0': y0, 'y1': y1, 'top': top})

    def spot(self, name, x0, x1, y0, y1, z, axis='x', rows=1, w=1.0, max_w=0, max_h=0, small=False):
        """A place things can be left: a strip (or a few rows) on a surface, lined up along one wall's direction.
        max_w / max_h limit the size of what fits (inside a cubby), in picture centimetres."""
        self.surfaces.append({'name': name, 'x0': x0, 'x1': x1, 'y0': y0, 'y1': y1, 'z': z, 'w': w,
                              'axis': axis, 'rows': rows, 'maxW': max_w, 'maxH': max_h, 'small': small})


def blur(a, sd):
    gid = a.uid('blur')
    a.defs.append(f'<filter id="{gid}" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="{sd}"/></filter>')
    return gid


def soft(a, pts3, col='#3a2010', op=0.2, sd=3):
    """A blurred patch, for shadows and light."""
    gid = blur(a, sd)
    d = 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in (P(*p) for p in pts3)) + ' Z'
    a.raw(f'<path d="{d}" fill="{col}" opacity="{op}" filter="url(#{gid})"/>')


def contact(r, x0, y0, w, d, op=0.22, grow=4):
    """The soft dark patch where furniture meets the floor."""
    soft(r.a, [(x0 - 1, y0 - 1, 0), (x0 + w + grow, y0 - 1, 0), (x0 + w + grow, y0 + d + grow, 0), (x0 - 1, y0 + d + grow, 0)], op=op, sd=3)


# ---------- the shell ----------

def shell(r, left_wall, right_wall, floor, skirting='#fbf6ee', seed=3):
    a = r.a
    big = 520
    rnd = random.Random(seed)
    gl = a.grad([(0, shade(left_wall, 1.06)), (1, shade(left_wall, 0.97))], 0, 0, 0, 1)
    gr = a.grad([(0, shade(right_wall, 1.06)), (1, shade(right_wall, 0.97))], 0, 0, 0, 1)
    a.face([(0, 0, 0), (0, big, 0), (0, big, WALL_H), (0, 0, WALL_H)], gl, None)
    a.face([(0, 0, 0), (big, 0, 0), (big, 0, WALL_H), (0, 0, WALL_H)], gr, None)
    # floorboards: 14 cm boards running along x, each a slightly different tone, joints staggered
    a.face([(0, 0, 0), (big, 0, 0), (big, big, 0), (0, big, 0)], floor, None)
    bw = 14
    for k in range(int(big / bw) + 1):
        y = k * bw
        x = -((k * 47) % 110)
        while x < big:
            ln = 110
            tone = shade(floor, 1 + rnd.uniform(-0.035, 0.035))
            x0, x1 = max(0, x), min(big, x + ln)
            if x1 > x0:
                a.face([(x0, y, 0), (x1, y, 0), (x1, y + bw, 0), (x0, y + bw, 0)], tone, shade(floor, 0.86), 0.45)
            x += ln
    # light falling into the room
    soft(a, [(30, 30, 0), (260, 30, 0), (300, 230, 0), (60, 260, 0)], '#fff4d8', 0.18, 16)
    # skirting boards and the shadow along the bottom of the walls
    soft(a, [(0, 0, 0), (big, 0, 0), (big, 6, 0), (6, 6, 0), (6, big, 0), (0, big, 0)], op=0.18, sd=3)
    a.box(-2, 0, 0, 2.6, big, 9, skirting, bevel=False)
    a.box(0, -2, 0, big, 2.6, 9, skirting, bevel=False)
    a.line3([(0, 0, 9), (0, 0, WALL_H)], shade(right_wall, 0.82), 0.8)


# ---------- wall things ----------

def on_wall(a, wall, u0, z0, fn):
    """Draw a flat picture onto a wall. u runs away from the corner, v runs down from height z0."""
    if wall == 'left':
        ox, oy = P(0.4, u0, z0)
        tr = f'matrix({-C:.5f} 0.5 0 1 {ox:.2f} {oy:.2f})'
    else:
        ox, oy = P(u0, 0.4, z0)
        tr = f'matrix({C:.5f} 0.5 0 1 {ox:.2f} {oy:.2f})'
    a.group(fn, tr)


def window(r, wall, u0, z0, w, h, frame='#fbf7f0', curtain='#f2b84b', sky=('#86cdee', '#d9f2fa')):
    a = r.a

    def draw(s):
        s.lw = LW
        # frame with a deep sill
        s.poly([(-5, -5), (w + 5, -5), (w + 5, h + 5), (-5, h + 5)], frame, ink(frame))
        g = s.grad([(0, sky[0]), (1, sky[1])], 0, 0, 0, 1)
        s.poly([(0, 0), (w, 0), (w, h), (0, h)], g, ink(frame))
        # outside: clouds, a palm, a far tower
        s.ellipse(w * 0.7, h * 0.24, 10, 5, '#ffffff', None, op=0.95)
        s.ellipse(w * 0.79, h * 0.27, 8, 4, '#ffffff', None, op=0.95)
        s.poly([(w * 0.2 - 3, h), (w * 0.2 - 2, h * 0.35), (w * 0.2, h * 0.28), (w * 0.2 + 2, h * 0.35), (w * 0.2 + 3, h)], '#b3cfdd', None)
        s.path(f'M{w * 0.82:.1f},{h:.1f} q-2,-{h * 0.32:.1f} 3,-{h * 0.5:.1f}', 'none', '#8b5e34', 2.2)
        px, py = w * 0.82 + 3, h * 0.5
        for ang in (-160, -120, -75, -35, -100):
            t = math.radians(ang)
            s.path(f'M{px:.1f},{py:.1f} q{math.cos(t) * 8:.1f},{math.sin(t) * 8 - 4:.1f} {math.cos(t) * 15:.1f},{math.sin(t) * 8 + 6:.1f}', 'none', '#4f9a3a', 2.6)
        # glazing bars
        s.line([(w / 2, 0), (w / 2, h)], frame, 3)
        s.line([(0, h * 0.42), (w, h * 0.42)], frame, 3)
        s.line([(4, h - 4), (w * 0.35, h * 0.55)], '#ffffff', 1.6, 0.45)
        # sill
        s.poly([(-9, h + 3), (w + 9, h + 3), (w + 9, h + 8), (-9, h + 8)], shade(frame, 0.95), ink(frame))
        # curtains and rod
        for side in (-1, 1):
            x0 = -22 if side < 0 else w + 4
            pts = [(x0, -16), (x0 + 18, -16), (x0 + (14 if side < 0 else 8), h * 0.5), (x0 + 18, h + 26), (x0, h + 26)]
            if side > 0:
                pts = [(x0, -16), (x0 + 18, -16), (x0 + 18, h + 26), (x0, h + 26), (x0 + 4, h * 0.5)]
            gc = s.grad([(0, shade(curtain, 1.1)), (0.5, curtain), (1, shade(curtain, 0.88))])
            s.poly(pts, gc, ink(curtain))
            for k in (5, 11):
                s.line([(x0 + k, -14), (x0 + k + side * 1.5, h + 24)], shade(curtain, 0.82), 0.7)
            s.line([(x0 + 2, h * 0.52), (x0 + 16, h * 0.52)], shade(curtain, 0.7), 1.4)
        s.line([(-28, -17), (w + 28, -17)], '#8a5a32', 2)
        for x in (-29, w + 29):
            s.ellipse(x, -17, 2.4, 2.4, '#d9a43a', ink('#d9a43a'))
    on_wall(a, wall, u0, z0 + h, draw)


def frame_pic(r, wall, u0, z0, w, h, draw, border='#ffffff'):
    a = r.a

    def d(s):
        s.lw = LW
        s.poly([(-2, -2), (w + 2, -2), (w + 2, h + 2), (-2, h + 2)], '#3a2a22', None, op=0.12)
        s.poly([(0, 0), (w, 0), (w, h), (0, h)], border, ink('#c9b8a6'))
        draw(s)
    on_wall(a, wall, u0, z0 + h, d)


def wall_shelf(r, wall, u0, z0, w, things):
    """A floating shelf with small decorations on it."""
    a = r.a
    if wall == 'right':
        a.box(u0, 0, z0, w, 16, 3, '#e3a668')
        things(u0, 8, z0 + 3)
    else:
        a.box(0, u0, z0, 16, w, 3, '#e3a668')
        things(8, u0, z0 + 3)


# ---------- furniture ----------

def wood(a, x, y, z, w, d, h, col, **k):
    a.box(x, y, z, w, d, h, col, **k)


def bed(r, x0, y0, w, d, frame='#d79a5e', sheet='#fbf7f0', blanket='#2f9a5e', pillow='#ffffff', pattern='pitch', head='y'):
    """A bed with its long side against the left wall: x0..x0+w across, y0..y0+d along. Headboard at the back (y0)."""
    a = r.a
    contact(r, x0, y0, w, d, 0.28)
    # base and headboard
    wood(a, x0, y0, 0, w, 6, 70, frame)                              # headboard
    a.face([(x0 + 8, y0 + 6.05, 30), (x0 + w - 8, y0 + 6.05, 30), (x0 + w - 8, y0 + 6.05, 62), (x0 + 8, y0 + 6.05, 62)], shade(frame, 1.08))
    a.rbox(x0 - 3, y0 - 1, 70, w + 6, 8, 4, shade(frame, 0.95), r=2)
    for lx, ly in ((x0 + 2, y0 + d - 7), (x0 + w - 7, y0 + d - 7)):
        wood(a, lx, ly, 0, 5, 5, 12, shade(frame, 0.9))
    wood(a, x0, y0 + 6, 12, w, d - 6, 18, frame)                     # frame rails
    # mattress
    a.rbox(x0 + 2, y0 + 7, 30, w - 4, d - 9, 14, sheet, r=5)
    # pillow
    a.rbox(x0 + 14, y0 + 12, 44, w - 28, 34, 9, pillow, r=8)
    a.line3([(x0 + 22, y0 + 29, 53.2), (x0 + w - 22, y0 + 29, 53.2)], shade(pillow, 0.85), 0.6)
    # blanket over the lower part, with the sheet folded back over it
    by = y0 + 56
    a.rbox(x0, by, 29, w, y0 + d - by + 1, 17, blanket, r=4)
    a.rbox(x0 + 1, by - 2, 44.5, w - 2, 13, 2, sheet, r=3)

    def deco(s):
        ww, dd = w, y0 + d - by - 12
        if pattern == 'pitch':
            s.poly([(6, 4), (ww - 6, 4), (ww - 6, dd - 4), (6, dd - 4)], 'none', '#ffffff', 1.1, 0.9)
            s.line([(6, dd / 2), (ww - 6, dd / 2)], '#ffffff', 1.1, 0.9)
            s.ellipse(ww / 2, dd / 2, 13, 13, 'none', '#ffffff', 1.1, 0.9)
            s.poly([(ww / 2 - 18, dd - 4), (ww / 2 + 18, dd - 4), (ww / 2 + 18, dd - 22), (ww / 2 - 18, dd - 22)], 'none', '#ffffff', 1.1, 0.9)
            for k in range(0, int(dd), 24):
                s.poly([(2, k), (ww - 2, k), (ww - 2, k + 12), (2, k + 12)], '#ffffff', None, op=0.07)
        elif pattern == 'hearts':
            for i in range(4):
                for j in range(int(dd // 26)):
                    x, y = 12 + i * (ww - 24) / 3, 14 + j * 26 + (i % 2) * 12
                    s.path(f'M{x:.1f},{y + 4:.1f} c-6,-4 -7,-9 -3.5,-10 c2,-0.6 3.5,0.4 3.5,1.8 c0,-1.4 1.5,-2.4 3.5,-1.8 c3.5,1 2.5,6 -3.5,10 Z', '#ffffff', None, op=0.85)
    a.on_top(x0, by + 12, 46, deco)
    # the blanket hangs over the side facing the room
    a.face([(x0 + w, by + 2, 46), (x0 + w, y0 + d - 2, 46), (x0 + w + 1.5, y0 + d - 2, 24), (x0 + w + 1.5, by + 2, 24)], shade(blanket, 0.84), ink(blanket))
    return by


def desk(r, x0, y0, w, d, h, top='#ebb071', legs='#d08b4e', drawers='right'):
    a = r.a
    contact(r, x0, y0, w, d, 0.2)
    th = 4
    # drawer pedestal
    px = x0 + w - 42 if drawers == 'right' else x0 + 2
    for lx, ly in ((x0 + 3, y0 + 3), (x0 + 3, y0 + d - 8), (x0 + w - 8, y0 + 3)) if drawers == 'right' else ((x0 + w - 8, y0 + 3), (x0 + w - 8, y0 + d - 8), (x0 + 3, y0 + 3)):
        wood(a, lx, ly, 0, 5, 5, h - th, legs)
    wood(a, px, y0 + 2, 0, 40, d - 4, h - th, shade(top, 0.96))
    for k in range(3):
        z = 5 + k * 22
        a.face([(px + 3, y0 + d - 1.9, z), (px + 37, y0 + d - 1.9, z), (px + 37, y0 + d - 1.9, z + 19), (px + 3, y0 + d - 1.9, z + 19)], shade(top, 1.05))
        p = P(px + 20, y0 + d - 2, z + 13)
        a.ellipse(p[0], p[1], 3.6, 1.6, '#7a4a28', None)
    if drawers != 'right':
        pass
    # front leg drawn last so it sits in front
    lx = x0 + 3 if drawers == 'right' else x0 + w - 8
    wood(a, lx, y0 + d - 8, 0, 5, 5, h - th, legs)
    wood(a, x0, y0, h - th, w, d, th, top)
    return h


def chair(r, x0, y0, col='#2f78c4', seat='#f4ead8', s=42):
    """A desk chair facing the desk (its back toward the viewer)."""
    a = r.a
    contact(r, x0, y0, s, s, 0.2, 3)
    for lx, ly in ((x0 + 1, y0 + 1), (x0 + s - 5, y0 + 1), (x0 + 1, y0 + s - 5)):
        wood(a, lx, ly, 0, 4, 4, 42, col)
    a.rbox(x0, y0, 42, s, s, 4, col, r=3)
    a.rbox(x0 + 2, y0 + 2, 46, s - 4, s - 4, 4, seat, r=5)
    wood(a, x0 + s - 5, y0 + s - 5, 0, 4, 4, 42, col)
    # back rest on the side nearest the viewer
    for lx in (x0 + 2, x0 + s - 6):
        wood(a, lx, y0 + s - 5, 46, 4, 4, 38, col)
    a.rbox(x0, y0 + s - 6, 70, s, 5, 18, col, r=2)
    a.rbox(x0 + 4, y0 + s - 6.5, 72, s - 8, 2, 13, seat, r=2)


def bookcase(r, x0, y0, w, d, h, col='#fbf7f0', levels=3, fill=None):
    a = r.a
    contact(r, x0, y0, w, d, 0.2)
    a.box(x0, y0, 0, w, d, h, col)
    lh = (h - 6) / levels
    inner = shade(col, 0.84)
    for k in range(levels):
        z = 4 + k * lh
        # the opening of the cubby, seen from the front
        a.face([(x0 + 3, y0 + d + 0.05, z), (x0 + w - 3, y0 + d + 0.05, z), (x0 + w - 3, y0 + d + 0.05, z + lh - 3), (x0 + 3, y0 + d + 0.05, z + lh - 3)], inner, ink(col))
        # the cubby's floor, lit from the front
        a.face([(x0 + 3, y0 + d - 6, z), (x0 + w - 3, y0 + d - 6, z), (x0 + w - 3, y0 + d + 0.06, z), (x0 + 3, y0 + d + 0.06, z)], shade(col, 0.97), None)
        a.face([(x0 + 3, y0 + d + 0.06, z + lh - 3), (x0 + w - 3, y0 + d + 0.06, z + lh - 3), (x0 + w - 3, y0 + d + 0.06, z + lh - 8), (x0 + 3, y0 + d + 0.06, z + lh - 8)], shade(col, 0.72), None, op=0.6)
        if fill:
            fill(k, x0 + 3, y0 + d, z, w - 6, lh - 3)
    return lh


def books_front(r, x0, y, z, span, colors, rnd, max_h=28):
    """Book spines standing in a cubby (drawn on its front opening)."""
    a = r.a
    x = x0 + 2
    while x < x0 + span * 0.62:
        bw = rnd.uniform(3, 5.5)
        bh = rnd.uniform(max_h * 0.65, max_h)
        c = rnd.choice(colors)
        a.face([(x, y + 0.1, z), (x + bw, y + 0.1, z), (x + bw, y + 0.1, z + bh), (x, y + 0.1, z + bh)], c, ink(c))
        a.line3([(x + 0.8, y + 0.12, z + bh * 0.75), (x + bw - 0.8, y + 0.12, z + bh * 0.75)], shade(c, 1.5), 0.6, 0.8)
        x += bw + 0.3
    # one leaning book
    c = rnd.choice(colors)
    a.face([(x + 1, y + 0.1, z), (x + 5, y + 0.1, z), (x + 13, y + 0.1, z + max_h * 0.7), (x + 9, y + 0.1, z + max_h * 0.75)], c, ink(c))


def monitor(r, x0, y0, z, w=52, h=32):
    a = r.a
    a.rbox(x0 + w / 2 - 10, y0 + 6, z, 20, 14, 1.6, '#2b2e38', r=3)
    a.box(x0 + w / 2 - 2.5, y0 + 9, z + 1.6, 5, 3, 13, '#2b2e38')
    a.box(x0, y0 + 10, z + 12, w, 2.6, h, '#23262f')

    def screen(s):
        g = s.grad([(0, '#4b7fe0'), (1, '#8a5bd8')], 0, 0, 1, 1)
        s.poly([(1.6, 1.6), (w - 1.6, 1.6), (w - 1.6, h - 1.6), (1.6, h - 1.6)], g, None)
        s.poly([(3, h - 8), (w * 0.3, h * 0.45), (w * 0.5, h * 0.62), (w * 0.72, h * 0.35), (w - 3, h * 0.55), (w - 3, h - 3), (3, h - 3)], '#5fd690', None, op=0.9)
        s.ellipse(w * 0.75, h * 0.25, 3.5, 3.5, '#ffd166', None)
        s.line([(4, 4), (w * 0.3, 4)], '#ffffff', 1.2, 0.35)
    a.on_left(x0, y0 + 12.6, z + 12 + h, screen)


def table_lamp(r, x, y, z, base='#2b2e38', shade_col='#ffd34d'):
    a = r.a
    a.cyl(x, y, z, 7, 2, base)
    b = P(x, y, z + 2)
    m = (b[0] + 9, b[1] - 26)
    t = (m[0] - 6, m[1] - 12)
    a.line([b, m, t], base, 2.2)
    a.ellipse(m[0], m[1], 2, 2, '#d9a43a', None)
    a.path(f'M{t[0] - 12:.1f},{t[1] + 8:.1f} L{t[0] - 3:.1f},{t[1] - 7:.1f} L{t[0] + 8:.1f},{t[1] - 2:.1f} L{t[0] + 3:.1f},{t[1] + 12:.1f} Z', shade_col, ink(shade_col))
    a.path(f'M{t[0] - 3:.1f},{t[1] - 5:.1f} L{t[0] + 5:.1f},{t[1] - 2:.1f}', 'none', '#ffffff', 1.0, 0.6)


def bedside_lamp(r, x, y, z, col='#f6e3b4', base='#7fb6d6'):
    a = r.a
    a.cone_cyl(x, y, z, 6, 4, 14, base)
    a.cyl(x, y, z + 14, 1.2, 8, '#c9a13b')
    a.cone_cyl(x, y, z + 20, 13, 9, 16, col)
    soft(a, [(x - 30, y - 30, z + 30), (x + 30, y - 30, z + 30), (x + 30, y + 30, z + 30), (x - 30, y + 30, z + 30)], '#fff3c0', 0.18, 10)


def nightstand(r, x0, y0, w=42, d=38, h=50, col='#ebb071'):
    a = r.a
    contact(r, x0, y0, w, d, 0.2)
    for lx, ly in ((x0 + 2, y0 + d - 6), (x0 + w - 6, y0 + d - 6), (x0 + w - 6, y0 + 2)):
        wood(a, lx, ly, 0, 4, 4, 8, shade(col, 0.85))
    a.box(x0, y0, 8, w, d, h - 8, col)
    for k in range(2):
        z = 11 + k * 19
        a.face([(x0 + 3, y0 + d + 0.05, z), (x0 + w - 3, y0 + d + 0.05, z), (x0 + w - 3, y0 + d + 0.05, z + 16), (x0 + 3, y0 + d + 0.05, z + 16)], shade(col, 1.05))
        p = P(x0 + w / 2, y0 + d, z + 9)
        a.ellipse(p[0], p[1], 3.2, 1.5, '#7a4a28', None)


def rug_sadu(r, x0, y0, w, d, main='#b8322f'):
    a = r.a
    soft(a, [(x0, y0, 0), (x0 + w + 2, y0, 0), (x0 + w + 2, y0 + d + 2, 0), (x0, y0 + d + 2, 0)], op=0.14, sd=1.5)
    a.face([(x0, y0, 0.3), (x0 + w, y0, 0.3), (x0 + w, y0 + d, 0.3), (x0, y0 + d, 0.3)], main, ink(main))

    def pattern(s):
        s.lw = LW
        s.poly([(4, 4), (w - 4, 4), (w - 4, d - 4), (4, d - 4)], 'none', '#f3e1bd', 1.0, 0.8)
        for band in (12, d / 2 - 8, d - 28):
            s.poly([(4, band), (w - 4, band), (w - 4, band + 16), (4, band + 16)], '#2a211d', None)
            x = 4
            flip = False
            while x < w - 16:
                if flip:
                    s.poly([(x, band + 2), (x + 14, band + 2), (x + 7, band + 14)], '#f6ecd8', None)
                else:
                    s.poly([(x, band + 14), (x + 14, band + 14), (x + 7, band + 2)], '#e8b04a', None)
                x += 14
                flip = not flip
        for v in (d * 0.3 - 2, d * 0.72 - 6):
            s.path(f'M8,{v} L{w - 8},{v}', 'none', '#f6ecd8', 0.8, 0.7, 'stroke-dasharray="3 2"')
    a.on_top(x0, y0, 0.4, pattern)
    for k in range(int(w // 6)):
        x = x0 + 3 + k * 6
        a.line3([(x, y0 + d, 0.4), (x, y0 + d + 5, 0.4)], '#f3e1bd', 1.1)


def round_rug(r, cx, cy, rad, col='#f7c6da', inner='#fde3ee'):
    a = r.a
    soft(a, [(cx + math.cos(t) * (rad + 1), cy + math.sin(t) * (rad + 1), 0) for t in [i * math.pi / 18 for i in range(37)]], op=0.12, sd=1.5)
    a.poly([P(cx + math.cos(math.radians(t)) * rad, cy + math.sin(math.radians(t)) * rad, 0.3) for t in range(0, 361, 5)], col, ink(col))
    a.poly([P(cx + math.cos(math.radians(t)) * rad * 0.74, cy + math.sin(math.radians(t)) * rad * 0.74, 0.4) for t in range(0, 361, 5)], inner, None)
    for k in range(24):
        t = math.radians(k * 15)
        p = P(cx + math.cos(t) * rad * 0.87, cy + math.sin(t) * rad * 0.87, 0.5)
        a.ellipse(p[0], p[1], 2.6, 1.5, '#ffffff', None, op=0.9)


def beanbag(r, x0, y0, col='#7a4ad6', s=52):
    a = r.a
    contact(r, x0, y0, s, s, 0.25, 2)
    cx, cy = P(x0 + s / 2, y0 + s / 2, 0)
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.38" cy="0.3" r="0.85"><stop offset="0" stop-color="{shade(col, 1.35)}"/>'
                  f'<stop offset="0.55" stop-color="{col}"/><stop offset="1" stop-color="{shade(col, 0.7)}"/></radialGradient>')
    k = s / 32
    a.path(f'M{cx - 30 * k:.1f},{cy:.1f} C{cx - 32 * k:.1f},{cy - 30 * k:.1f} {cx - 8 * k:.1f},{cy - 46 * k:.1f} {cx + 8 * k:.1f},{cy - 40 * k:.1f} '
           f'C{cx + 26 * k:.1f},{cy - 36 * k:.1f} {cx + 32 * k:.1f},{cy - 14 * k:.1f} {cx + 30 * k:.1f},{cy:.1f} C{cx + 26 * k:.1f},{cy + 14 * k:.1f} {cx - 26 * k:.1f},{cy + 14 * k:.1f} {cx - 30 * k:.1f},{cy:.1f} Z',
           f'url(#{gid})', ink(col))
    a.path(f'M{cx - 18 * k:.1f},{cy - 16 * k:.1f} C{cx - 8 * k:.1f},{cy - 7 * k:.1f} {cx + 8 * k:.1f},{cy - 7 * k:.1f} {cx + 18 * k:.1f},{cy - 18 * k:.1f}', 'none', shade(col, 0.72), 1.0)
    a.path(f'M{cx - 20 * k:.1f},{cy - 30 * k:.1f} q8,-6 16,-5', 'none', '#ffffff', 1.6, 0.35)


def plant(r, x0, y0, z=0, pot='#d9774b', s=1.0):
    a = r.a
    if z == 0:
        contact(r, x0 - 12 * s, y0 - 12 * s, 24 * s, 24 * s, 0.2, 2)
    a.cone_cyl(x0, y0, z, 10 * s, 13 * s, 24 * s, pot)
    a.disc(x0, y0, z + 24 * s - 1, 11 * s, '#5a3a22', None)
    cx, cy = P(x0, y0, z + 22 * s)
    for k, (ang, ln) in enumerate([(-100, 46), (-72, 40), (-128, 38), (-48, 30), (-152, 28), (-86, 52), (-112, 44)]):
        t = math.radians(ang)
        ln *= s
        ex, ey = cx + math.cos(t) * ln, cy + math.sin(t) * ln
        col = '#3f9a4a' if k % 2 else '#56b85e'
        a.path(f'M{cx:.1f},{cy:.1f} Q{cx + math.cos(t) * ln * 0.5 - 7 * s:.1f},{cy + math.sin(t) * ln * 0.5:.1f} {ex:.1f},{ey:.1f} '
               f'Q{cx + math.cos(t) * ln * 0.5 + 7 * s:.1f},{cy + math.sin(t) * ln * 0.5:.1f} {cx:.1f},{cy:.1f} Z', col, ink(col))
        a.path(f'M{cx:.1f},{cy:.1f} Q{cx + math.cos(t) * ln * 0.5:.1f},{cy + math.sin(t) * ln * 0.5:.1f} {ex:.1f},{ey:.1f}', 'none', shade(col, 0.75), 0.5)


def wardrobe(r, x0, y0, w, d, h, col='#fbf3ea', knob='#d9a43a'):
    a = r.a
    contact(r, x0, y0, w, d, 0.22)
    for lx in (x0 + 3, x0 + w - 7):
        wood(a, lx, y0 + d - 7, 0, 4, 4, 8, '#c9a77e')
    a.box(x0, y0, 8, w, d, h - 8, col)
    a.box(x0 - 2, y0 - 1, h, w + 4, d + 3, 5, shade(col, 0.97))
    for k in range(2):
        u0 = x0 + 3 + k * (w - 6) / 2
        u1 = u0 + (w - 6) / 2 - 1.5
        a.face([(u0, y0 + d + 0.05, 12), (u1, y0 + d + 0.05, 12), (u1, y0 + d + 0.05, h - 4), (u0, y0 + d + 0.05, h - 4)], shade(col, 1.02))
        a.face([(u0 + 5, y0 + d + 0.1, 22), (u1 - 5, y0 + d + 0.1, 22), (u1 - 5, y0 + d + 0.1, h - 16), (u0 + 5, y0 + d + 0.1, h - 16)], shade(col, 0.95))
        p = P(u1 - 3 if k == 0 else u0 + 3, y0 + d, h * 0.52)
        a.ellipse(p[0], p[1], 1.8, 3.4, knob, ink(knob))


def vanity(r, x0, w, d, h, col='#ffffff', mirror='#d9a43a'):
    """A dressing table against the right wall with a round mirror above it."""
    a = r.a
    contact(r, x0, 0, w, d, 0.2)
    for lx, ly in ((x0 + 3, 3), (x0 + w - 7, 3), (x0 + 3, d - 7)):
        wood(a, lx, ly, 0, 4, 4, h - 14, shade(col, 0.92))
    a.box(x0, 0, h - 14, w, d, 10, col)
    a.face([(x0 + 8, d + 0.05, h - 12), (x0 + w - 8, d + 0.05, h - 12), (x0 + w - 8, d + 0.05, h - 6), (x0 + 8, d + 0.05, h - 6)], shade(col, 0.96))
    p = P(x0 + w / 2, d, h - 9)
    a.ellipse(p[0], p[1], 3, 1.4, mirror, None)
    wood(a, x0 + w - 7, d - 7, 0, 4, 4, h - 14, shade(col, 0.92))
    a.box(x0 - 2, -1, h - 4, w + 4, d + 3, 4, col)

    def m(s):
        s.lw = LW
        s.ellipse(w / 2, 34, 30, 36, mirror, ink(mirror))
        g = s.grad([(0, '#eaf7fb'), (1, '#a5d6e6')], 0, 0, 1, 1)
        s.ellipse(w / 2, 34, 25, 31, g, ink(mirror))
        s.line([(w / 2 - 12, 22), (w / 2 + 2, 8)], '#ffffff', 2.4, 0.7)
        s.line([(w / 2 - 8, 36), (w / 2 + 8, 20)], '#ffffff', 1.4, 0.6)
    on_wall(a, 'right', x0, h + 76, m)


def stool(r, x0, y0, col='#f49ac1'):
    a = r.a
    contact(r, x0 - 14, y0 - 14, 28, 28, 0.2, 2)
    a.cyl(x0, y0, 0, 10, 2, '#d9a43a')
    a.cyl(x0, y0, 2, 2.2, 40, '#d9a43a')
    a.cyl(x0, y0, 40, 16, 8, col)


def floor_cushion(r, x0, y0, col, s=42):
    a = r.a
    contact(r, x0, y0, s, s, 0.18, 2)
    a.rbox(x0, y0, 0, s, s, 11, col, r=12)
    c = P(x0 + s / 2, y0 + s / 2, 11)
    a.ellipse(c[0], c[1], 2.6, 1.5, shade(col, 0.7), None)


def fairy_lights(r, wall, z, span):
    a = r.a
    pts = []
    for k in range(61):
        t = span[0] + (span[1] - span[0]) * k / 60
        sag = 12 * math.sin(math.pi * ((k % 15) / 15))
        pts.append(P(0.5, t, z - sag) if wall == 'left' else P(t, 0.5, z - sag))
    a.line(pts, '#6b5a50', 0.5, 0.8)
    for k, p in enumerate(pts[::3]):
        c = ['#ffe27a', '#ffffff', '#ffb3d9', '#b9f0ff'][k % 4]
        a.ellipse(p[0], p[1] + 2.4, 4.5, 4.5, c, None, op=0.25)
        a.ellipse(p[0], p[1] + 2.4, 1.6, 2.1, c, ink(c), 0.4)


def trophy(a, x, y, z):
    a.box(x - 4, y - 4, z, 8, 8, 3, '#6b4a20')
    a.cyl(x, y, z + 3, 1.4, 6, '#d9b24a')
    a.cone_cyl(x, y, z + 9, 2.4, 6, 9, '#f2c94c', top='#f7dc7a')


# ================= MORE FURNITURE (the new rooms) =================

def tiles(r, base='#f3e6cf', line='#d9c3a0', star='#c9744a', big=520, s=40):
    """A patterned tile floor: big cream tiles, an eight-pointed star where four meet."""
    a = r.a
    a.face([(0, 0, 0), (big, 0, 0), (big, big, 0), (0, big, 0)], base, None)
    rnd = random.Random(11)
    for i in range(int(big / s)):
        for j in range(int(big / s)):
            tone = shade(base, 1 + rnd.uniform(-0.025, 0.025))
            a.face([(i * s, j * s, 0), (i * s + s, j * s, 0), (i * s + s, j * s + s, 0), (i * s, j * s + s, 0)], tone, line, 0.45)
    for i in range(1, int(big / s)):
        for j in range(1, int(big / s)):
            cx, cy = i * s, j * s
            pts = []
            for k in range(16):
                rr = 7 if k % 2 == 0 else 3.6
                t = math.radians(k * 22.5)
                pts.append(P(cx + rr * math.cos(t), cy + rr * math.sin(t), 0.1))
            a.poly(pts, star, None, op=0.75)
            c = P(cx, cy, 0.15)
            a.ellipse(c[0], c[1], 2.4, 1.2, base, None)


def plain_shell(r, left_wall, right_wall, floor_fn, skirting='#fbf6ee'):
    a = r.a
    big = 520
    gl = a.grad([(0, shade(left_wall, 1.06)), (1, shade(left_wall, 0.97))], 0, 0, 0, 1)
    gr = a.grad([(0, shade(right_wall, 1.06)), (1, shade(right_wall, 0.97))], 0, 0, 0, 1)
    a.face([(0, 0, 0), (0, big, 0), (0, big, WALL_H), (0, 0, WALL_H)], gl, None)
    a.face([(0, 0, 0), (big, 0, 0), (big, 0, WALL_H), (0, 0, WALL_H)], gr, None)
    floor_fn()
    soft(a, [(30, 30, 0), (260, 30, 0), (300, 230, 0), (60, 260, 0)], '#fff4d8', 0.16, 16)
    soft(a, [(0, 0, 0), (big, 0, 0), (big, 6, 0), (6, 6, 0), (6, big, 0), (0, big, 0)], op=0.18, sd=3)
    a.box(-2, 0, 0, 2.6, big, 9, skirting, bevel=False)
    a.box(0, -2, 0, big, 2.6, 9, skirting, bevel=False)
    a.line3([(0, 0, 9), (0, 0, WALL_H)], shade(right_wall, 0.82), 0.8)


def arch_window(r, wall, u0, z0, w, h, frame='#fbf7f0', lattice='#c98b5a', sky=('#86cdee', '#e2f4fa')):
    """A tall window with a pointed arch, a mashrabiya screen over its top and a deep sill."""
    a = r.a

    def draw(s):
        s.lw = LW
        ah = w * 0.55
        outline = f'M{-5},{h + 5} L{-5},{ah} Q{-5},{-5 - ah * 0.2} {w / 2},{-8 - ah * 0.1} Q{w + 5},{-5 - ah * 0.2} {w + 5},{ah} L{w + 5},{h + 5} Z'
        s.path(outline, frame, ink(frame))
        inner = f'M0,{h} L0,{ah} Q0,{-ah * 0.2} {w / 2},{-3 - ah * 0.1} Q{w},{-ah * 0.2} {w},{ah} L{w},{h} Z'
        g = s.grad([(0, sky[0]), (1, sky[1])], 0, 0, 0, 1)
        s.path(inner, g, ink(frame))
        s.clip_open(inner)
        # outside: a white town with a dome and a minaret, palms in front
        s.path(f'M0,{h} L0,{h * 0.72} L{w * 0.2},{h * 0.72} L{w * 0.2},{h * 0.64} L{w * 0.42},{h * 0.64} L{w * 0.42},{h * 0.76} L{w},{h * 0.76} L{w},{h} Z', '#f3ece0', None)
        s.ellipse(w * 0.31, h * 0.64, w * 0.1, w * 0.1, '#7fc2b8', None)
        s.poly([(w * 0.72, h * 0.76), (w * 0.72, h * 0.38), (w * 0.76, h * 0.34), (w * 0.8, h * 0.38), (w * 0.8, h * 0.76)], '#efe5d4', None)
        s.ellipse(w * 0.76, h * 0.33, 2.2, 3, '#7fc2b8', None)
        for px in (w * 0.12, w * 0.9):
            s.path(f'M{px:.1f},{h:.1f} q-1.6,-{h * 0.22:.1f} 2,-{h * 0.36:.1f}', 'none', '#8b5e34', 2)
            qx, qy = px + 2, h * 0.64
            for ang in (-160, -120, -75, -35, -100):
                t = math.radians(ang)
                s.path(f'M{qx:.1f},{qy:.1f} q{math.cos(t) * 6:.1f},{math.sin(t) * 6 - 3:.1f} {math.cos(t) * 11:.1f},{math.sin(t) * 6 + 4:.1f}', 'none', '#4f9a3a', 2)
        s.ellipse(w * 0.55, h * 0.28, 7, 3.4, '#ffffff', None, op=0.9)
        # the lattice in the arch
        for k in range(-8, 12):
            s.line([(k * 6, 0), (k * 6 + ah, ah)], lattice, 1.1)
            s.line([(k * 6, 0), (k * 6 - ah, ah)], lattice, 1.1)
        s.clip_close()
        s.line([(0, ah), (w, ah)], frame, 3)
        s.line([(w / 2, ah), (w / 2, h)], frame, 2.4)
        s.line([(4, h - 4), (w * 0.35, h * 0.6)], '#ffffff', 1.4, 0.45)
        s.poly([(-9, h + 3), (w + 9, h + 3), (w + 9, h + 8), (-9, h + 8)], shade(frame, 0.95), ink(frame))
    on_wall(a, wall, u0, z0 + h, draw)


def star_art(r, wall, u0, z0, s_=40, col='#2c6f8f', gold='#e0b049'):
    """A framed eight-pointed star in tiles."""
    def d(s):
        s.poly([(3, 3), (s_ - 3, 3), (s_ - 3, s_ - 3), (3, s_ - 3)], col, None)
        c = s_ / 2
        for rr, cc in ((s_ * 0.38, gold), (s_ * 0.24, '#ffffff'), (s_ * 0.12, col)):
            pts = []
            for k in range(16):
                q = rr if k % 2 == 0 else rr * 0.7
                t = math.radians(k * 22.5)
                pts.append((c + q * math.cos(t), c + q * math.sin(t)))
            s.poly(pts, cc, None)
    frame_pic(r, wall, u0, z0, s_, s_, d, border='#f6ecd8')


def lantern_wall(r, wall, u, z, col='#c99a3a'):
    """A brass lantern on a wall bracket."""
    a = r.a

    def d(s):
        s.line([(0, 0), (9, 0), (9, 5)], '#5a4030', 1.4)
        s.path('M4,5 L14,5 L15.5,10 L15.5,24 L12,28 L6,28 L2.5,24 L2.5,10 Z', col, ink(col))
        s.path('M5,11 L13,11 L13,23 L5,23 Z', '#ffe7a0', ink(col), 0.5)
        s.line([(9, 11), (9, 23)], col, 0.8)
        s.ellipse(9, 18, 7, 7, '#ffe7a0', None, op=0.25)
        s.path('M6,5 L9,1 L12,5', col, ink(col), 0.6)
    on_wall(a, wall, u, z, d)


def puffy(a, x0, yf, z0, w, h, col, depth=12):
    """A plump cushion standing up, seen from the front: soft bulging edges, a stitched seam, a soft shine."""
    def edge(t, a0, a1, bulge):
        return a0 + (a1 - a0) * t, bulge * math.sin(math.pi * t)
    pts = []
    m = 10
    for i in range(m):                          # top edge, bulging up
        u, b = edge(i / m, 3, w - 3, 0); pts.append((u, -math.sin(math.pi * i / m) * 2.2 + 3 - 3))
    for i in range(m):                          # right side, bulging out
        t = i / m; pts.append((w + math.sin(math.pi * t) * 1.6 - 0.5, 3 + (h - 6) * t))
    for i in range(m):                          # bottom
        t = i / m; pts.append((w - 3 - (w - 6) * t, h + math.sin(math.pi * t) * 1.2))
    for i in range(m):                          # left side
        t = i / m; pts.append((-math.sin(math.pi * t) * 1.6 + 0.5, h - 3 - (h - 6) * t))
    sm = []
    for i in range(len(pts)):
        p, q = pts[i], pts[(i + 1) % len(pts)]
        sm += [(p[0] * .75 + q[0] * .25, p[1] * .75 + q[1] * .25), (p[0] * .25 + q[0] * .75, p[1] * .25 + q[1] * .75)]
    f = lambda u, v: P(x0 + u, yf - (h - v) * 0.12, z0 + h - v)       # leaning back a little
    front = [f(u, v) for u, v in sm]
    back = depth_vec_y(depth)
    hull = convex_hull(front + [(x + back[0], y + back[1]) for x, y in front])
    a.poly(hull, a.grad([(0, shade(col, 1.12)), (1, shade(col, 0.86))], 0, 0, 0, 1), ink(col))
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.42" cy="0.34" r="0.8"><stop offset="0" stop-color="{shade(col, 1.22)}"/>'
                  f'<stop offset="0.6" stop-color="{col}"/><stop offset="1" stop-color="{shade(col, 0.8)}"/></radialGradient>')
    a.poly(front, f'url(#{gid})', ink(col))
    seam = [f(w / 2 + (u - w / 2) * 0.86, h / 2 + (v - h / 2) * 0.84) for u, v in sm]
    a.line(seam + seam[:1], shade(col, 0.68), 0.45, 0.9, dash='1.3 1')
    # a soft dimple in the middle and a shine near the top
    c = f(w / 2, h * 0.48)
    a.ellipse(c[0], c[1], 1.1, 0.9, shade(col, 0.75), None)
    a.line([f(w * 0.22, h * 0.2), f(w * 0.5, h * 0.14)], '#ffffff', 2.2, 0.35)


def depth_vec_y(t):
    x0, y0 = P(0, 0, 0)
    x1, y1 = P(0, -t, 0)
    return (x1 - x0, y1 - y0)


def sofa(r, x0, y0, L, D, col='#2f8f8a', cushion=None, legs='#7a4a2a'):
    """A sofa against the right wall (its back along y0), seat facing the room. Returns (seat z, arm z, arm width)."""
    a = r.a
    cushion = cushion or shade(col, 1.08)
    arm_w, seat_z, arm_z, back_z = 17, 44, 62, 88
    contact(r, x0, y0, L, D, 0.26)
    for lx in (x0 + 4, x0 + L - 9):
        wood(a, lx, y0 + D - 9, 0, 5, 5, 9, legs)
    # back
    a.rbox(x0 + 2, y0, 9, L - 4, 20, back_z - 9, col, r=6)
    # left arm
    a.rbox(x0, y0 + 2, 9, arm_w, D - 2, arm_z - 9, shade(col, 0.96), r=6)
    # base under the seat
    a.box(x0 + arm_w, y0 + 18, 9, L - 2 * arm_w, D - 18, 24, shade(col, 0.9))
    # back cushions then seat cushions
    n = 2 if L < 170 else 3
    cw = (L - 2 * arm_w) / n
    for k in range(n):
        puffy(a, x0 + arm_w + k * cw - 1, y0 + 27, seat_z - 4, cw + 2, back_z - seat_z + 10, cushion, 13)
    for k in range(n):
        xa = x0 + arm_w + k * cw + 0.6
        a.rbox(xa, y0 + 26, 33, cw - 1.2, D - 26, seat_z - 33, cushion, r=5)
        # piping and stitches round the cushion
        a.line3([(xa + 3, y0 + D + 0.1, seat_z - 1.2), (xa + cw - 4, y0 + D + 0.1, seat_z - 1.2)], shade(cushion, 0.78), 0.9)
        a.line3([(xa + 4, y0 + D + 0.1, 36.5), (xa + cw - 5, y0 + D + 0.1, 36.5)], shade(cushion, 0.7), 0.45, dash='1.2 0.9')
        a.line3([(xa + 5, y0 + D - 4, seat_z), (xa + cw - 6, y0 + D - 4, seat_z)], shade(cushion, 0.82), 0.45, dash='1.2 0.9')
        a.line3([(xa + 5, y0 + 31, seat_z), (xa + cw - 6, y0 + 31, seat_z)], '#ffffff', 1.2, 0.25)
    # right arm
    a.rbox(x0 + L - arm_w, y0 + 2, 9, arm_w, D - 2, arm_z - 9, shade(col, 0.96), r=6)
    for lx in (x0 + L - 9,):
        wood(a, lx, y0 + D - 9, 0, 5, 5, 9, legs)
    return seat_z, arm_z, arm_w


def coffee_table(r, x0, y0, w, d, h, top='#c98a4e', inlay='#e8c27a'):
    a = r.a
    contact(r, x0, y0, w, d, 0.24, 3)
    th = 5
    for lx, ly in ((x0 + 3, y0 + 3), (x0 + w - 9, y0 + 3), (x0 + 3, y0 + d - 9)):
        wood(a, lx, ly, 0, 6, 6, h - th, shade(top, 0.85))
    a.box(x0 + 5, y0 + 5, 9, w - 10, d - 10, 2.5, shade(top, 0.92))
    wood(a, x0 + w - 9, y0 + d - 9, 0, 6, 6, h - th, shade(top, 0.85))
    a.box(x0, y0, h - th, w, d, th, top)

    def deco(s):
        s.poly([(4, 4), (w - 4, 4), (w - 4, d - 4), (4, d - 4)], 'none', inlay, 0.8, 0.7)
        cx, cy = w / 2, d / 2
        pts = []
        for k in range(16):
            q = 11 if k % 2 == 0 else 7.5
            t = math.radians(k * 22.5)
            pts.append((cx + q * math.cos(t), cy + q * math.sin(t)))
        s.poly(pts, 'none', inlay, 0.8, 0.7)
    a.on_top(x0, y0, h, deco)
    # carved apron on the two faces you can see
    for k in range(int(w / 10)):
        p = P(x0 + 5 + k * 10, y0 + d, h - th - 2)
        a.ellipse(p[0], p[1], 2.2, 1.4, shade(top, 0.75), None)
    return h


def cabinet_x(r, x0, y0, d, w, h, col='#f4ede2', cols=2, rows=2, inner='#d9c8b0', trim='#c98a4e'):
    """A low cabinet of open cubbies against the left wall, its openings facing the room (+x).
    Returns the cubbies as (y0, y1, z0, z1)."""
    a = r.a
    contact(r, x0, y0, d, w, 0.24)
    for ly in (y0 + 3, y0 + w - 8):
        wood(a, x0 + d - 8, ly, 0, 5, 5, 7, trim)
    a.box(x0, y0, 7, d, w, h - 7, col)
    a.box(x0 - 1, y0 - 1, h, d + 2, w + 2, 3, trim)
    cubbies = []
    cw = (w - 4) / cols
    ch = (h - 7 - 4) / rows
    for i in range(cols):
        for j in range(rows):
            ya, yb = y0 + 2 + i * cw + 2, y0 + 2 + (i + 1) * cw - 2
            za, zb = 7 + 2 + j * ch, 7 + 2 + (j + 1) * ch - 3
            fx = x0 + d + 0.05
            a.face([(fx, ya, za), (fx, yb, za), (fx, yb, zb), (fx, ya, zb)], inner, ink(col))
            # back wall shade and the cubby floor
            a.face([(fx, ya, zb), (fx, yb, zb), (fx, yb, zb - 5), (fx, ya, zb - 5)], shade(inner, 0.75), None, op=0.7)
            a.face([(fx, ya, za), (fx, yb, za), (fx - 0.01, yb, za + 3), (fx - 0.01, ya, za + 3)], shade(inner, 1.08), None)
            cubbies.append((ya, yb, za, zb))
    return cubbies


def desk_x(r, x0, y0, d, w, h, top='#e9b277', body='#f4ede2'):
    """A desk against the left wall: knee space at the near-corner end, a pedestal of two open cubbies at the other."""
    a = r.a
    contact(r, x0, y0, d, w, 0.22)
    th = 4
    pw = 40
    py0 = y0 + w - pw
    # legs at the far end
    for lx, ly in ((x0 + 3, y0 + 3), (x0 + d - 8, y0 + 3)):
        wood(a, lx, ly, 0, 5, 5, h - th, shade(top, 0.85))
    a.box(x0 + 2, y0 + 2, h - th - 8, 3, w - pw - 2, 8, shade(body, 0.95))
    # pedestal with two cubbies
    a.box(x0, py0, 0, d, pw, h - th, body)
    cubbies = []
    for j in range(2):
        za, zb = 5 + j * 33, 5 + j * 33 + 29
        fx = x0 + d + 0.05
        a.face([(fx, py0 + 3, za), (fx, py0 + pw - 3, za), (fx, py0 + pw - 3, zb), (fx, py0 + 3, zb)], '#d9c8b0', ink(body))
        a.face([(fx, py0 + 3, zb), (fx, py0 + pw - 3, zb), (fx, py0 + pw - 3, zb - 5), (fx, py0 + 3, zb - 5)], '#b9a68c', None, op=0.7)
        cubbies.append((py0 + 3, py0 + pw - 3, za, zb))
    a.box(x0, y0, h - th, d, w, th, top)
    return cubbies


def bed_x(r, x0, y0, L, W, frame='#d79a5e', sheet='#fbf7f0', blanket='#2f9a5e', pillow='#ffffff', pattern='pitch'):
    """A bed with its long side against the right wall: head at x0 (against the left wall), running along x."""
    a = r.a
    contact(r, x0, y0, L, W, 0.28)
    wood(a, x0, y0, 0, 6, W, 72, frame)
    a.face([(x0 + 6.05, y0 + 8, 32), (x0 + 6.05, y0 + W - 8, 32), (x0 + 6.05, y0 + W - 8, 64), (x0 + 6.05, y0 + 8, 64)], shade(frame, 1.08))
    a.rbox(x0 - 1, y0 - 3, 72, 8, W + 6, 4, shade(frame, 0.95), r=2)
    wood(a, x0 + 6, y0, 10, L - 6, W, 20, frame)
    for lx, ly in ((x0 + L - 7, y0 + W - 7),):
        wood(a, lx, ly, 0, 6, 6, 10, shade(frame, 0.9))
    a.rbox(x0 + 7, y0 + 2, 30, L - 9, W - 4, 14, sheet, r=5)
    a.rbox(x0 + 12, y0 + 12, 44, 34, W - 24, 9, pillow, r=8)
    a.line3([(x0 + 29, y0 + 20, 53.2), (x0 + 29, y0 + W - 20, 53.2)], shade(pillow, 0.85), 0.6)
    bx = x0 + 56
    a.rbox(bx, y0, 29, x0 + L - bx + 1, W, 17, blanket, r=4)
    a.rbox(bx - 2, y0 + 1, 44.5, 13, W - 2, 2, sheet, r=3)

    def deco(s):
        ww, dd = x0 + L - bx - 12, W
        if pattern == 'pitch':
            s.poly([(4, 6), (ww - 4, 6), (ww - 4, dd - 6), (4, dd - 6)], 'none', '#ffffff', 1.1, 0.9)
            s.line([(ww / 2, 6), (ww / 2, dd - 6)], '#ffffff', 1.1, 0.9)
            s.ellipse(ww / 2, dd / 2, 13, 13, 'none', '#ffffff', 1.1, 0.9)
            for k in range(0, int(ww), 24):
                s.poly([(k, 2), (k + 12, 2), (k + 12, dd - 2), (k, dd - 2)], '#ffffff', None, op=0.07)
        elif pattern == 'stars':
            for i in range(int(ww // 22)):
                for j in range(int(dd // 22)):
                    x, y = 11 + i * 22 + (j % 2) * 11, 11 + j * 22
                    pts = [(x + 4 * math.cos(math.radians(-90 + q * 36)) * (1 if q % 2 == 0 else 0.45),
                            y + 4 * math.sin(math.radians(-90 + q * 36)) * (1 if q % 2 == 0 else 0.45)) for q in range(10)]
                    s.poly(pts, '#ffd23f', None, op=0.9)
        elif pattern == 'hearts':
            for i in range(int(ww // 26)):
                for j in range(int(dd // 26)):
                    x, y = 13 + i * 26 + (j % 2) * 13, 14 + j * 26
                    s.path(f'M{x:.1f},{y + 4:.1f} c-6,-4 -7,-9 -3.5,-10 c2,-0.6 3.5,0.4 3.5,1.8 c0,-1.4 1.5,-2.4 3.5,-1.8 c3.5,1 2.5,6 -3.5,10 Z', '#ffffff', None, op=0.85)
    a.on_top(bx + 12, y0, 46, deco)
    # the blanket hangs over the side and the foot facing the room
    a.face([(bx + 2, y0 + W, 46), (x0 + L - 2, y0 + W, 46), (x0 + L - 2, y0 + W + 1.5, 22), (bx + 2, y0 + W + 1.5, 22)], shade(blanket, 0.86), ink(blanket))
    a.face([(x0 + L, y0 + 2, 46), (x0 + L, y0 + W - 2, 46), (x0 + L + 1.5, y0 + W - 2, 24), (x0 + L + 1.5, y0 + 2, 24)], shade(blanket, 0.8), ink(blanket))
    return 46


def bed_y(r, x0, y0, W, L, frame='#ffffff', sheet='#fff8fb', blanket='#b894f0', pillow='#ffd1e3', pattern='hearts'):
    """A bed with its long side against the left wall: head at y0 (against the right wall), running along y."""
    bed(r, x0, y0, W, L, frame=frame, sheet=sheet, blanket=blanket, pillow=pillow, pattern=pattern)
    return 46


def pouf(r, cx, cy, rad=17, h=38, col='#e9a23b', top=None):
    a = r.a
    contact(r, cx - rad, cy - rad, 2 * rad, 2 * rad, 0.22, 2)
    a.cyl(cx, cy, 0, rad, h, col, top=top or shade(col, 1.12))
    b = P(cx, cy, h * 0.5)
    for k in range(-3, 4):
        x = b[0] + k * rad * 0.27
        a.line([(x, b[1] - h * 0.45), (x, b[1] + h * 0.45)], shade(col, 0.82), 0.7)
    a.path(f'M{b[0] - rad:.1f},{b[1]:.1f} A{rad:.1f},{rad / 2:.1f} 0 0 0 {b[0] + rad:.1f},{b[1]:.1f}', 'none', '#ffffff', 1.1, 0.6)
    return h


def stool_wood(r, cx, cy, rad=17, h=44, wood_col='#c98a4e', seat='#2f78c4'):
    """A square wooden stool with splayed legs, rungs and a Sadu-striped cushion (wide enough to leave things on)."""
    a = r.a
    x0, y0, w = cx - rad, cy - rad, 2 * rad
    contact(r, x0, y0, w, w, 0.2, 2)
    leg = 3.6
    corners = [(x0 + 1, y0 + 1), (x0 + w - leg - 1, y0 + 1), (x0 + 1, y0 + w - leg - 1), (x0 + w - leg - 1, y0 + w - leg - 1)]
    for i, (lx, ly) in enumerate(corners):
        if i == 3:
            continue
        a.box(lx, ly, 0, leg, leg, h - 5, shade(wood_col, 0.92))
    # rungs between the legs
    a.box(x0 + 3, y0 + w - leg, 14, w - 6, 2.2, 2.4, shade(wood_col, 0.9))
    a.box(x0 + w - leg, y0 + 3, 18, 2.2, w - 6, 2.4, shade(wood_col, 0.86))
    lx, ly = corners[3]
    a.box(lx, ly, 0, leg, leg, h - 5, wood_col)
    a.box(x0 - 1, y0 - 1, h - 5, w + 2, w + 2, 3.2, wood_col)
    a.rbox(x0 + 1, y0 + 1, h - 1.8, w - 2, w - 2, 3.6, seat, r=4)

    def top(s):
        s.lw = LW
        for k, c in enumerate(('#f3e1bd', '#b8322f', '#f3e1bd')):
            v = (w - 2) * (0.3 + k * 0.2)
            s.poly([(3, v), (w - 5, v), (w - 5, v + 2.2), (3, v + 2.2)], c, None, op=0.9)
        s.path(f'M3,3 L{w - 5},3 L{w - 5},{w - 5} L3,{w - 5} Z', 'none', shade(seat, 0.75), 0.4, 1, 'stroke-dasharray="1.2 0.9"')
    a.on_top(x0 + 1, y0 + 1, h + 1.8, top)
    return h + 2


def vanity_cub(r, x0, w, d, h, col='#ffffff', mirror='#d9a43a'):
    """A dressing table against the right wall: two open cubbies under the top, a round mirror above."""
    a = r.a
    contact(r, x0, 0, w, d, 0.22)
    for lx in (x0 + 3, x0 + w - 8):
        wood(a, lx, d - 8, 0, 5, 5, 6, '#d9a43a')
    a.box(x0, 0, 6, w, d, h - 10, col)
    cubbies = []
    cw = (w - 4) / 2
    for i in range(2):
        xa, xb = x0 + 2 + i * cw + 2, x0 + 2 + (i + 1) * cw - 2
        za, zb = 10, h - 10
        fy = d + 0.05
        a.face([(xa, fy, za), (xb, fy, za), (xb, fy, zb), (xa, fy, zb)], '#f2dbe4', ink(col))
        a.face([(xa, fy, zb), (xb, fy, zb), (xb, fy, zb - 5), (xa, fy, zb - 5)], '#d9b3c3', None, op=0.7)
        cubbies.append((xa, xb, za, zb))
    a.box(x0 - 2, -1, h - 4, w + 4, d + 3, 4, col)

    def m(s):
        s.lw = LW
        s.ellipse(w / 2, 32, 28, 34, mirror, ink(mirror))
        g = s.grad([(0, '#eaf7fb'), (1, '#a5d6e6')], 0, 0, 1, 1)
        s.ellipse(w / 2, 32, 23, 29, g, ink(mirror))
        s.line([(w / 2 - 11, 20), (w / 2 + 2, 7)], '#ffffff', 2.4, 0.7)
        s.line([(w / 2 - 7, 34), (w / 2 + 7, 19)], '#ffffff', 1.4, 0.6)
    on_wall(a, 'right', x0, h + 74, m)
    return cubbies


def tall_plant(r, x, y, pot='#e8dccb'):
    plant(r, x, y, s=1.15, pot=pot)


def persian_rug(r, x0, y0, w, d, main='#9e2b2b', border='#233a5e', field='#c9a15a'):
    a = r.a
    soft(a, [(x0, y0, 0), (x0 + w + 2, y0, 0), (x0 + w + 2, y0 + d + 2, 0), (x0, y0 + d + 2, 0)], op=0.14, sd=1.5)
    a.face([(x0, y0, 0.3), (x0 + w, y0, 0.3), (x0 + w, y0 + d, 0.3), (x0, y0 + d, 0.3)], border, ink(border))

    def pattern(s):
        s.lw = LW
        s.poly([(8, 8), (w - 8, 8), (w - 8, d - 8), (8, d - 8)], main, None)
        s.poly([(6, 6), (w - 6, 6), (w - 6, d - 6), (6, d - 6)], 'none', field, 0.9)
        s.poly([(10, 10), (w - 10, 10), (w - 10, d - 10), (10, d - 10)], 'none', field, 0.6)
        # border motifs
        for k in range(int((w - 16) / 10)):
            for v in (4, d - 4):
                s.ellipse(12 + k * 10, v, 1.6, 1.6, field, None)
        for k in range(int((d - 16) / 10)):
            for u in (4, w - 4):
                s.ellipse(u, 12 + k * 10, 1.6, 1.6, field, None)
        # the medallion
        cx, cy = w / 2, d / 2
        s.poly([(cx, cy - d * 0.3), (cx + w * 0.3, cy), (cx, cy + d * 0.3), (cx - w * 0.3, cy)], field, None)
        s.poly([(cx, cy - d * 0.22), (cx + w * 0.22, cy), (cx, cy + d * 0.22), (cx - w * 0.22, cy)], border, None)
        pts = []
        for k in range(16):
            q = min(w, d) * (0.12 if k % 2 == 0 else 0.08)
            t = math.radians(k * 22.5)
            pts.append((cx + q * math.cos(t), cy + q * math.sin(t)))
        s.poly(pts, '#f3e1bd', None)
        s.ellipse(cx, cy, 3, 3, main, None)
        # corner pieces
        for (u, v, su, sv) in ((10, 10, 1, 1), (w - 10, 10, -1, 1), (10, d - 10, 1, -1), (w - 10, d - 10, -1, -1)):
            s.poly([(u, v), (u + su * 22, v), (u, v + sv * 22)], field, None, op=0.85)
        # little flowers over the field
        for i in range(5):
            for j in range(4):
                u, v = 20 + i * (w - 40) / 4, 18 + j * (d - 36) / 3
                if abs(u - cx) < w * 0.26 and abs(v - cy) < d * 0.26:
                    continue
                s.ellipse(u, v, 2.2, 2.2, '#f3e1bd', None, op=0.85)
    a.on_top(x0, y0, 0.4, pattern)
    for k in range(int(w // 5)):
        x = x0 + 2 + k * 5
        a.line3([(x, y0 + d, 0.4), (x, y0 + d + 5, 0.4)], '#f3e1bd', 1.0)
    for k in range(int(d // 5)):
        y = y0 + 2 + k * 5
        a.line3([(x0 + w, y, 0.4), (x0 + w + 5, y, 0.4)], '#f3e1bd', 1.0)


def mashrabiya_panel(r, wall, u0, z0, w, h, wood_col='#a8693a'):
    def d(s):
        s.path(f'M0,{h} L0,{w * 0.5} Q0,0 {w / 2},-4 Q{w},0 {w},{w * 0.5} L{w},{h} Z', wood_col, ink(wood_col))
        inner = f'M4,{h - 4} L4,{w * 0.5} Q4,4 {w / 2},0 Q{w - 4},4 {w - 4},{w * 0.5} L{w - 4},{h - 4} Z'
        s.path(inner, '#f6e7c8', None)
        s.clip_open(inner)
        st = 7
        for i in range(-1, int(w / st) + 2):
            for j in range(-1, int(h / st) + 2):
                x, y = i * st + (j % 2) * st / 2, j * st
                s.poly([(x, y - 3.2), (x + 3.2, y), (x, y + 3.2), (x - 3.2, y)], 'none', wood_col, 1.2)
                s.ellipse(x, y, 0.9, 0.9, wood_col, None)
        s.clip_close()
    on_wall(r.a, wall, u0, z0 + h, d)


def cubby_spots(r, name, cubbies, face, depth_at, small=True):
    """One spot per cubby, at the front of its floor, sized so only what fits goes in."""
    for k, (u0, u1, za, zb) in enumerate(cubbies):
        if face == 'x':
            r.spot(f'{name}{k}', depth_at - 12, depth_at - 9, u0 + 6, u1 - 6, za, 'y', 1, 0.6, max_w=(u1 - u0) * 0.86 - 3, max_h=zb - za - 6, small=small)
        else:
            r.spot(f'{name}{k}', u0 + 6, u1 - 6, depth_at - 12, depth_at - 9, za, 'x', 1, 0.6, max_w=(u1 - u0) * 0.86 - 3, max_h=zb - za - 6, small=small)


# ================= ROOMS =================
# Each room is seen close up, like a doll's house: the far corner sits high in the picture and is mostly
# behind the top bar, so everything that holds things stands a little way out from the corner.

@room('living')
def living(r):
    """The family majlis: a sofa, a carved coffee table, a cabinet of cubbies under an arched window."""
    a = r.a
    plain_shell(r, '#f1dcc0', '#f6e4cb', lambda: tiles(r))
    arch_window(r, 'left', 108, 96, 84, 104)
    mashrabiya_panel(r, 'right', 70, 112, 60, 86)
    star_art(r, 'right', 150, 128, 38)
    lantern_wall(r, 'right', 44, 150)
    lantern_wall(r, 'left', 214, 150)
    tall_plant(r, 20, 22)
    persian_rug(r, 64, 112, 160, 150)
    seat_z, arm_z, arm_w = sofa(r, 44, 6, 176, 90)
    cub = cabinet_x(r, 0, 104, 42, 112, 74)
    coffee_table(r, 104, 128, 90, 58, 42)
    pouf(r, 236, 150, 18, 36, '#2f8f8a')

    r.spot('seat', 44 + arm_w + 4, 44 + 176 - arm_w - 4, 42, 90, seat_z + 2, 'x', 1, 1.4)
    r.spot('back', 44 + arm_w + 6, 44 + 176 - arm_w - 6, 15, 23, 95, 'x', 1, 0.5, small=True)
    r.spot('armL', 48, 57, 30, 88, arm_z, 'y', 1, 0.5, small=True)
    r.spot('armR', 44 + 176 - 13, 44 + 176 - 4, 30, 88, arm_z, 'y', 1, 0.4, small=True)
    r.spot('table', 110, 188, 134, 180, 42, 'x', 1, 1.3)
    r.spot('cabinet', 8, 34, 110, 210, 77, 'y', 1, 0.9)
    cubby_spots(r, 'cubby', cub, 'x', 42)
    r.spot('rug', 96, 214, 192, 236, 0.4, 'x', 1, 1.1)
    r.spot('floorL', 30, 96, 186, 270, 0, 'y', 1, 1.2)
    r.spot('floorR', 224, 300, 40, 132, 0, 'x', 1, 1.2)
    r.spot('pouf', 228, 244, 142, 158, 36, 'x', 1, 0.2, small=True)
    r.block(44, 220, 6, 96, seat_z)              # the sofa: seat block, back, arms
    r.block(44, 220, 6, 26, 95)
    r.block(44, 44 + arm_w, 6, 96, arm_z)
    r.block(220 - arm_w, 220, 6, 96, arm_z)
    r.block(0, 42, 104, 216, 77)
    r.block(104, 194, 128, 186, 42)
    r.block(218, 254, 132, 168, 36)
    r.block(4, 36, 6, 38, 130)


@room('brother')
def brother(r):
    """The boy's room: the bed along one wall, the study desk along the other, by the bed's head."""
    a = r.a
    shell(r, '#a9cdee', '#bcdaf3', '#e0a46c')
    window(r, 'right', 70, 112, 80, 80)

    def flag(s):
        s.poly([(3, 3), (39, 3), (39, 51), (3, 51)], '#1f8f4e', None)
        s.poly([(3, 37), (39, 37), (39, 51), (3, 51)], '#ffd23f', None)
        s.path('M14,10 L28,10 L20,32', 'none', '#ffffff', 3.4)
        s.ellipse(21, 43, 4, 4, '#ffffff', '#222', 0.7)
    frame_pic(r, 'left', 128, 128, 42, 54, flag)

    def stars(s):
        s.poly([(3, 3), (33, 3), (33, 41), (3, 41)], '#2c3e8f', None)
        for (x, y) in [(10, 10), (22, 8), (28, 16), (14, 20), (24, 26)]:
            s.ellipse(x, y, 1.5, 1.5, '#ffd23f', None)
        s.poly([(6, 38), (18, 24), (30, 38)], '#e8504a', None)
    frame_pic(r, 'left', 180, 136, 36, 44, stars)
    sadu = rug_sadu
    sadu(r, 96, 112, 140, 132)
    bed_x(r, 0, 4, 196, 98)
    desk_x(r, 0, 110, 62, 112, 75)
    monitor_x(r, 2, 120, 75, w=40)
    stool_wood(r, 92, 146)

    r.spot('bed', 66, 190, 14, 96, 48, 'x', 1, 1.5)
    r.spot('pillow', 14, 40, 22, 82, 53, 'y', 1, 0.4, small=True)
    r.spot('desk', 18, 56, 112, 216, 75, 'y', 1, 1.0)
    r.spot('stool', 80, 104, 134, 158, 46, 'x', 1, 0.3, small=True)
    r.spot('rug', 104, 230, 118, 236, 0.4, 'x', 1, 1.6)
    r.spot('bedside', 110, 200, 104, 116, 0, 'x', 1, 0.6)
    r.spot('floorR', 204, 300, 50, 120, 0, 'x', 1, 1.2)
    r.spot('floorL', 36, 104, 196, 280, 0, 'y', 1, 1.2)
    r.block(0, 196, 4, 102, 48)
    r.block(0, 12, 4, 102, 92)
    r.block(0, 62, 110, 222, 75)
    r.block(75, 109, 129, 163, 46)


def monitor_x(r, x0, y0, z, w=48, h=30):
    """A computer screen on a desk against the left wall, facing the room."""
    a = r.a
    a.rbox(x0 + 4, y0 + w / 2 - 9, z, 12, 18, 1.6, '#2b2e38', r=3)
    a.box(x0 + 7, y0 + w / 2 - 2.5, z + 1.6, 3, 5, 12, '#2b2e38')
    a.box(x0 + 10, y0, z + 11, 2.6, w, h, '#23262f')

    def screen(s):
        g = s.grad([(0, '#4b7fe0'), (1, '#8a5bd8')], 0, 0, 1, 1)
        s.poly([(1.6, 1.6), (w - 1.6, 1.6), (w - 1.6, h - 1.6), (1.6, h - 1.6)], g, None)
        s.poly([(3, h - 8), (w * 0.3, h * 0.45), (w * 0.5, h * 0.62), (w * 0.72, h * 0.35), (w - 3, h * 0.55), (w - 3, h - 3), (3, h - 3)], '#5fd690', None, op=0.9)
        s.ellipse(w * 0.75, h * 0.25, 3.5, 3.5, '#ffd166', None)
    a.on_right(x0 + 12.6, y0 + w, z + 11 + h, screen)


@room('sister')
def sister(r):
    """The girl's room: the bed along the left wall, a dressing table by its head, a round rug."""
    a = r.a
    shell(r, '#f6c4d4', '#fad3df', '#e8c39a', seed=5)
    fairy_lights(r, 'left', 210, (8, 230))
    arch_window(r, 'left', 40, 112, 64, 84, frame='#ffffff', lattice='#e9a0b8')

    def singer(s):
        g = s.grad([(0, '#7a4ad6'), (1, '#e94e9b')], 0, 0, 0, 1)
        s.poly([(3, 3), (37, 3), (37, 51), (3, 51)], g, None)
        s.path('M11,22 Q12,9 20,9 Q28,9 29,22 L31,33 L9,33 Z', '#3a2418', None)
        s.ellipse(20, 21, 6.4, 7.4, '#ffd9b8', None)
        s.poly([(12, 37), (28, 37), (31, 51), (9, 51)], '#ffd23f', None)
    frame_pic(r, 'left', 150, 124, 40, 54, singer)
    star_art(r, 'right', 60, 136, 34, '#e94e9b', '#ffd23f')
    round_rug(r, 168, 160, 58)
    bed_y(r, 0, 0, 98, 196)
    cub = vanity_cub(r, 112, 100, 46, 76)
    pouf(r, 236, 116, 16, 36, '#f49ac1', '#fde3ee')

    r.spot('bed', 12, 94, 66, 190, 48, 'y', 1, 1.5)
    r.spot('pillow', 22, 76, 14, 42, 53, 'x', 1, 0.4, small=True)
    r.spot('vanity', 118, 206, 8, 42, 76, 'x', 1, 0.9)
    cubby_spots(r, 'cubby', cub, 'y', 46)
    r.spot('rug', 124, 212, 116, 204, 0.4, 'x', 1, 1.4)
    r.spot('between', 106, 204, 54, 98, 0, 'x', 1, 0.9)
    r.spot('floorR', 252, 300, 40, 150, 0, 'y', 1, 0.8)
    r.spot('floorL', 20, 116, 204, 290, 0, 'x', 1, 1.2)
    r.spot('pouf', 230, 242, 110, 122, 36, 'x', 1, 0.2, small=True)
    r.block(0, 98, 0, 196, 48)
    r.block(0, 98, 0, 10, 92)
    r.block(112, 212, 0, 46, 76)
    r.block(220, 252, 100, 132, 36)



# ================= THREE MORE ROOMS: the diwan, the kitchen, the courtyard =================

def sadu_band(a, pts_fn, length, height, cols=('#2a211d', '#f6ecd8', '#e8b04a', '#b8322f')):
    """Sadu triangles along a strip (drawn through `pts_fn(u, v)` → picture point)."""
    a.poly([pts_fn(0, 0), pts_fn(length, 0), pts_fn(length, height), pts_fn(0, height)], cols[0], None)
    u, flip, k = 0, False, 0
    step = height * 1.1
    while u < length - step:
        c = cols[1 + k % 3]
        if flip:
            a.poly([pts_fn(u, height * 0.15), pts_fn(u + step, height * 0.15), pts_fn(u + step / 2, height * 0.85)], c, None)
        else:
            a.poly([pts_fn(u, height * 0.85), pts_fn(u + step, height * 0.85), pts_fn(u + step / 2, height * 0.15)], c, None)
        u += step
        flip = not flip
        k += 1


def cushion(a, axis, ox, oy, z0, w, h, col, depth=12, band=None, tassel='#e8b04a', lean=0.14):
    """A plump cushion standing against a wall, its face towards the room: bulging edges, piping,
    a woven Sadu band across it and tassels at the corners. axis 'x': against the right wall, running along x from ox
    (face at y = oy); axis 'y': against the left wall, running along y from oy (face at x = ox)."""
    m = 10
    pts = []
    for i in range(m):
        t = i / m; pts.append((3 + (w - 6) * t, -math.sin(math.pi * t) * 2.6))
    for i in range(m):
        t = i / m; pts.append((w + math.sin(math.pi * t) * 2.0 - 0.5, 3 + (h - 6) * t))
    for i in range(m):
        t = i / m; pts.append((w - 3 - (w - 6) * t, h + math.sin(math.pi * t) * 1.6))
    for i in range(m):
        t = i / m; pts.append((-math.sin(math.pi * t) * 2.0 + 0.5, h - 3 - (h - 6) * t))
    sm = []
    for i in range(len(pts)):
        p, q = pts[i], pts[(i + 1) % len(pts)]
        sm += [(p[0] * .75 + q[0] * .25, p[1] * .75 + q[1] * .25), (p[0] * .25 + q[0] * .75, p[1] * .25 + q[1] * .75)]
    if axis == 'x':
        f = lambda u, v: P(ox + u, oy - (h - v) * lean, z0 + h - v)
        b0, b1 = P(0, 0, 0), P(0, -depth, 0)
    else:
        f = lambda u, v: P(ox - (h - v) * lean, oy + u, z0 + h - v)
        b0, b1 = P(0, 0, 0), P(-depth, 0, 0)
    back = (b1[0] - b0[0], b1[1] - b0[1])
    front = [f(u, v) for u, v in sm]
    hull = convex_hull(front + [(x + back[0], y + back[1]) for x, y in front])
    a.poly(hull, a.grad([(0, shade(col, 1.05)), (1, shade(col, 0.7))], 0, 0, 0, 1), ink(col))
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.4" cy="0.3" r="0.85"><stop offset="0" stop-color="{shade(col, 1.3)}"/>'
                  f'<stop offset="0.55" stop-color="{col}"/><stop offset="1" stop-color="{shade(col, 0.74)}"/></radialGradient>')
    a.poly(front, f'url(#{gid})', ink(col))
    if band:
        # a woven band across the middle, following the cushion's bulge
        v0, v1 = h * 0.38, h * 0.62
        a.poly([f(2, v0), f(w - 2, v0), f(w - 1.5, v1), f(1.5, v1)], band[0], None)
        n = max(3, int(w / 7))
        for k in range(n):
            u0 = 2 + (w - 4) * k / n
            u1 = 2 + (w - 4) * (k + 1) / n
            c = band[1 + k % (len(band) - 1)]
            if k % 2 == 0:
                a.poly([f(u0, v1 - 1), f(u1, v1 - 1), f((u0 + u1) / 2, v0 + 1)], c, None)
            else:
                a.poly([f(u0, v0 + 1), f(u1, v0 + 1), f((u0 + u1) / 2, v1 - 1)], c, None)
        a.line([f(2, v0), f(w - 2, v0)], shade(band[0], 1.8), 0.7, 0.8)
        a.line([f(1.5, v1), f(w - 1.5, v1)], shade(band[0], 1.8), 0.7, 0.8)
    piping = [f(w / 2 + (u - w / 2) * 0.9, h / 2 + (v - h / 2) * 0.88) for u, v in sm]
    a.line(piping + piping[:1], shade(col, 0.62), 0.5, 0.9, dash='1.4 1')
    a.line([f(w * 0.18, h * 0.16), f(w * 0.48, h * 0.1)], '#ffffff', 2.6, 0.4)
    for u, v in ((1.5, 1.5), (w - 1.5, 1.5), (1.5, h - 1.5), (w - 1.5, h - 1.5)):
        c = f(u, v)
        a.ellipse(c[0], c[1], 1.6, 1.6, tassel, ink(tassel), 0.4)
        a.path(f'M{c[0]:.1f},{c[1]:.1f} l-1.6,4.5 l3.2,0 Z', tassel, ink(tassel), 0.3)


def jalsa_y(r, x0, y0, y1, D=56, col='#8e2f3a', backs=('#c9483f', '#f3e1bd', '#233a5e')):
    """Gulf floor seating along the left wall: a low carved base, a thick seat with a Sadu band,
    plump woven cushions against the wall. Returns the seat height."""
    a = r.a
    L = y1 - y0
    contact(r, x0, y0, D, L, 0.24)
    a.box(x0, y0, 0, D, L, 9, '#6b4a2a')
    for k in range(int(L / 14)):
        p = P(x0 + D + 0.1, y0 + 7 + k * 14, 4.5)
        a.ellipse(p[0], p[1], 1.3, 1.6, '#e8b04a', None, op=0.8)
    a.rbox(x0, y0, 9, D, L, 13, col, r=5)
    sadu_band(a, lambda u, v: P(x0 + D + 0.2, y0 + 4 + u, 11 + v), L - 8, 7)
    n = max(2, int(L / 54))
    cw = L / n
    band = ('#2a211d', '#f6ecd8', '#e8b04a', '#b8322f')
    for k in range(n):
        c = backs[k % len(backs)]
        cushion(a, 'y', x0 + 17, y0 + k * cw + 1, 22, cw - 2, 40, c, 14, band if c != backs[1] else ('#8e2f3a', '#f6ecd8', '#e8b04a', '#233a5e'))
    return 22


def jalsa_x(r, x0, x1, y0, D=56, col='#8e2f3a', backs=('#f3e1bd', '#c9483f', '#233a5e'), arm=True):
    """The same seating along the right wall, with a round armrest (masnad) at the open end."""
    a = r.a
    L = x1 - x0
    contact(r, x0, y0, L, D, 0.24)
    a.box(x0, y0, 0, L, D, 9, '#6b4a2a')
    for k in range(int(L / 14)):
        p = P(x0 + 7 + k * 14, y0 + D + 0.1, 4.5)
        a.ellipse(p[0], p[1], 1.6, 1.3, '#e8b04a', None, op=0.8)
    a.rbox(x0, y0, 9, L, D, 13, col, r=5)
    sadu_band(a, lambda u, v: P(x0 + 4 + u, y0 + D + 0.2, 11 + v), L - 8, 7)
    n = max(2, int(L / 54))
    cw = (L - (16 if arm else 0)) / n
    band = ('#2a211d', '#f6ecd8', '#e8b04a', '#b8322f')
    for k in range(n):
        c = backs[k % len(backs)]
        cushion(a, 'x', x0 + k * cw + 1, y0 + 17, 22, cw - 2, 40, c, 14, band if c != backs[0] else ('#8e2f3a', '#f6ecd8', '#e8b04a', '#233a5e'))
    if arm:
        # the masnad: a firm bolster with gold bands
        a.rbox(x1 - 16, y0 + 4, 22, 15, D - 6, 18, '#233a5e', r=7.5)
        for k in range(3):
            yy = y0 + 10 + k * (D - 18) / 2
            a.line3([(x1 - 16, yy, 31), (x1 - 1, yy, 31)], '#e8b04a', 1.4, 0.9)
        e = P(x1 - 8.5, y0 + D - 2, 31)
        a.ellipse(e[0], e[1], 6.5, 7.5, '#2c4a78', ink('#233a5e'))
        a.ellipse(e[0], e[1], 3, 3.4, '#e8b04a', ink('#e8b04a'), 0.5)
    return 22


def brass_tray_table(r, cx, cy, rad=30, h=30):
    """A big round brass tray on a low folding wooden stand, engraved with a star."""
    a = r.a
    contact(r, cx - rad, cy - rad, 2 * rad, 2 * rad, 0.22, 2)
    for dx, dy in ((-rad * 0.55, -rad * 0.2), (rad * 0.55, -rad * 0.2), (-rad * 0.2, rad * 0.55), (rad * 0.4, rad * 0.45)):
        a.box(cx + dx - 2, cy + dy - 2, 0, 4, 4, h - 3, '#7a4a28')
    a.cyl(cx, cy, h - 3, rad, 3, '#c9902a', top='#e8b84a')
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.4" cy="0.35" r="0.8"><stop offset="0" stop-color="#fff0b0"/>'
                  f'<stop offset="0.5" stop-color="#e8b84a"/><stop offset="1" stop-color="#b8801c"/></radialGradient>')
    a.disc(cx, cy, h, rad - 1, f'url(#{gid})', '#8a5a10')
    a.disc(cx, cy, h + 0.05, rad * 0.78, 'none', '#a8721a', 0.6)
    pts = []
    for k in range(16):
        q = rad * (0.42 if k % 2 == 0 else 0.3)
        t = math.radians(k * 22.5)
        pts.append(P(cx + q * math.cos(t), cy + q * math.sin(t), h + 0.1))
    a.poly(pts, 'none', '#a8721a', 0.8)
    for k in range(12):
        t = math.radians(k * 30)
        p = P(cx + rad * 0.62 * math.cos(t), cy + rad * 0.62 * math.sin(t), h + 0.1)
        a.ellipse(p[0], p[1], 1.3, 0.7, '#a8721a', None)
    return h


def dallah(a, x, y, z, s=1.0, col='#d9a43a'):
    """A Gulf coffee pot: a wide base, a narrow waist, a domed lid with a finial and a long beak spout."""
    a.cyl(x, y, z, 7 * s, 2 * s, shade(col, 0.85))
    a.cone_cyl(x, y, z + 2 * s, 7 * s, 4 * s, 8 * s, col)
    a.cone_cyl(x, y, z + 10 * s, 4 * s, 2.6 * s, 4 * s, col)
    a.cone_cyl(x, y, z + 14 * s, 2.6 * s, 4.6 * s, 4 * s, col)
    a.cone_cyl(x, y, z + 18 * s, 4.6 * s, 1 * s, 4 * s, shade(col, 1.08))
    tip = P(x, y, z + 23.5 * s)
    a.ellipse(tip[0], tip[1], 1.4 * s, 1.6 * s, shade(col, 1.15), ink(col))
    b = P(x + 4 * s, y + 4 * s, z + 6 * s)
    a.path(f'M{b[0]:.1f},{b[1]:.1f} Q{b[0] + 10 * s:.1f},{b[1] - 4 * s:.1f} {b[0] + 13 * s:.1f},{b[1] - 15 * s:.1f}', 'none', ink(col), 3.2 * s)
    a.path(f'M{b[0]:.1f},{b[1]:.1f} Q{b[0] + 10 * s:.1f},{b[1] - 4 * s:.1f} {b[0] + 13 * s:.1f},{b[1] - 15 * s:.1f}', 'none', col, 2 * s)
    h = P(x - 4 * s, y - 4 * s, z + 16 * s)
    a.path(f'M{h[0]:.1f},{h[1]:.1f} q-6,2 -5,9 q1,5 4,6', 'none', ink(col), 1.6 * s)


def finjan(a, x, y, z):
    a.cone_cyl(x, y, z, 2.2, 3.2, 3.6, '#ffffff', top='#7a4a28')
    p = P(x, y, z + 1.8)
    a.line([(p[0] - 2.4, p[1]), (p[0] + 2.4, p[1])], '#2c6f8f', 0.8)


def calligraphy(r, wall, u0, z0, w=70, h=34):
    """A framed panel with a flowing gold brush line (not real words: a decorative swirl)."""
    def d(s):
        s.poly([(0, 0), (w, 0), (w, h), (0, h)], '#1f3b5c', None)
        s.path(f'M{w * 0.1},{h * 0.7} C{w * 0.25},{h * 0.15} {w * 0.35},{h * 0.95} {w * 0.5},{h * 0.45} '
               f'S{w * 0.75},{h * 0.2} {w * 0.88},{h * 0.62}', 'none', '#e8c06a', 2.6)
        s.path(f'M{w * 0.3},{h * 0.3} q4,-6 9,-2 M{w * 0.62},{h * 0.72} q5,3 10,-1', 'none', '#e8c06a', 1.6)
        for x, y in ((w * 0.2, h * 0.25), (w * 0.7, h * 0.3), (w * 0.45, h * 0.8)):
            s.ellipse(x, y, 1.6, 1.6, '#e8c06a', None)
    frame_pic(r, wall, u0, z0, w, h, d, border='#c99a3a')


def coffee_corner(r, x0, y0, w=40, d=36, h=58):
    """A small carved wooden cabinet by the wall with the dallah and little cups on it."""
    a = r.a
    contact(r, x0, y0, w, d, 0.22)
    a.box(x0, y0, 4, w, d, h - 4, '#8a5326')
    for lx, ly in ((x0 + 2, y0 + d - 5),):
        a.box(lx, ly, 0, 4, 4, 4, '#6b3a18')
    a.box(x0 + w - 6, y0 + d - 5, 0, 4, 4, 4, '#6b3a18')
    # two carved doors
    for k in range(2):
        xa = x0 + 3 + k * (w - 6) / 2
        xb = xa + (w - 6) / 2 - 1.5
        a.face([(xa, y0 + d + 0.05, 10), (xb, y0 + d + 0.05, 10), (xb, y0 + d + 0.05, h - 6), (xa, y0 + d + 0.05, h - 6)], '#a8693a')
        c = P((xa + xb) / 2, y0 + d + 0.1, (h + 4) / 2)
        pts = []
        for q in range(16):
            rr = 5.5 if q % 2 == 0 else 3.4
            t = math.radians(q * 22.5)
            pts.append((c[0] + rr * math.cos(t) * 0.9, c[1] + rr * math.sin(t)))
        a.poly(pts, '#e8c06a', '#6b3a18', 0.5)
    a.box(x0 - 1.5, y0 - 1, h, w + 3, d + 2, 3, '#6b3a18')
    return h + 3


def ceiling_lantern(r, x, y, z, col='#c99a3a'):
    a = r.a
    top = P(x, y, WALL_H)
    p = P(x, y, z)
    a.line([top, (p[0], p[1] - 22)], '#5a4030', 0.7)
    a.path(f'M{p[0] - 7},{p[1] - 22} L{p[0] + 7},{p[1] - 22} L{p[0] + 10},{p[1] - 12} L{p[0] + 8},{p[1]} L{p[0] - 8},{p[1]} L{p[0] - 10},{p[1] - 12} Z', col, ink(col))
    a.path(f'M{p[0] - 5},{p[1] - 18} L{p[0] + 5},{p[1] - 18} L{p[0] + 6},{p[1] - 3} L{p[0] - 6},{p[1] - 3} Z', '#ffe7a0', None, op=0.9)
    a.ellipse(p[0], p[1] - 10, 16, 16, '#ffe7a0', None, op=0.18)
    a.path(f'M{p[0] - 4},{p[1] - 22} L{p[0]},{p[1] - 28} L{p[0] + 4},{p[1] - 22}', col, ink(col))


@room('diwan')
def diwan(r):
    """The diwan: Gulf floor seating round two walls, a brass tray table on a Persian rug, the coffee corner."""
    a = r.a
    plain_shell(r, '#ecd3ad', '#f3e0c0', lambda: tiles(r, base='#efe0c4', line='#d6bf98', star='#2c6f8f'))
    arch_window(r, 'right', 96, 104, 80, 100)
    mashrabiya_panel(r, 'left', 96, 112, 64, 92)
    calligraphy(r, 'right', 196, 150, 66, 32)
    lantern_wall(r, 'right', 66, 150)
    lantern_wall(r, 'left', 186, 150)
    star_art(r, 'left', 40, 150, 34, '#8e2f3a', '#e0b049')
    persian_rug(r, 84, 92, 170, 150, main='#233a5e', border='#8e2f3a', field='#e0b049')
    seat_l = jalsa_y(r, 0, 0, 232, 56)
    seat_r = jalsa_x(r, 56, 184, 0, 56)
    tray_h = brass_tray_table(r, 166, 160, 32, 28)
    top = coffee_corner(r, 190, 4, 40, 36, 58)
    dallah(a, 200, 18, top, 1.0)
    for k in range(3):
        finjan(a, 216 + k * 5, 22 + (k % 2) * 4, top)
    plant(r, 250, 40, pot='#2c6f8f', s=0.9)
    floor_cushion(r, 232, 120, '#e8b04a', 34)
    floor_cushion(r, 236, 168, '#233a5e', 34)

    r.spot('seatL', 22, 50, 8, 222, seat_l, 'y', 1, 1.2)
    r.spot('seatR', 70, 168, 22, 50, seat_r, 'x', 1, 1.0)
    r.spot('tray', 148, 184, 142, 178, tray_h, 'x', 1, 0.7)
    r.spot('corner', 196, 228, 28, 38, top, 'x', 1, 0.3, small=True)
    r.spot('rug', 94, 246, 200, 236, 0.4, 'x', 1, 1.2)
    r.spot('rugL', 92, 128, 100, 196, 0.4, 'y', 1, 0.8)
    r.spot('rugN', 66, 226, 64, 118, 0.4, 'x', 2, 1.4)
    r.spot('rugE', 200, 226, 126, 200, 0.4, 'y', 1, 0.8)
    r.spot('cush', 236, 262, 124, 196, 11, 'y', 1, 0.6)
    r.spot('floorC', 62, 90, 120, 236, 0, 'y', 1, 0.9)
    r.spot('floorL', 60, 92, 240, 292, 0, 'y', 1, 1.0)
    r.spot('floorR', 206, 262, 70, 140, 0, 'x', 1, 1.0)
    r.block(0, 56, 0, 232, seat_l)           # seat cushions, then the cushions against the walls
    r.block(0, 17, 0, 232, 58)
    r.block(56, 184, 0, 56, seat_r)
    r.block(56, 184, 0, 17, 58)
    r.block(168, 184, 0, 56, 38)
    r.block(134, 198, 128, 192, tray_h)
    r.block(190, 230, 4, 40, top)
    r.block(238, 262, 28, 52, 60)
    r.block(232, 270, 120, 206, 11)


def counter_run(r, x0, x1, y0=0, d=56, h=88, col='#2c6f8f', top='#f2ece2'):
    """Kitchen cupboards along the right wall with a stone top, a sink and a two-burner hob."""
    a = r.a
    L = x1 - x0
    contact(r, x0, y0, L, d, 0.24)
    a.box(x0, y0, 0, L, d - 2, 8, shade(col, 0.6))
    a.box(x0, y0, 8, L, d, h - 12, col)
    n = int(L / 42)
    dw = L / n
    for k in range(n):
        xa, xb = x0 + k * dw + 2, x0 + (k + 1) * dw - 2
        a.face([(xa, y0 + d + 0.05, 12), (xb, y0 + d + 0.05, 12), (xb, y0 + d + 0.05, h - 8), (xa, y0 + d + 0.05, h - 8)], shade(col, 1.08))
        a.face([(xa + 4, y0 + d + 0.1, 18), (xb - 4, y0 + d + 0.1, 18), (xb - 4, y0 + d + 0.1, h - 14), (xa + 4, y0 + d + 0.1, h - 14)], shade(col, 0.95))
        p = P((xa + xb) / 2, y0 + d + 0.2, h - 18)
        a.ellipse(p[0], p[1], 3.4, 1.4, '#e0b049', ink('#e0b049'))
    a.box(x0 - 1, y0, h - 4, L + 2, d + 2, 4, top)
    return h


@room('kitchen')
def kitchen(r):
    """The kitchen: zellige tiles over the counter, a tall fridge, open shelves, a carved table in the middle."""
    a = r.a
    plain_shell(r, '#f6ead6', '#f8eedd', lambda: tiles(r, base='#eef2f3', line='#c9d6dc', star='#2c6f8f'))

    def splash(s):
        w, h = 236, 56
        s.poly([(0, 0), (w, 0), (w, h), (0, h)], '#f4f8f9', None)
        t = 14
        for i in range(int(w / t) + 1):
            for j in range(int(h / t) + 1):
                x, y = i * t, j * t
                c = '#2c6f8f' if (i + j) % 2 == 0 else '#3fa3a0'
                s.poly([(x + t / 2, y + 1.5), (x + t - 1.5, y + t / 2), (x + t / 2, y + t - 1.5), (x + 1.5, y + t / 2)], c, None, op=0.9)
                s.ellipse(x, y, 1.6, 1.6, '#e0b049', None)
        s.poly([(0, 0), (w, 0), (w, h), (0, h)], 'none', '#c9d6dc', 1)
    on_wall(a, 'right', 62, 88 + 56, splash)
    arch_window(r, 'left', 120, 118, 70, 84, frame='#ffffff', lattice='#2c6f8f')

    def jars(x, y, z):
        for k, (c, hh) in enumerate((('#e8c06a', 14), ('#d9774b', 11), ('#2c6f8f', 16), ('#f2ece2', 12), ('#3fa3a0', 13))):
            a.cyl(x + 8 + k * 16, y, z, 5, hh, c, top=shade(c, 1.2))
            a.cyl(x + 8 + k * 16, y, z + hh, 3.4, 2.5, '#8a5326')
    wall_shelf(r, 'right', 120, 170, 120, jars)
    lantern_wall(r, 'right', 40, 160)
    # fridge at the back of the left wall
    contact(r, 0, 4, 58, 64, 0.26)
    a.rbox(0, 4, 0, 58, 64, 176, '#9fd3cf', r=8)
    a.face([(58.05, 10, 112), (58.05, 64, 112), (58.05, 64, 113.2), (58.05, 10, 113.2)], '#6fa8a4', None)
    for z0, z1 in ((120, 150), (40, 100)):
        a.box(58, 56, z0, 3, 3, z1 - z0, '#d9d2c8')
    calligraphy(r, 'left', 196, 150, 60, 30)
    h = counter_run(r, 70, 300, 0, 56, 88)
    # sink and hob on the counter top
    a.face([(80, 10, h + 0.1), (118, 10, h + 0.1), (118, 42, h + 0.1), (80, 42, h + 0.1)], '#c9d0d4', '#8a959a', 0.8)
    a.face([(84, 14, h + 0.15), (114, 14, h + 0.15), (114, 38, h + 0.15), (84, 38, h + 0.15)], '#9aa6ab', None)
    a.cyl(99, 6, h, 2, 16, '#c9d0d4')
    for cx in (196, 218):
        a.disc(cx, 24, h + 0.2, 8, '#2b2e38', '#111')
        a.disc(cx, 24, h + 0.3, 4, '#555b66', None)
    dallah(a, 176, 14, h, 0.9, '#c98a4e')
    # open shelves along the left wall
    cub = cabinet_x(r, 0, 100, 40, 116, 86, col='#f4ede2', trim='#2c6f8f', inner='#e6dccb')
    tb = coffee_table(r, 120, 140, 96, 60, 70, top='#c98a4e', inlay='#f2d38a')
    st1 = stool_wood(r, 136, 222, 15, 42, seat='#2c6f8f')
    st2 = stool_wood(r, 196, 222, 15, 42, seat='#d9774b')

    r.spot('counterA', 124, 166, 12, 48, h, 'x', 1, 0.7)
    r.spot('counterB', 184, 220, 38, 50, h, 'x', 1, 0.4)
    r.spot('shelf', 8, 32, 106, 212, 89, 'y', 1, 0.9)
    cubby_spots(r, 'cubby', cub, 'x', 40)
    r.spot('table', 126, 210, 146, 194, tb, 'x', 1, 1.3)
    r.spot('stool1', 126, 146, 212, 232, st1, 'x', 1, 0.2, small=True)
    r.spot('stool2', 186, 206, 212, 232, st2, 'x', 1, 0.2, small=True)
    r.spot('floorL', 50, 112, 226, 292, 0, 'y', 1, 1.0)
    r.spot('floorR', 222, 270, 70, 150, 0, 'x', 1, 1.0)
    r.spot('floorM', 120, 216, 62, 132, 0, 'x', 2, 1.2)
    r.spot('floorC', 46, 114, 110, 222, 0, 'y', 2, 1.4)
    r.spot('floorF', 222, 262, 150, 212, 0, 'y', 1, 0.9)
    r.spot('floorB', 62, 116, 62, 104, 0, 'x', 1, 0.8)
    r.block(0, 58, 4, 68, 176)
    r.block(70, 300, 0, 56, 88)
    r.block(0, 40, 100, 216, 89)
    r.block(120, 216, 140, 200, 70)
    r.block(121, 151, 207, 237, 44)
    r.block(181, 211, 207, 237, 44)


def fountain(r, cx, cy, rad=40, h=24):
    """A round tiled fountain: a blue-and-white basin, water, a little bowl spilling over on a column."""
    a = r.a
    contact(r, cx - rad, cy - rad, 2 * rad, 2 * rad, 0.24, 3)
    a.cyl(cx, cy, 0, rad, h, '#2c6f8f', top='#f2ece2')
    base = P(cx, cy, h * 0.5)
    rx = rad * math.sqrt(2) * C
    for k in range(-6, 7):
        x = base[0] + k * rx / 7
        a.ellipse(x, base[1] + 2, 2.6, 2.6, '#f2ece2', None, op=0.85)
    a.disc(cx, cy, h + 0.1, rad - 5, '#7fc7e0', '#2c6f8f', 0.8)
    a.disc(cx - 6, cy - 6, h + 0.2, rad * 0.4, '#bfe8f4', None, op=0.6)
    a.cyl(cx, cy, h, 5, 30, '#f2ece2')
    a.cone_cyl(cx, cy, h + 30, 6, 13, 6, '#2c6f8f', top='#7fc7e0')
    top = P(cx, cy, h + 36)
    for dx in (-10, -4, 4, 10):
        a.path(f'M{top[0] + dx * 0.6:.1f},{top[1]:.1f} Q{top[0] + dx * 1.6:.1f},{top[1] + 4:.1f} {top[0] + dx * 1.9:.1f},{top[1] + 34:.1f}', 'none', '#bfe8f4', 1.4, 0.8)
    return h


def door_arch(r, wall, u0, w=70, h=150, col='#7a4a28'):
    """A carved wooden double door under a pointed arch, studded with brass."""
    def d(s):
        ah = w * 0.5
        s.path(f'M{-8},{h} L{-8},{ah} Q{-8},{-10 - ah * 0.2} {w / 2},{-14 - ah * 0.1} Q{w + 8},{-10 - ah * 0.2} {w + 8},{ah} L{w + 8},{h} Z', '#e8d2a8', ink('#e8d2a8'))
        inner = f'M0,{h} L0,{ah} Q0,{-ah * 0.2} {w / 2},{-4 - ah * 0.1} Q{w},{-ah * 0.2} {w},{ah} L{w},{h} Z'
        g = s.grad([(0, shade(col, 1.15)), (1, shade(col, 0.85))], 0, 0, 0, 1)
        s.path(inner, g, ink(col))
        s.line([(w / 2, 0), (w / 2, h)], shade(col, 0.6), 1.4)
        for side in (0, 1):
            x0 = 6 + side * (w / 2)
            for j, (y0, y1) in enumerate(((ah + 6, ah + 46), (ah + 54, h - 8))):
                s.poly([(x0, y0), (x0 + w / 2 - 12, y0), (x0 + w / 2 - 12, y1), (x0, y1)], shade(col, 0.9), shade(col, 0.6), 0.8)
            for y in range(int(ah + 4), int(h - 4), 12):
                for x in (x0 - 2, x0 + w / 2 - 10):
                    s.ellipse(x, y, 1.4, 1.4, '#e8c06a', ink('#e8c06a'), 0.4)
        s.ellipse(w / 2 - 5, h * 0.62, 2.6, 2.6, '#e8c06a', ink('#e8c06a'))
        s.ellipse(w / 2 + 5, h * 0.62, 2.6, 2.6, '#e8c06a', ink('#e8c06a'))
    on_wall(r.a, wall, u0, h, d)


def bougainvillea(r, wall, span, z):
    a = r.a
    rnd = random.Random(7)
    for k in range(70):
        u = span[0] + (span[1] - span[0]) * rnd.random()
        zz = z - rnd.random() * 26 * (0.4 + 0.6 * math.sin(math.pi * (u - span[0]) / (span[1] - span[0])))
        p = P(0.6, u, zz) if wall == 'left' else P(u, 0.6, zz)
        if k % 3 == 0:
            a.ellipse(p[0], p[1], 5, 3.4, '#4f9a3a', None, op=0.9)
        else:
            c = rnd.choice(['#e94e9b', '#d63384', '#f27bb7'])
            a.ellipse(p[0], p[1], 3.2, 2.6, c, ink(c), 0.3)


def bench_x(r, x0, x1, y0=4, d=44, h=42, col='#8a5326', seat_col='#2c6f8f'):
    a = r.a
    L = x1 - x0
    contact(r, x0, y0, L, d, 0.24)
    for lx in (x0 + 3, x1 - 8):
        a.box(lx, y0 + 3, 0, 5, d - 6, h - 4, shade(col, 0.9))
    a.box(x0, y0, h - 6, L, d, 4, col)
    a.rbox(x0 + 2, y0 + 2, h - 2, L - 4, d - 4, 7, seat_col, r=4)
    sadu_band(a, lambda u, v: P(x0 + 6 + u, y0 + d - 1.8, h + v - 1), L - 12, 5)
    for k in range(2):
        cushion(a, 'x', x0 + 8 + k * (L - 56), y0 + 15, h + 4, 38, 30, ['#e8b04a', '#b8322f'][k], 11,
                ('#2a211d', '#f6ecd8', '#2c6f8f', '#b8322f'))
    return h + 5


@room('courtyard')
def courtyard(r):
    """The courtyard (الحوش): terracotta star tiles, a zellige dado, a studded door, bougainvillea and string lights,
    a palm, clay water jars, a tiled fountain, a bench with cushions, and floor seating on a Sadu rug."""
    a = r.a
    plain_shell(r, '#e9cfa2', '#efd9b0', lambda: tiles(r, base='#e2b085', line='#c48a5e', star='#2c6f8f', s=36), skirting='#d9b98a')

    def dado(length):
        def d(s):
            hh = 34
            s.poly([(0, 0), (length, 0), (length, hh), (0, hh)], '#f4efe4', None)
            t = 11
            for i in range(int(length / t) + 1):
                for j in range(3):
                    x, y = i * t, j * t
                    c = ['#2c6f8f', '#3fa3a0', '#e0b049'][(i + j) % 3]
                    s.poly([(x + t / 2, y + 1.2), (x + t - 1.2, y + t / 2), (x + t / 2, y + t - 1.2), (x + 1.2, y + t / 2)], c, None, op=0.95)
            s.poly([(0, -3), (length, -3), (length, 0), (0, 0)], '#c48a5e', None)
            s.poly([(0, 0), (length, 0), (length, hh), (0, hh)], 'none', '#c9b8a6', 0.8)
        return d
    on_wall(a, 'right', 0, 37, dado(520))
    on_wall(a, 'left', 0, 37, dado(116))
    on_wall(a, 'left', 196, 37, dado(324))
    door_arch(r, 'left', 120, 72, 150)
    bougainvillea(r, 'right', (20, 300), 236)
    bougainvillea(r, 'left', (10, 110), 226)
    fairy_lights(r, 'right', 214, (40, 300))
    fairy_lights(r, 'left', 214, (196, 300))
    lantern_wall(r, 'left', 104, 150)
    lantern_wall(r, 'left', 206, 150)
    mashrabiya_panel(r, 'right', 40, 120, 56, 80)
    arch_window(r, 'right', 130, 112, 60, 76, frame='#f4efe4', lattice='#2c6f8f')
    # a palm in a big tiled pot in the far corner
    a.cone_cyl(26, 26, 0, 18, 22, 34, '#2c6f8f', top='#5a3a22')
    pp = P(26, 26, 17)
    for k in range(-3, 4):
        a.ellipse(pp[0] + k * 7, pp[1] + 4, 2.2, 2.2, '#f2ece2', None, op=0.9)
    trunk = [P(26 + k * 0.8, 26, 34 + k * 10) for k in range(10)]
    for k in range(9):
        p0, p1 = trunk[k], trunk[k + 1]
        a.path(f'M{p0[0] - 6:.1f},{p0[1]:.1f} L{p1[0] - 5:.1f},{p1[1]:.1f} L{p1[0] + 5:.1f},{p1[1]:.1f} L{p0[0] + 6:.1f},{p0[1]:.1f} Z', '#9a6a3a', '#5a3a1a', 0.6)
        a.path(f'M{p0[0] - 6:.1f},{p0[1]:.1f} Q{p0[0]:.1f},{p0[1] - 5:.1f} {p0[0] + 6:.1f},{p0[1]:.1f}', 'none', '#5a3a1a', 1)
    tx, ty = trunk[-1]
    for ang in (-170, -145, -120, -95, -70, -45, -20, 5, 175, 150):
        t = math.radians(ang)
        ex, ey = tx + math.cos(t) * 62, ty + math.sin(t) * 26 + 30
        mx, my = tx + math.cos(t) * 34, ty + math.sin(t) * 34 - 10
        a.path(f'M{tx:.1f},{ty:.1f} Q{mx:.1f},{my:.1f} {ex:.1f},{ey:.1f}', 'none', '#2f6f2c', 8)
        a.path(f'M{tx:.1f},{ty:.1f} Q{mx:.1f},{my:.1f} {ex:.1f},{ey:.1f}', 'none', '#5cb04a', 5)
        for q in range(1, 7):
            u = q / 7
            bx = (1 - u) ** 2 * tx + 2 * (1 - u) * u * mx + u * u * ex
            by = (1 - u) ** 2 * ty + 2 * (1 - u) * u * my + u * u * ey
            a.line([(bx, by), (bx + math.cos(t + 1.2) * 9, by + 8)], '#3f8a3a', 2.2)
            a.line([(bx, by), (bx + math.cos(t - 1.2) * 9, by + 8)], '#4f9a3a', 2.2)
    for dx in (-5, 0, 5):
        a.ellipse(tx + dx, ty + 6, 3.4, 3.4, '#c98a2a', ink('#c98a2a'))
    # clay water jars on a little stand by the left wall
    a.box(4, 62, 0, 30, 46, 12, '#8a5326')
    for (y, s_, c) in ((72, 1.0, '#c9744a'), (94, 0.85, '#b8623a')):
        a.cone_cyl(18, y, 12, 6 * s_, 11 * s_, 12 * s_, c)
        a.cone_cyl(18, y, 12 + 12 * s_, 11 * s_, 5 * s_, 10 * s_, c)
        a.cyl(18, y, 12 + 22 * s_, 4 * s_, 3, shade(c, 0.85))
        q = P(18, y, 12 + 10 * s_)
        a.line([(q[0] - 9 * s_, q[1]), (q[0] + 9 * s_, q[1])], '#f2ece2', 0.9, 0.8)
    seat = bench_x(r, 150, 244, 4, 44, 42)
    fh = fountain(r, 112, 112, 36, 24)
    # a Sadu rug with floor cushions and a little brass tray: the outdoor majlis
    rug_sadu(r, 150, 150, 96, 80, '#b8322f')
    cushion(a, 'x', 156, 156, 0.5, 30, 22, '#233a5e', 10, ('#2a211d', '#f6ecd8', '#e8b04a', '#b8322f'), lean=0.3)
    cushion(a, 'x', 192, 156, 0.5, 30, 22, '#e8b04a', 10, ('#8e2f3a', '#f6ecd8', '#2c6f8f', '#233a5e'), lean=0.3)
    th = brass_tray_table(r, 210, 200, 18, 20)
    dallah(a, 204, 196, th, 0.75)
    finjan(a, 218, 204, th)
    finjan(a, 214, 196, th)
    plant(r, 268, 150, pot='#2c6f8f', s=0.9)
    plant(r, 56, 210, pot='#c9744a', s=0.8)

    r.spot('bench', 156, 236, 18, 44, seat, 'x', 1, 1.0)
    r.spot('rim', 98, 126, 144, 148, fh, 'x', 1, 0.4, small=True)
    r.spot('jars', 8, 30, 64, 104, 12, 'y', 1, 0.3, small=True)
    r.spot('rug', 152, 240, 176, 186, 0.4, 'x', 1, 0.8)
    r.spot('rugF', 152, 188, 190, 226, 0.4, 'x', 1, 0.6)
    r.spot('floorN', 160, 262, 56, 140, 0, 'x', 2, 1.5)
    r.spot('floorW', 40, 76, 120, 196, 0, 'y', 1, 1.0)
    r.spot('floorF', 76, 146, 156, 230, 0, 'x', 2, 1.5)
    r.spot('floorR', 248, 280, 168, 230, 0, 'y', 1, 0.8)
    r.spot('floorBack', 46, 150, 46, 74, 0, 'x', 1, 1.0)
    r.spot('floorDoor', 40, 74, 196, 250, 0, 'y', 1, 0.8)
    r.block(150, 244, 4, 48, seat - 5)
    r.block(150, 244, 4, 22, seat + 30)
    r.block(76, 148, 76, 148, fh)
    r.block(104, 120, 104, 120, fh + 36)
    r.block(8, 44, 8, 44, 34)
    r.block(4, 34, 62, 108, 40)
    r.block(152, 226, 150, 172, 22)
    r.block(192, 228, 182, 218, th + 18)
    r.block(256, 280, 138, 162, 56)
    r.block(44, 68, 198, 222, 50)


def courtyard(r):
    """The courtyard (الحوش): terracotta star tiles, a tiled fountain, a studded door, bougainvillea, a palm, a bench."""
    a = r.a
    plain_shell(r, '#e9cfa2', '#efd9b0', lambda: tiles(r, base='#e2b085', line='#c48a5e', star='#2c6f8f', s=36), skirting='#d9b98a')
    door_arch(r, 'left', 120, 72, 150)
    bougainvillea(r, 'right', (20, 300), 230)
    bougainvillea(r, 'left', (10, 110), 220)
    lantern_wall(r, 'left', 104, 150)
    lantern_wall(r, 'left', 206, 150)
    mashrabiya_panel(r, 'right', 40, 120, 56, 80)
    # a palm in a big pot in the far corner
    a.cone_cyl(26, 26, 0, 18, 22, 34, '#c9744a', top='#5a3a22')
    trunk = [P(26 + k * 0.8, 26, 34 + k * 10) for k in range(10)]
    for k in range(9):
        p0, p1 = trunk[k], trunk[k + 1]
        a.path(f'M{p0[0] - 6:.1f},{p0[1]:.1f} L{p1[0] - 5:.1f},{p1[1]:.1f} L{p1[0] + 5:.1f},{p1[1]:.1f} L{p0[0] + 6:.1f},{p0[1]:.1f} Z', '#9a6a3a', '#5a3a1a', 0.6)
        a.path(f'M{p0[0] - 6:.1f},{p0[1]:.1f} Q{p0[0]:.1f},{p0[1] - 5:.1f} {p0[0] + 6:.1f},{p0[1]:.1f}', 'none', '#5a3a1a', 1)
    tx, ty = trunk[-1]
    for ang in (-170, -145, -120, -95, -70, -45, -20, 5, 175, 150):
        t = math.radians(ang)
        ex, ey = tx + math.cos(t) * 62, ty + math.sin(t) * 26 + 30
        mx, my = tx + math.cos(t) * 34, ty + math.sin(t) * 34 - 10
        a.path(f'M{tx:.1f},{ty:.1f} Q{mx:.1f},{my:.1f} {ex:.1f},{ey:.1f}', 'none', '#2f6f2c', 8)
        a.path(f'M{tx:.1f},{ty:.1f} Q{mx:.1f},{my:.1f} {ex:.1f},{ey:.1f}', 'none', '#5cb04a', 5)
        for q in range(1, 7):
            u = q / 7
            bx = (1 - u) ** 2 * tx + 2 * (1 - u) * u * mx + u * u * ex
            by = (1 - u) ** 2 * ty + 2 * (1 - u) * u * my + u * u * ey
            a.line([(bx, by), (bx + math.cos(t + 1.2) * 9, by + 8)], '#3f8a3a', 2.2)
            a.line([(bx, by), (bx + math.cos(t - 1.2) * 9, by + 8)], '#4f9a3a', 2.2)
    for dx in (-5, 0, 5):
        a.ellipse(tx + dx, ty + 6, 3.4, 3.4, '#c98a2a', ink('#c98a2a'))
    persian_rug(r, 70, 200, 120, 90, main='#b8322f', border='#2a211d', field='#e8b04a')
    seat = bench_x(r, 150, 244, 4, 44, 42)
    fh = fountain(r, 120, 120, 40, 24)
    plant(r, 244, 150, pot='#2c6f8f', s=1.0)
    for k, (x, y, c) in enumerate(((210, 220, '#e8b04a'), (250, 210, '#b8322f'))):
        floor_cushion(r, x, y, c, 38)
    th = brass_tray_table(r, 128, 248, 20, 22)
    dallah(a, 122, 244, th, 0.8)
    finjan(a, 136, 252, th)

    r.spot('bench', 156, 236, 18, 44, seat, 'x', 1, 1.0)
    r.spot('rim', 106, 134, 152, 156, fh, 'x', 1, 0.4, small=True)
    r.spot('rugA', 76, 102, 206, 286, 0.4, 'y', 1, 0.7)
    r.spot('rugB', 154, 186, 206, 286, 0.4, 'y', 1, 0.7)
    r.spot('cushions', 212, 286, 214, 246, 11, 'x', 1, 0.5)
    r.spot('floorL', 40, 70, 160, 290, 0, 'y', 1, 1.0)
    r.spot('floorR', 196, 262, 66, 140, 0, 'x', 1, 1.0)
    r.spot('floorM', 70, 190, 170, 196, 0, 'x', 1, 0.8)
    r.block(150, 244, 4, 48, seat - 5)
    r.block(150, 244, 4, 22, seat + 30)
    r.block(108, 148, 228, 268, th + 20)
    r.block(80, 160, 80, 160, fh)
    r.block(110, 130, 110, 130, fh + 36)
    r.block(8, 44, 8, 44, 34)
    r.block(232, 256, 138, 162, 60)



# ================= THREE MORE ROOMS: the desert tent, grandma's room, the rooftop =================

def mandoos(r, x0, y0, w, d, h, face='y', col='#7a3f1c'):
    """The Gulf bride's chest: dark wood covered in brass bands, studs and a star, on little feet.
    face 'y' means its front looks into the room along +y (it stands against the right wall)."""
    a = r.a
    contact(r, x0, y0, w, d, 0.26)
    for fx, fy in ((x0 + 1, y0 + 1), (x0 + w - 5, y0 + 1), (x0 + 1, y0 + d - 5), (x0 + w - 5, y0 + d - 5)):
        a.box(fx, fy, 0, 4, 4, 5, '#3a1f0c')
    a.box(x0, y0, 5, w, d, h - 11, col)
    a.rbox(x0 - 1, y0 - 1, h - 6, w + 2, d + 2, 6, shade(col, 1.08), r=2)
    gold = '#e0b049'
    if face == 'y':
        fy = y0 + d + 0.1
        for zz in (9, h - 9):
            a.face([(x0 + 1, fy, zz - 1.4), (x0 + w - 1, fy, zz - 1.4), (x0 + w - 1, fy, zz + 1.4), (x0 + 1, fy, zz + 1.4)], gold, ink(gold), 0.4)
        n = int(w / 14)
        for k in range(n + 1):
            xx = x0 + 3 + k * (w - 6) / n
            a.face([(xx - 1.2, fy, 10), (xx + 1.2, fy, 10), (xx + 1.2, fy, h - 10), (xx - 1.2, fy, h - 10)], gold, None, op=0.85)
            for zz in (14, (h) / 2, h - 14):
                p = P(xx, fy + 0.1, zz)
                a.ellipse(p[0], p[1], 1.3, 1.3, '#fff0b0', ink(gold), 0.4)
        c = P(x0 + w / 2, fy + 0.2, h / 2)
        pts = [(c[0] + (7 if q % 2 == 0 else 4) * math.cos(math.radians(q * 22.5)), c[1] + (7 if q % 2 == 0 else 4) * math.sin(math.radians(q * 22.5))) for q in range(16)]
        a.poly(pts, gold, ink(gold), 0.6)
        a.ellipse(c[0], c[1], 2, 2, '#b8322f', None)
    else:
        fx = x0 + w + 0.1
        for zz in (9, h - 9):
            a.face([(fx, y0 + 1, zz - 1.4), (fx, y0 + d - 1, zz - 1.4), (fx, y0 + d - 1, zz + 1.4), (fx, y0 + 1, zz + 1.4)], gold, ink(gold), 0.4)
        n = int(d / 14)
        for k in range(n + 1):
            yy = y0 + 3 + k * (d - 6) / n
            a.face([(fx, yy - 1.2, 10), (fx, yy + 1.2, 10), (fx, yy + 1.2, h - 10), (fx, yy - 1.2, h - 10)], gold, None, op=0.85)
            for zz in (14, h / 2, h - 14):
                p = P(fx + 0.1, yy, zz)
                a.ellipse(p[0], p[1], 1.3, 1.3, '#fff0b0', ink(gold), 0.4)
        c = P(fx + 0.2, y0 + d / 2, h / 2)
        pts = [(c[0] + (7 if q % 2 == 0 else 4) * math.cos(math.radians(q * 22.5)), c[1] + (7 if q % 2 == 0 else 4) * math.sin(math.radians(q * 22.5))) for q in range(16)]
        a.poly(pts, gold, ink(gold), 0.6)
        a.ellipse(c[0], c[1], 2, 2, '#b8322f', None)
    return h


def tent_walls(r):
    """Bedouin tent walls: woven goat-hair stripes with Sadu triangle bands, tied to poles."""
    a = r.a
    big = 520
    bands = [('#3a2a22', 34), ('#f1e2c4', 10), ('#b8322f', 22), ('#f1e2c4', 10), ('#2a211d', 44), ('#e8b04a', 8),
             ('#3a2a22', 30), ('#f1e2c4', 10), ('#1f3b5c', 18), ('#f1e2c4', 10), ('#2a211d', 60), ('#b8322f', 12), ('#3a2a22', 60)]

    def wall(s):
        y = 0
        for c, hh in bands:
            s.poly([(0, y), (big, y), (big, y + hh), (0, y + hh)], c, None)
            if c in ('#b8322f', '#1f3b5c') and hh > 14:
                x, flip = 0, False
                while x < big:
                    if flip:
                        s.poly([(x, y + 2), (x + 12, y + 2), (x + 6, y + hh - 2)], '#f6ecd8', None)
                    else:
                        s.poly([(x, y + hh - 2), (x + 12, y + hh - 2), (x + 6, y + 2)], '#e8b04a', None)
                    x += 12
                    flip = not flip
            y += hh
        # the weave: faint threads
        for k in range(0, int(y), 4):
            s.line([(0, k), (big, k)], '#000000', 0.3, 0.08)
    on_wall(a, 'left', 0, WALL_H, wall)
    on_wall(a, 'right', 0, WALL_H, wall)
    a.line3([(0, 0, 0), (0, 0, WALL_H)], '#1a120d', 1.2)
    # tent poles and the sag of the cloth between them
    for wall_, u in (('left', 150), ('left', 300), ('right', 150), ('right', 300)):
        p0 = (0.5, u, 0) if wall_ == 'left' else (u, 0.5, 0)
        p1 = (0.5, u, WALL_H) if wall_ == 'left' else (u, 0.5, WALL_H)
        a.line3([p0, p1], '#7a4a28', 5)
        a.line3([p0, p1], '#a8693a', 2.6)
    soft(a, [(0, 0, 0), (520, 0, 0), (520, 8, 0), (8, 8, 0), (8, 520, 0), (0, 520, 0)], op=0.3, sd=4)


def sand_floor(r):
    a = r.a
    big = 520
    a.face([(0, 0, 0), (big, 0, 0), (big, big, 0), (0, big, 0)], '#e7c48f', None)
    rnd = random.Random(7)
    for _ in range(900):
        x, y = rnd.uniform(0, big), rnd.uniform(0, big)
        p = P(x, y, 0)
        a.ellipse(p[0], p[1], rnd.uniform(0.4, 1.2), rnd.uniform(0.3, 0.7), rnd.choice(['#d4ab72', '#f2d7a8', '#c99a62']), None, op=0.7)
    for k in range(14):
        y = 20 + k * 30
        a.path('M' + ' L'.join(f'{P(x, y + 4 * math.sin(x / 30 + k), 0)[0]:.1f},{P(x, y + 4 * math.sin(x / 30 + k), 0)[1]:.1f}' for x in range(0, big, 10)), 'none', '#d4ab72', 0.8, 0.5)


def fire_pit(r, cx, cy, s=22):
    """A square brass-edged fire box (kanoon) on sand: glowing coals, a kettle and the dallah by the fire."""
    a = r.a
    contact(r, cx - s, cy - s, 2 * s, 2 * s, 0.28, 3)
    a.box(cx - s, cy - s, 0, 2 * s, 2 * s, 14, '#8a5326', top='#5a3418')
    a.box(cx - s - 1, cy - s - 1, 14, 2 * s + 2, 2 * s + 2, 2, '#e0b049')
    a.face([(cx - s + 3, cy - s + 3, 16.1), (cx + s - 3, cy - s + 3, 16.1), (cx + s - 3, cy + s - 3, 16.1), (cx - s + 3, cy + s - 3, 16.1)], '#3a2418', None)
    rnd = random.Random(3)
    for _ in range(26):
        x, y = cx + rnd.uniform(-s + 6, s - 6), cy + rnd.uniform(-s + 6, s - 6)
        p = P(x, y, 16.4)
        c = rnd.choice(['#ff7a1a', '#ffb347', '#d9381e', '#4a2a1a'])
        a.ellipse(p[0], p[1], rnd.uniform(1.6, 3.2), rnd.uniform(1, 1.8), c, None)
    g = P(cx, cy, 20)
    a.ellipse(g[0], g[1], 24, 12, '#ff9a3a', None, op=0.2)
    a.line3([(cx - s + 4, cy - s + 4, 16), (cx + s - 4, cy + s - 4, 16)], '#2b2e38', 1.4)
    dallah(a, cx - 6, cy - 4, 16, 0.9, '#d9a43a')
    return 16


def folded_blankets(r, x0, y0, w, d, cols=('#b8322f', '#233a5e', '#e8b04a', '#f1e2c4')):
    a = r.a
    contact(r, x0, y0, w, d, 0.22)
    z = 0
    for k, c in enumerate(cols):
        a.rbox(x0 + (k % 2), y0 + (k % 2), z, w - 1, d - 1, 9, c, r=3)
        z += 9
    return z


def tent(r):
    """The desert tent (البر): Sadu-striped walls, floor seating, a fire box with the dallah, a studded chest."""
    a = r.a
    tent_walls(r)
    sand_floor(r)
    persian_rug(r, 60, 70, 200, 180, main='#8e2f3a', border='#2a211d', field='#e8b04a')
    rug_sadu(r, 70, 250, 150, 50, '#b8322f')
    ceiling_lantern(r, 150, 110, 170, '#c99a3a')
    ceiling_lantern(r, 90, 200, 180, '#c99a3a')
    seat_l = jalsa_y(r, 0, 0, 240, 56, col='#233a5e', backs=('#b8322f', '#f1e2c4', '#e8b04a'))
    top = mandoos(r, 80, 2, 96, 44, 54, 'y')
    bl = folded_blankets(r, 196, 4, 56, 40)
    fp = fire_pit(r, 160, 160, 22)
    plant(r, 268, 40, pot='#c9744a', s=0.9)
    floor_cushion(r, 230, 190, '#b8322f', 36)
    floor_cushion(r, 230, 110, '#233a5e', 36)

    r.spot('seatL', 22, 50, 8, 230, seat_l, 'y', 1, 1.3)
    r.spot('chest', 86, 170, 10, 42, top, 'x', 1, 0.8)
    r.spot('blankets', 202, 246, 10, 40, bl, 'x', 1, 0.4, small=True)
    r.spot('rugN', 66, 254, 56, 120, 0.4, 'x', 2, 1.5)
    r.spot('rugW', 68, 128, 120, 246, 0.4, 'y', 2, 1.4)
    r.spot('rugS', 128, 222, 192, 246, 0.4, 'x', 1, 1.0)
    r.spot('sadu', 76, 214, 256, 296, 0.5, 'x', 1, 0.9)
    r.spot('cushA', 232, 262, 192, 222, 11, 'x', 1, 0.3, small=True)
    r.spot('cushB', 232, 262, 112, 142, 11, 'x', 1, 0.3, small=True)
    r.spot('floorR', 262, 300, 60, 180, 0, 'y', 1, 0.8)
    r.spot('floorL', 40, 66, 246, 300, 0, 'y', 1, 0.7)
    r.block(0, 56, 0, 240, seat_l)
    r.block(0, 17, 0, 240, 58)
    r.block(80, 176, 2, 46, top)
    r.block(196, 252, 4, 44, bl)
    r.block(138, 182, 138, 182, fp + 20)
    r.block(256, 280, 28, 52, 56)
    r.block(228, 268, 188, 228, 11)
    r.block(228, 268, 108, 148, 11)


def wallpaper(r, wall, col='#f4e4c8', motif='#d9b57a', band='#8e2f3a'):
    """A patterned wall: little gold diamonds, a dado rail and a darker band below it."""
    a = r.a

    def d(s):
        for i in range(0, 520, 26):
            for j in range(0, 230, 30):
                x, y = i + (13 if (j // 30) % 2 else 0), j + 10
                s.poly([(x, y - 5), (x + 4, y), (x, y + 5), (x - 4, y)], motif, None, op=0.55)
        s.poly([(0, 228), (520, 228), (520, 236), (0, 236)], '#ffffff', None, op=0.9)
        s.poly([(0, 236), (520, 236), (520, 320), (0, 320)], band, None, op=0.9)
        for i in range(0, 520, 20):
            s.poly([(i, 250), (i + 10, 260), (i, 270), (i - 10, 260)], '#e0b049', None, op=0.5)
    on_wall(a, wall, 0, WALL_H, d)


def sewing_table(r, x0, y0, w=36, d=60, h=72):
    """A treadle sewing machine on its iron-legged table, against the left wall."""
    a = r.a
    contact(r, x0, y0, w, d, 0.22)
    for yy in (y0 + 3, y0 + d - 6):
        a.box(x0 + 4, yy, 0, 3, 3, h - 4, '#2b2e38')
        a.box(x0 + w - 8, yy, 0, 3, 3, h - 4, '#2b2e38')
    a.box(x0 + 4, y0 + 3, 10, w - 9, 3, 3, '#2b2e38')
    a.box(x0, y0, h - 4, w, d, 4, '#8a5326')
    # the machine
    a.rbox(x0 + 6, y0 + 10, h, 16, 38, 5, '#2b2e38', r=2)
    a.rbox(x0 + 8, y0 + 12, h + 5, 10, 8, 18, '#2b2e38', r=3)
    a.rbox(x0 + 8, y0 + 12, h + 18, 10, 34, 7, '#2b2e38', r=3)
    a.box(x0 + 11, y0 + 40, h + 5, 4, 4, 13, '#c9d0d4')
    p = P(x0 + 14, y0 + 26, h + 21)
    a.path(f'M{p[0] - 8},{p[1]} q8,-5 16,0', 'none', '#e0b049', 1.2)
    a.cyl(x0 + 13, y0 + 8, h + 14, 4, 3, '#c9d0d4')
    return h


def grandma(r):
    """Grandma's room (غرفة اليدّة): a carved wooden bed, the bride's chest, a sewing machine, old photos."""
    a = r.a
    shell(r, '#f4e4c8', '#f7ead2', '#c98f5c', seed=9)
    wallpaper(r, 'left')
    wallpaper(r, 'right')
    arch_window(r, 'right', 210, 116, 64, 84, frame='#fbf7f0', lattice='#8a5326')
    calligraphy(r, 'left', 206, 152, 58, 30)

    def photo(s):
        s.poly([(0, 0), (30, 0), (30, 38), (0, 38)], '#e8dcc0', None)
        s.path('M8,24 Q9,10 15,10 Q21,10 22,24 Z', '#6b5a48', None)
        s.ellipse(15, 18, 4.6, 5.4, '#d9c2a0', None)
        s.poly([(6, 38), (24, 38), (22, 26), (8, 26)], '#8a7a66', None)
    frame_pic(r, 'left', 96, 150, 30, 38, photo, border='#8a5326')
    frame_pic(r, 'left', 136, 140, 30, 38, photo, border='#c99a3a')
    persian_rug(r, 100, 118, 160, 140, main='#8e2f3a', border='#233a5e', field='#e8c06a')
    bed = bed_x(r, 0, 4, 190, 96, frame='#7a4a28', sheet='#fbf4e6', blanket='#8e2f3a', pillow='#f6ecd8', pattern='stars')
    st = mandoos(r, 0, 118, 46, 84, 52, 'x')
    sw = sewing_table(r, 0, 212, 36, 58, 72)
    pouf(r, 238, 136, 17, 34, '#e8b04a', '#f2d38a')
    plant(r, 272, 60, pot='#2c6f8f', s=0.9)

    r.spot('bed', 66, 184, 14, 94, bed, 'x', 1, 1.5)
    r.spot('pillow', 14, 40, 22, 80, 53, 'y', 1, 0.4, small=True)
    r.spot('chest', 8, 38, 124, 196, st, 'y', 1, 0.8)
    r.spot('sew', 6, 30, 246, 266, sw, 'y', 1, 0.2, small=True)
    r.spot('rug', 110, 250, 126, 250, 0.4, 'x', 2, 2.0)
    r.spot('bedside', 100, 200, 104, 118, 0, 'x', 1, 0.6)
    r.spot('floorR', 204, 300, 60, 116, 0, 'x', 1, 1.0)
    r.spot('floorL', 52, 100, 130, 290, 0, 'y', 1, 1.2)
    r.spot('pouf', 230, 246, 128, 144, 34, 'x', 1, 0.2, small=True)
    r.block(0, 190, 4, 100, bed)
    r.block(0, 12, 4, 100, 76)
    r.block(0, 46, 118, 202, st)
    r.block(0, 36, 212, 270, sw + 26)
    r.block(221, 255, 119, 153, 34)
    r.block(260, 284, 48, 72, 56)


def rooftop_walls(r):
    """A low parapet round the roof with a sunset sky above it: pink and orange, a crescent moon, far palms."""
    a = r.a
    big = 520
    par = 96

    def sky(s):
        g = s.grad([(0, '#5b4aa8'), (0.45, '#e97a8c'), (0.8, '#f7b267'), (1, '#fbd58a')], 0, 0, 0, 1)
        s.poly([(0, 0), (big, 0), (big, WALL_H - par), (0, WALL_H - par)], g, None)
        for x, y in ((40, 20), (120, 36), (210, 14), (300, 40), (390, 22), (470, 34), (80, 60), (350, 70)):
            s.ellipse(x, y, 1.2, 1.2, '#ffffff', None, op=0.85)
        # far rooftops and palms on the skyline
        base = WALL_H - par
        x = 0
        rnd = random.Random(5)
        while x < big:
            w, h = rnd.uniform(30, 60), rnd.uniform(14, 40)
            s.poly([(x, base), (x, base - h), (x + w, base - h), (x + w, base)], '#8a5a7a', None, op=0.55)
            x += w + rnd.uniform(0, 14)
        for px in (70, 260, 430):
            s.path(f'M{px},{base} q-2,-30 2,-56', 'none', '#5a3a5a', 3, 0.7)
            for ang in (-160, -130, -100, -70, -40, -10):
                t = math.radians(ang)
                s.path(f'M{px + 2},{base - 56} q{math.cos(t) * 10:.1f},{math.sin(t) * 10 - 6:.1f} {math.cos(t) * 22:.1f},{math.sin(t) * 12 + 8:.1f}', 'none', '#5a3a5a', 2.4, 0.7)
    on_wall(a, 'left', 0, WALL_H, sky)
    on_wall(a, 'right', 0, WALL_H, sky)
    # the moon
    m = P(260, 0.6, 270)
    a.ellipse(m[0], m[1], 11, 11, '#fff6d8', None)
    a.ellipse(m[0] + 5, m[1] - 3, 10, 10, '#c87a9a', None)
    # the parapet: plastered wall with a cap and little triangular crenels
    a.face([(0, 0, 0), (0, big, 0), (0, big, par), (0, 0, par)], '#ecd9bb', None)
    a.face([(0, 0, 0), (big, 0, 0), (big, 0, par), (0, 0, par)], '#f2e2c6', None)
    a.box(-3, 0, par, 7, big, 5, '#f7ecd8', bevel=False)
    a.box(0, -3, par, big, 7, 5, '#f7ecd8', bevel=False)
    for u in range(8, big, 26):
        for wall_ in ('l', 'r'):
            pts = ([(0.5, u, par + 5), (0.5, u + 12, par + 5), (0.5, u + 6, par + 14)] if wall_ == 'l'
                   else [(u, 0.5, par + 5), (u + 12, 0.5, par + 5), (u + 6, 0.5, par + 14)])
            a.face(pts, '#f7ecd8', '#c9b08a', 0.5)
    a.line3([(0, 0, 0), (0, 0, par + 5)], '#c9b08a', 0.8)


def water_tank(r, cx, cy, rad=26, h=70):
    a = r.a
    a.box(cx - rad, cy - rad, 0, 2 * rad, 2 * rad, 10, '#9aa6ab')
    a.cyl(cx, cy, 10, rad, h, '#f4f6f7', top='#e3e8ea')
    for zz in (30, 55):
        a.line3([(cx + rad * math.cos(math.radians(t)), cy + rad * math.sin(math.radians(t)), zz) for t in range(-45, 136, 10)], '#c9d0d4', 1.2)
    a.cyl(cx, cy, 10 + h, 8, 4, '#2c6f8f')
    return 10 + h


def laundry_line(r, y, x0, x1, z=118):
    """A washing line across the roof with a dishdasha, a ghutra and a towel pegged on it."""
    a = r.a
    a.line3([(x0, y, z), (x1, y, z)], '#6b5a48', 0.8)
    for x in (x0, x1):
        a.line3([(x, y, 0), (x, y, z + 6)], '#9aa6ab', 2.2)

    def cloth(cx, w, h, col, stripe=None):
        pts = [(cx - w / 2, y, z), (cx + w / 2, y, z), (cx + w / 2, y, z - h), (cx - w / 2, y, z - h)]
        a.face(pts, col, ink(col), 0.6)
        if stripe:
            a.face([(cx - w / 2, y, z - h + 6), (cx + w / 2, y, z - h + 6), (cx + w / 2, y, z - h + 10), (cx - w / 2, y, z - h + 10)], stripe, None)
        for px in (cx - w / 2 + 3, cx + w / 2 - 3):
            a.face([(px - 1, y + 0.2, z + 2), (px + 1, y + 0.2, z + 2), (px + 1, y + 0.2, z - 4), (px - 1, y + 0.2, z - 4)], '#e0b049', None)
    cloth(x0 + 40, 34, 70, '#ffffff')
    cloth(x0 + 86, 30, 30, '#ffffff', '#b8322f')
    cloth(x0 + 124, 26, 40, '#3fa3a0', '#f6ecd8')


def roof(r):
    """The rooftop (السطح) at sunset: a parapet, a water tank, a washing line, floor seating and fairy lights."""
    a = r.a
    rooftop_walls(r)
    tiles(r, base='#e6d6c0', line='#c9b49a', star='#c9744a', s=44)
    for wall_, span in (('left', (8, 300)), ('right', (8, 300))):
        fairy_lights(r, wall_, 112, span)
    wt = water_tank(r, 36, 36, 26, 70)
    laundry_line(r, 4, 100, 260, 130)
    rug_sadu(r, 90, 120, 150, 120, '#233a5e')
    seat = jalsa_y(r, 0, 80, 250, 52, col='#b8322f', backs=('#f1e2c4', '#e8b04a', '#233a5e'))
    tb = brass_tray_table(r, 166, 180, 26, 24)
    dallah(a, 160, 176, tb, 0.8)
    plant(r, 250, 36, pot='#c9744a', s=1.0)
    plant(r, 282, 76, pot='#2c6f8f', s=0.8)
    floor_cushion(r, 238, 150, '#e8b04a', 36)

    r.spot('seat', 20, 48, 88, 240, seat, 'y', 1, 1.2)
    r.spot('tray', 152, 182, 166, 194, tb, 'x', 1, 0.4)
    r.spot('rugN', 96, 236, 124, 164, 0.4, 'x', 1, 1.2)
    r.spot('rugW', 96, 140, 164, 236, 0.4, 'y', 1, 1.0)
    r.spot('rugS', 194, 236, 164, 236, 0.4, 'y', 1, 0.8)
    r.spot('back', 70, 236, 24, 110, 0, 'x', 2, 1.6)
    r.spot('cush', 240, 270, 152, 182, 11, 'x', 1, 0.3, small=True)
    r.spot('floorR', 252, 300, 96, 150, 0, 'x', 1, 0.8)
    r.spot('floorF', 60, 220, 244, 290, 0, 'x', 1, 1.2)
    r.spot('floorL', 56, 90, 120, 244, 0, 'y', 1, 0.9)
    r.block(0, 52, 80, 250, seat)
    r.block(0, 17, 80, 250, 58)
    r.block(10, 62, 10, 62, wt)
    r.block(140, 192, 154, 206, tb + 14)
    r.block(236, 276, 148, 188, 11)
    r.block(238, 262, 24, 48, 60)
    r.block(270, 294, 64, 88, 50)



# ================= THE BEDROOM, THE BEACH, THE BATHROOM =================

@room('bedroom')
def bedroom(r):
    """The parents' bedroom: a big carved bed with a starry quilt, the bride's chest, an arched window, a pouf."""
    a = r.a
    shell(r, '#d8e8e4', '#e3efeb', '#c98f5c', seed=9)
    wallpaper(r, 'left', col='#e3efeb', motif='#9cc3bb', band='#2c6f8f')
    wallpaper(r, 'right', col='#e3efeb', motif='#9cc3bb', band='#2c6f8f')
    arch_window(r, 'right', 214, 116, 64, 84, frame='#fbf7f0', lattice='#8a5326')
    calligraphy(r, 'left', 206, 150, 58, 30)
    star_art(r, 'left', 120, 140, 36, '#2c6f8f', '#e0b049')
    persian_rug(r, 100, 124, 160, 136, main='#233a5e', border='#8e2f3a', field='#e8c06a')
    bed = bed_x(r, 0, 4, 196, 110, frame='#7a4a28', sheet='#fbf4e6', blanket='#1f3b5c', pillow='#f6ecd8', pattern='stars')
    nightstand(r, 200, 8, 40, 36, 50, col='#8a5326')
    bedside_lamp(r, 220, 24, 50)
    st = mandoos(r, 0, 130, 46, 84, 52, 'x')
    pouf(r, 238, 146, 17, 34, '#e8b04a', '#f2d38a')
    plant(r, 276, 70, pot='#2c6f8f', s=0.9)

    r.spot('bed', 66, 188, 14, 108, bed, 'x', 1, 1.6)
    r.spot('pillow', 14, 40, 22, 94, 53, 'y', 1, 0.4, small=True)
    r.spot('chest', 8, 38, 136, 208, st, 'y', 1, 0.8)
    r.spot('rug', 110, 250, 132, 252, 0.4, 'x', 2, 2.0)
    r.spot('bedside', 100, 200, 116, 130, 0, 'x', 1, 0.6)
    r.spot('floorR', 244, 300, 48, 124, 0, 'x', 1, 0.9)
    r.spot('floorL', 52, 100, 136, 290, 0, 'y', 1, 1.2)
    r.spot('pouf', 230, 246, 138, 154, 34, 'x', 1, 0.2, small=True)
    r.block(0, 196, 4, 114, bed)
    r.block(0, 12, 4, 114, 76)
    r.block(200, 240, 8, 44, 72)
    r.block(0, 46, 130, 214, st)
    r.block(221, 255, 129, 163, 34)
    r.block(264, 288, 58, 82, 56)


def sea_walls(r):
    """Instead of walls: the Gulf sea and sky all round, a far dhow, gulls, and a low wooden fence at the back."""
    a = r.a
    big = 520
    sea = 70

    def view(s):
        g = s.grad([(0, '#6ec6f0'), (0.75, '#bfe8fa'), (1, '#e9f8ff')], 0, 0, 0, 1)
        s.poly([(0, 0), (big, 0), (big, WALL_H - sea), (0, WALL_H - sea)], g, None)
        for cx, cy in ((80, 60), (300, 40), (440, 80)):
            for dx, dy, rr in ((0, 0, 14), (14, 4, 11), (-13, 5, 10), (4, -8, 10)):
                s.ellipse(cx + dx, cy + dy, rr * 1.4, rr * 0.8, '#ffffff', None, op=0.9)
        for gx, gy in ((150, 90), (170, 80), (380, 110)):
            s.path(f'M{gx - 6},{gy} q3,-4 6,0 q3,-4 6,0', 'none', '#4a5a6a', 1.2)
        top = WALL_H - sea
        g2 = s.grad([(0, '#1f8fb8'), (1, '#4fc3d9')], 0, 0, 0, 1)
        s.poly([(0, top), (big, top), (big, WALL_H), (0, WALL_H)], g2, None)
        for k in range(8):
            y = top + 6 + k * 8
            s.path('M0,' + str(y) + ''.join(f' q6,-3 12,0' for _ in range(44)), 'none', '#ffffff', 0.8, 0.35)
        # a dhow on the horizon
        s.path(f'M220,{top - 1} l40,0 l-6,6 l-28,0 Z', '#7a4a28', None)
        s.path(f'M240,{top - 1} l0,-26 l16,22 Z', '#f6ecd8', None)
    on_wall(a, 'left', 0, WALL_H, view)
    on_wall(a, 'right', 0, WALL_H, view)
    a.line3([(0, 0, 0), (0, 0, WALL_H)], '#9fd6ec', 0.6)
    # foam where the sea meets the sand
    for wall_ in ('l', 'r'):
        pts = [(0.6, u, 1.5 + math.sin(u / 9)) for u in range(0, big, 6)] if wall_ == 'l' else [(u, 0.6, 1.5 + math.sin(u / 9)) for u in range(0, big, 6)]
        a.line3(pts, '#ffffff', 3, 0.9)


def beach_sand(r):
    a = r.a
    big = 520
    a.face([(0, 0, 0), (big, 0, 0), (big, big, 0), (0, big, 0)], '#f1d59e', None)
    a.face([(0, 0, 0), (big, 0, 0), (big, 22, 0), (22, 22, 0), (22, big, 0), (0, big, 0)], '#d9b77a', None)
    rnd = random.Random(12)
    for _ in range(700):
        x, y = rnd.uniform(0, big), rnd.uniform(0, big)
        p = P(x, y, 0)
        a.ellipse(p[0], p[1], rnd.uniform(0.4, 1.1), rnd.uniform(0.3, 0.6), rnd.choice(['#e2c083', '#fbe7bd', '#d4ab72']), None, op=0.7)
    for x, y, c in ((260, 120, '#f6b3c0'), (90, 300, '#fbe7bd'), (300, 260, '#f2a37a')):
        p = P(x, y, 0)
        a.path(f'M{p[0] - 4},{p[1]} q4,-6 8,0 Z', c, ink(c), 0.5)


def lifeguard_tower(r, x0, y0, w=52, d=52, h=110):
    """A wooden lifeguard tower on stilts: a hut with a red roof, a railing, a ladder, a red-and-yellow flag."""
    a = r.a
    contact(r, x0, y0, w, d, 0.2, 6)
    for lx, ly in ((x0, y0), (x0 + w - 5, y0), (x0, y0 + d - 5), (x0 + w - 5, y0 + d - 5)):
        a.box(lx, ly, 0, 5, 5, h, '#b07a48')
    a.line3([(x0 + 2, y0 + d, 10), (x0 + w - 2, y0 + d, h - 10)], '#8a5326', 2.4)
    a.line3([(x0 + w, y0 + 2, 10), (x0 + w, y0 + d - 2, h - 10)], '#8a5326', 2.4)
    a.box(x0 - 4, y0 - 4, h, w + 8, d + 8, 5, '#c98a4e')
    # ladder on the front
    for k in range(7):
        zz = 10 + k * (h - 12) / 7
        a.box(x0 + w * 0.3, y0 + d + 8 + (h - zz) * 0.18, zz, w * 0.4, 3, 2, '#8a5326')
    a.line3([(x0 + w * 0.3, y0 + d + 8 + h * 0.18, 0), (x0 + w * 0.3, y0 + d + 4, h)], '#7a4a28', 2)
    a.line3([(x0 + w * 0.7, y0 + d + 8 + h * 0.18, 0), (x0 + w * 0.7, y0 + d + 4, h)], '#7a4a28', 2)
    # the hut
    a.box(x0 + 4, y0 + 4, h + 5, w - 8, d - 8, 40, '#f4f1ea')
    for k in range(4):
        zz = h + 9 + k * 9
        a.line3([(x0 + 4, y0 + d - 4, zz), (x0 + w - 4, y0 + d - 4, zz)], '#d9d2c8', 0.6)
        a.line3([(x0 + w - 4, y0 + 4, zz), (x0 + w - 4, y0 + d - 4, zz)], '#d9d2c8', 0.6)
    a.face([(x0 + 12, y0 + d - 3.9, h + 20), (x0 + w - 12, y0 + d - 3.9, h + 20), (x0 + w - 12, y0 + d - 3.9, h + 38), (x0 + 12, y0 + d - 3.9, h + 38)], '#86cdee', '#5a8aa6', 0.6)
    a.face([(x0 + w - 3.9, y0 + 12, h + 20), (x0 + w - 3.9, y0 + d - 12, h + 20), (x0 + w - 3.9, y0 + d - 12, h + 38), (x0 + w - 3.9, y0 + 12, h + 38)], '#86cdee', '#5a8aa6', 0.6)
    # a big red cross
    c = P(x0 + w - 3.8, y0 + d / 2, h + 14)
    a.poly([(c[0] - 5, c[1] - 1.5), (c[0] + 5, c[1] - 1.5 + 0), (c[0] + 5, c[1] + 1.5), (c[0] - 5, c[1] + 1.5)], '#d9381e', None)
    # roof
    rz = h + 45
    ap = (x0 + w / 2, y0 + d / 2, rz + 16)
    for (p0, p1) in (((x0 - 6, y0 + d + 6, rz), (x0 + w + 6, y0 + d + 6, rz)), ((x0 + w + 6, y0 - 6, rz), (x0 + w + 6, y0 + d + 6, rz))):
        a.face([p0, p1, ap], '#d9381e', '#8a1f10', 0.8)
    a.line3([(x0 + w + 6, y0 + d + 6, rz), ap], '#ffffff', 1.2)
    # railing
    for (p0, p1) in (((x0 - 4, y0 + d + 4, h + 20), (x0 + w + 4, y0 + d + 4, h + 20)), ((x0 + w + 4, y0 - 4, h + 20), (x0 + w + 4, y0 + d + 4, h + 20))):
        a.line3([p0, p1], '#ffffff', 2)
    # flag
    fp = (x0 + w + 4, y0 - 4)
    a.line3([(fp[0], fp[1], h + 5), (fp[0], fp[1], rz + 40)], '#5a5a5a', 1.2)
    a.face([(fp[0], fp[1], rz + 40), (fp[0] + 22, fp[1], rz + 36), (fp[0] + 22, fp[1], rz + 26), (fp[0], fp[1], rz + 24)], '#d9381e', None)
    a.face([(fp[0], fp[1], rz + 32), (fp[0] + 22, fp[1], rz + 31), (fp[0] + 22, fp[1], rz + 26), (fp[0], fp[1], rz + 24)], '#ffd23f', None)
    # a ring buoy hanging on the stilt
    b = P(x0 + w + 0.5, y0 + d - 2, h - 20)
    a.ellipse(b[0], b[1], 8, 9, '#ff6b3d', ink('#ff6b3d'))
    a.ellipse(b[0], b[1], 4, 4.5, '#f1d59e', ink('#ff6b3d'), 0.5)
    for t in (0, 90, 180, 270):
        q = math.radians(t)
        a.line([(b[0] + 4.5 * math.cos(q), b[1] + 5 * math.sin(q)), (b[0] + 8 * math.cos(q), b[1] + 9 * math.sin(q))], '#ffffff', 2.2)
    return h + 5


def beach_umbrella(r, cx, cy, rad=44, h=120, cols=('#ff6b3d', '#ffffff')):
    a = r.a
    soft(a, [(cx - rad + 10, cy - rad + 20, 0), (cx + rad + 10, cy - rad + 20, 0), (cx + rad + 10, cy + rad + 20, 0), (cx - rad + 10, cy + rad + 20, 0)], '#a07a40', 0.18, 8)
    a.line3([(cx, cy, 0), (cx, cy, h + 14)], '#f4f1ea', 2.4)
    top = (cx, cy, h + 14)
    n = 12
    for k in range(n):
        t0, t1 = math.radians(k * 360 / n), math.radians((k + 1) * 360 / n)
        p0 = (cx + rad * math.cos(t0), cy + rad * math.sin(t0), h)
        p1 = (cx + rad * math.cos(t1), cy + rad * math.sin(t1), h)
        a.face([top, p0, p1], cols[k % 2], ink(cols[0]), 0.5)


def beach_towel(r, x0, y0, w, d, col='#2c6f8f', stripe='#ffd23f'):
    a = r.a
    a.face([(x0, y0, 0.3), (x0 + w, y0, 0.3), (x0 + w, y0 + d, 0.3), (x0, y0 + d, 0.3)], col, ink(col), 0.6)

    def st(s):
        for k in range(0, int(w), 16):
            s.poly([(k + 4, 0), (k + 10, 0), (k + 10, d), (k + 4, d)], stripe, None, op=0.9)
    a.on_top(x0, y0, 0.4, st)


def cooler(r, x0, y0, w=40, d=28, h=30):
    a = r.a
    contact(r, x0, y0, w, d, 0.2)
    a.rbox(x0, y0, 0, w, d, h - 6, '#3fa3a0', r=4)
    a.rbox(x0 - 1, y0 - 1, h - 6, w + 2, d + 2, 6, '#ffffff', r=3)
    a.box(x0 + w / 2 - 8, y0 + d / 2 - 1, h, 16, 2, 3, '#2b2e38')
    return h


def sandcastle(r, cx, cy):
    a = r.a
    a.box(cx - 16, cy - 16, 0, 32, 32, 12, '#e2c083', top='#ecd29b')
    for dx, dy in ((-12, -12), (12, -12), (-12, 12), (12, 12)):
        a.cyl(cx + dx, cy + dy, 12, 5, 12, '#e2c083', top='#ecd29b')
    a.cyl(cx, cy, 12, 7, 18, '#e2c083', top='#ecd29b')
    a.line3([(cx, cy, 30), (cx, cy, 42)], '#5a5a5a', 0.8)
    a.face([(cx, cy, 42), (cx + 8, cy, 39), (cx, cy, 36)], '#2f9a5e', None)
    a.box(cx + 24, cy - 6, 0, 10, 10, 12, '#ff6b3d')


@room('beach')
def beach(r):
    """The beach: the sea all round, a lifeguard tower, a striped umbrella over towels, a cooler and a sandcastle."""
    a = r.a
    sea_walls(r)
    beach_sand(r)
    tw = lifeguard_tower(r, 30, 30, 52, 52, 110)
    beach_towel(r, 110, 150, 120, 50, '#2c6f8f', '#ffd23f')
    beach_towel(r, 150, 90, 50, 110, '#e94e9b', '#ffffff')
    beach_umbrella(r, 190, 150, 46, 120)
    cl = cooler(r, 236, 40, 40, 28, 30)
    sandcastle(r, 70, 230)
    a.cone_cyl(262, 226, 0, 8, 11, 16, '#ffd23f', top='#e0b049')
    a.line3([(262, 218, 16), (262, 234, 16)], '#2b2e38', 0.8)
    a.line3([(276, 222, 0), (284, 216, 24)], '#2c6f8f', 2)
    a.face([(272, 224, 0), (280, 224, 0), (278, 220, 8), (272, 221, 8)], '#2c6f8f', None)
    plant(r, 280, 110, pot='#c9744a', s=0.9)

    r.spot('towelA', 114, 226, 154, 196, 0.5, 'x', 1, 1.2)
    r.spot('towelB', 154, 196, 94, 146, 0.5, 'y', 1, 0.8)
    r.spot('cooler', 240, 272, 44, 64, cl, 'x', 1, 0.3, small=True)
    r.spot('sandN', 100, 230, 40, 88, 0, 'x', 2, 1.4)
    r.spot('sandW', 40, 104, 100, 210, 0, 'y', 2, 1.4)
    r.spot('sandF', 110, 240, 206, 250, 0, 'x', 1, 1.2)
    r.spot('sandR', 236, 300, 80, 200, 0, 'y', 1, 1.0)
    r.spot('sandL', 40, 100, 250, 300, 0, 'y', 1, 0.8)
    r.block(26, 86, 26, 86, tw + 60)
    r.block(236, 276, 40, 68, cl)
    r.block(54, 104, 214, 246, 30)
    r.block(268, 292, 98, 122, 56)
    r.block(250, 288, 214, 238, 20)


def bathtub(r, x0, y0, L, D, h=52):
    """A deep white tub along the right wall with a blue zellige front, brass taps and a bubble bath."""
    a = r.a
    contact(r, x0, y0, L, D, 0.24)
    a.box(x0, y0, 0, L, D, h - 6, '#2c6f8f')

    def front(s):
        t = 10
        for i in range(int(L / t)):
            for j in range(int((h - 8) / t)):
                c = '#2c6f8f' if (i + j) % 2 == 0 else '#3fa3a0'
                s.poly([(i * t + t / 2, j * t + 1), (i * t + t - 1, j * t + t / 2), (i * t + t / 2, j * t + t - 1), (i * t + 1, j * t + t / 2)], c, None)
                s.ellipse(i * t, j * t, 1.2, 1.2, '#f2ece2', None)
    a.on_left(x0, y0 + D + 0.1, h - 6, front)
    a.rbox(x0 - 2, y0 - 2, h - 6, L + 4, D + 4, 6, '#ffffff', r=4)
    a.face([(x0 + 6, y0 + 6, h + 0.1), (x0 + L - 6, y0 + 6, h + 0.1), (x0 + L - 6, y0 + D - 6, h + 0.1), (x0 + 6, y0 + D - 6, h + 0.1)], '#bfe8fa', '#9ac6d6', 0.6)
    rnd = random.Random(4)
    for _ in range(30):
        x, y = rnd.uniform(x0 + 20, x0 + L - 10), rnd.uniform(y0 + 10, y0 + D - 10)
        p = P(x, y, h + 1)
        rr = rnd.uniform(2.5, 6)
        a.ellipse(p[0], p[1], rr, rr * 0.8, '#ffffff', '#cfe3ea', 0.4)
    a.cyl(x0 + 12, y0 + 4, h, 2.4, 14, '#d9a43a')
    a.box(x0 + 10, y0 + 4, h + 12, 12, 3, 2.4, '#d9a43a')
    return h


def toilet(r, x0, y0):
    """A white toilet against the left wall, facing the room."""
    a = r.a
    contact(r, x0, y0, 46, 36, 0.2)
    a.rbox(x0, y0 + 2, 30, 14, 32, 36, '#ffffff', r=3)
    a.cyl(x0 + 30, y0 + 18, 0, 11, 30, '#f4f6f7')
    a.cyl(x0 + 32, y0 + 18, 30, 17, 5, '#ffffff', top='#f4f6f7', ry_scale=1.0)
    a.box(x0 + 5, y0 + 16, 66, 5, 4, 2, '#c9d0d4')
    return 35


def vanity_sink(r, x0, y0, d, w, h=84):
    """A double vanity along the left wall: drawers, a marble top, two bowls, an arched mirror above."""
    a = r.a
    contact(r, x0, y0, d, w, 0.22)
    a.box(x0, y0, 6, d, w, h - 10, '#f4ede2')
    n = 3
    for k in range(n):
        ya, yb = y0 + 3 + k * (w - 6) / n, y0 + 3 + (k + 1) * (w - 6) / n - 2
        a.face([(x0 + d + 0.05, ya, 12), (x0 + d + 0.05, yb, 12), (x0 + d + 0.05, yb, h - 10), (x0 + d + 0.05, ya, h - 10)], '#fbf6ee', '#d9c8b0', 0.6)
        p = P(x0 + d + 0.2, (ya + yb) / 2, h - 18)
        a.ellipse(p[0], p[1], 3.4, 1.4, '#d9a43a', ink('#d9a43a'))
    a.box(x0 - 1, y0 - 1, h - 4, d + 2, w + 2, 4, '#f2ece2', top='#fbf8f3')
    for yy in (y0 + w * 0.28, y0 + w * 0.72):
        a.disc(x0 + d / 2 + 2, yy, h + 0.1, 10, '#ffffff', '#c9d0d4', 0.8)
        a.disc(x0 + d / 2 + 2, yy, h + 0.15, 6, '#e3ecef', None)
        a.cyl(x0 + 5, yy, h, 1.6, 12, '#d9a43a')
    return h


@room('bathroom')
def bathroom(r):
    """A big family bathroom: zellige up to the dado, a tub with bubbles, a double vanity, a toilet, a bath mat."""
    a = r.a
    plain_shell(r, '#f4f1ea', '#f7f4ee', lambda: tiles(r, base='#f2f4f4', line='#cfd8dc', star='#2c6f8f', s=36), skirting='#2c6f8f')

    def zellige(s):
        t = 14
        for i in range(int(520 / t)):
            for j in range(int(120 / t)):
                c = '#2c6f8f' if (i + j) % 2 == 0 else '#3fa3a0'
                s.poly([(i * t + t / 2, j * t + 1.5), (i * t + t - 1.5, j * t + t / 2), (i * t + t / 2, j * t + t - 1.5), (i * t + 1.5, j * t + t / 2)], c, None, op=0.9)
                s.ellipse(i * t, j * t, 1.6, 1.6, '#e0b049', None)
        s.poly([(0, -3), (520, -3), (520, 2), (0, 2)], '#e0b049', None)
    on_wall(a, 'left', 0, 120, zellige)
    on_wall(a, 'right', 0, 120, zellige)
    arch_window(r, 'right', 120, 180, 60, 60, frame='#ffffff', lattice='#2c6f8f')
    # the mirror over the vanity
    def mirror(s):
        s.path('M0,70 L0,24 Q0,0 30,0 Q60,0 60,24 L60,70 Z', '#d9a43a', None)
        g = s.grad([(0, '#e9f6fb'), (1, '#b9d9e6')], 0, 0, 1, 1)
        s.path('M4,66 L4,25 Q4,4 30,4 Q56,4 56,25 L56,66 Z', g, None)
        s.path('M14,20 l14,-10 M12,32 l24,-18', 'none', '#ffffff', 2, 0.7)
    on_wall(a, 'left', 126, 190, mirror)
    lantern_wall(r, 'left', 200, 160)
    tb = bathtub(r, 80, 0, 170, 66, 52)
    vs = vanity_sink(r, 0, 112, 44, 96, 84)
    tt = toilet(r, 0, 30)
    round_rug(r, 150, 130, 30, '#3fa3a0', '#bfe8fa')
    # a towel ladder and a laundry basket
    a.line3([(262, 2, 0), (262, 14, 120)], '#c98a4e', 2.4)
    a.line3([(282, 2, 0), (282, 14, 120)], '#c98a4e', 2.4)
    for k in range(4):
        zz = 20 + k * 28
        a.line3([(262, 2 + zz * 0.1, zz), (282, 2 + zz * 0.1, zz)], '#c98a4e', 2)
    a.face([(263, 6, 74), (281, 6, 74), (281, 8, 40), (263, 8, 40)], '#e94e9b', None)
    a.cyl(250, 120, 0, 16, 40, '#d9b77a', top='#8a5326')
    plant(r, 246, 190, pot='#2c6f8f', s=0.9)
    stool_wood(r, 110, 220, 15, 40, seat='#3fa3a0')

    r.spot('tubRim', 96, 240, 62, 68, tb + 1, 'x', 1, 0.6, small=True)
    r.spot('vanity', 8, 36, 118, 204, vs, 'y', 1, 0.9)
    r.spot('tank', 2, 12, 36, 60, 66, 'y', 1, 0.2, small=True)
    r.spot('mat', 126, 176, 104, 156, 0.4, 'x', 1, 0.6)
    r.spot('floorM', 60, 240, 74, 104, 0, 'x', 1, 1.2)
    r.spot('floorC', 56, 124, 110, 212, 0, 'y', 2, 1.4)
    r.spot('floorE', 180, 236, 110, 200, 0, 'y', 2, 1.2)
    r.spot('floorF', 130, 236, 200, 246, 0, 'x', 1, 1.0)
    r.spot('floorL', 44, 100, 214, 292, 0, 'y', 1, 1.0)
    r.spot('stool', 100, 120, 210, 230, 40, 'x', 1, 0.2, small=True)
    r.spot('floorR', 256, 300, 20, 100, 0, 'y', 1, 0.8)
    r.block(78, 252, -2, 68, tb)
    r.block(0, 45, 111, 209, vs)
    r.block(0, 48, 30, 66, 35)
    r.block(0, 14, 32, 64, 66)
    r.block(234, 266, 104, 136, 40)
    r.block(234, 258, 178, 202, 56)
    r.block(95, 125, 205, 235, 40)
    r.block(258, 286, 0, 18, 120)


def render(rid):
    r = Room()
    ROOMS[rid](r)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{VIEW_W * 3}" height="{VIEW_H * 3}" '
           f'viewBox="{VIEW_X} {VIEW_Y} {VIEW_W / ZOOM:.3f} {VIEW_H / ZOOM:.3f}">'
           f'<defs>{"".join(r.a.defs)}</defs>{"".join(r.a.out)}</svg>')
    data = resvg_py.svg_to_bytes(svg_string=svg)
    im = Image.open(io.BytesIO(bytes(data))).convert('RGB')
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, f'room_{rid}.jpg'), quality=93)
    meta = {'itemScale': ITEM_SCALE, 'w': VIEW_W, 'h': VIEW_H, 'zoom': ZOOM, 'vx': VIEW_X, 'vy': VIEW_Y, 'surfaces': r.surfaces, 'blocks': r.blocks}
    with open(os.path.join(OUT, f'room_{rid}.json'), 'w') as f:
        json.dump(meta, f, indent=0)
    return im, meta


if __name__ == '__main__':
    import sys
    for rid in (sys.argv[1:] or ROOMS):
        im, meta = render(rid)
        im.resize((VIEW_W, VIEW_H)).save(f'/tmp/claude-0/s/405854078159/scratchpad/room_{rid}.png')
        print(rid, len(meta['surfaces']), 'surfaces')
    # Ralph's painted rooms replace the drawn pictures (the spots above still fit them)
    import painted
    painted.rooms()
