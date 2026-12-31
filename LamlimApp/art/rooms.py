"""The rooms: drawn once as a background, with the surfaces items can rest on.

Everything is in centimetres, so furniture and items share one real scale.
World: x runs along the right wall, y along the left wall, z up; the back corner is (0, 0, 0).
The picture is VIEW_W x VIEW_H points, ZOOM points per cm, with the corner at CORNER.
"""
import math, json, io, os, random
import resvg_py
from PIL import Image
from iso import Art, P, C, shade, ink, rounded_rect, circle_pts

VIEW_W, VIEW_H = 800, 852
ZOOM = 2.2
CORNER = (400, 300)                       # where the back corner of the floor sits in the picture
VIEW_X, VIEW_Y = -CORNER[0] / ZOOM, -CORNER[1] / ZOOM
WALL_H = 320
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

    def surface(self, name, x0, x1, y0, y1, z, weight=1.0):
        self.surfaces.append({'name': name, 'x0': x0, 'x1': x1, 'y0': y0, 'y1': y1, 'z': z, 'w': weight})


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
        for k in range(int((w - 20) // 24)):
            for v in (d * 0.3, d * 0.72):
                u = 16 + k * 24
                s.poly([(u, v), (u + 5, v - 5), (u + 10, v), (u + 5, v + 5)], '#f6ecd8', None, op=0.9)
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


# ================= ROOMS =================

@room('brother')
def brother(r):
    a = r.a
    rnd = random.Random(7)
    shell(r, '#a9cdee', '#bcdaf3', '#e0a46c')
    window(r, 'left', 96, 100, 80, 86)

    def flag(s):
        s.poly([(3, 3), (47, 3), (47, 61), (3, 61)], '#1f8f4e', None)
        s.poly([(3, 44), (47, 44), (47, 61), (3, 61)], '#ffd23f', None)
        s.path('M17,12 L33,12 L24,38', 'none', '#ffffff', 4)
        s.ellipse(25, 50, 5, 5, '#ffffff', '#222', 0.8)
    frame_pic(r, 'right', 118, 124, 46, 60, flag)

    def stars(s):
        s.poly([(3, 3), (37, 3), (37, 47), (3, 47)], '#2c3e8f', None)
        for i, (x, y) in enumerate([(10, 10), (22, 8), (30, 16), (14, 20), (26, 26)]):
            s.ellipse(x, y, 1.6, 1.6, '#ffd23f', None)
        s.poly([(6, 44), (20, 28), (34, 44)], '#e8504a', None)
    frame_pic(r, 'right', 176, 132, 36, 46, stars)

    def shelf_things(x, y, z):
        trophy(a, x + 12, y, z)
        a.box(x + 28, y - 5, z, 10, 10, 10, '#e94e6b')
        a.box(x + 40, y - 5, z, 9, 10, 14, '#3a6fd8')
    wall_shelf(r, 'right', 30, 118, 56, shelf_things)

    # right wall: the bed's head in the corner, then the desk, then a bookcase
    desk(r, 112, 0, 104, 60, 75)
    monitor(r, 160, 2, 75)
    table_lamp(r, 124, 12, 75)

    def books(k, x, y, z, w, h):
        if k < 2:
            books_front(r, x, y, z, w, ['#e94e4e', '#3a6fd8', '#2f9a5e', '#f2b84b', '#7a4ad6'], rnd, min(30, h - 6))
        else:
            trophy(a, x + 14, y - 12, z)
    bookcase(r, 222, 0, 78, 34, 150, fill=books)
    # floor: the rug in the middle, the bed standing on its edge
    rug_sadu(r, 62, 100, 170, 136)
    bed(r, 0, 0, 100, 206)
    chair(r, 142, 66)
    beanbag(r, 222, 118, s=44)

    r.surface('bed', 6, 94, 62, 200, 48, 1.5)
    r.surface('desk', 116, 212, 4, 56, 75, 1.0)
    r.surface('chair', 146, 180, 70, 98, 50, 0.2)
    r.surface('rug', 104, 228, 110, 230, 0.4, 1.2)
    r.surface('floor', 104, 140, 62, 100, 0, 0.4)
    r.surface('bookcase', 226, 296, 6, 28, 51, 0.3)


@room('sister')
def sister(r):
    a = r.a
    shell(r, '#f6c4d4', '#fad3df', '#e8c39a', seed=5)
    window(r, 'left', 96, 100, 80, 86, curtain='#c7a6ee')
    fairy_lights(r, 'right', 214, (8, 290))

    def singer(s):
        g = s.grad([(0, '#7a4ad6'), (1, '#e94e9b')], 0, 0, 0, 1)
        s.poly([(3, 3), (41, 3), (41, 57), (3, 57)], g, None)
        s.path('M12,24 Q13,10 22,10 Q31,10 32,24 L34,36 L10,36 Z', '#3a2418', None)
        s.ellipse(22, 23, 7, 8, '#ffd9b8', None)
        s.poly([(14, 40), (30, 40), (33, 57), (11, 57)], '#ffd23f', None)
        s.line([(30, 31), (35, 43)], '#2a2a30', 1.8)
        s.ellipse(29.5, 30, 2.4, 2.4, '#c0c4cc', '#2a2a30', 0.6)
    frame_pic(r, 'left', 22, 112, 40, 54, singer)

    wardrobe(r, 108, 0, 72, 56, 196)
    vanity(r, 190, 92, 40, 76)
    stool(r, 236, 66)
    round_rug(r, 168, 162, 66)
    bed(r, 0, 0, 100, 206, frame='#ffffff', sheet='#fff8fb', blanket='#b894f0', pillow='#ffd1e3', pattern='hearts')
    plant(r, 120, 82, s=0.9, pot='#ffffff')
    floor_cushion(r, 206, 214, '#f49ac1')

    r.surface('bed', 6, 94, 62, 200, 48, 1.5)
    r.surface('vanity', 194, 278, 4, 36, 76, 1.0)
    r.surface('rug', 112, 228, 104, 222, 0.4, 1.3)
    r.surface('floor', 136, 186, 62, 100, 0, 0.5)
    r.surface('stool', 228, 244, 58, 74, 48, 0.15)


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
    meta = {'w': VIEW_W, 'h': VIEW_H, 'zoom': ZOOM, 'vx': VIEW_X, 'vy': VIEW_Y, 'surfaces': r.surfaces}
    with open(os.path.join(OUT, f'room_{rid}.json'), 'w') as f:
        json.dump(meta, f, indent=0)
    return im, meta


if __name__ == '__main__':
    import sys
    for rid in (sys.argv[1:] or ROOMS):
        im, meta = render(rid)
        im.resize((VIEW_W, VIEW_H)).save(f'/tmp/claude-0/s/405854078159/scratchpad/room_{rid}.png')
        print(rid, len(meta['surfaces']), 'surfaces')
