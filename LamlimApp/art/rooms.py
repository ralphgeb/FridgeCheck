"""The rooms: drawn once as a background, with the surfaces items can rest on.

The picture is VIEW_W x VIEW_H points. The room's back corner (world 0,0,0) sits at ORIGIN on screen.
Surfaces are world-space rectangles at a height; the game scatters items on them.
"""
import math, json, io, os
import resvg_py
from PIL import Image
from iso import Art, P, C, shade, ink, rounded_rect, circle_pts

# The picture on screen is VIEW_W x VIEW_H points; the world is drawn ZOOM times bigger than its units.
VIEW_W, VIEW_H = 680, 852
ZOOM = 1.4
VIEW_X, VIEW_Y = -205, -232        # top-left of the picture, in un-zoomed screen units (room corner = 0,0)
WALL_H = 460
OUT = os.path.join(os.path.dirname(__file__), '..', 'Sources', 'ArtOut')
ROOMS = {}


def room(rid):
    def deco(fn):
        ROOMS[rid] = fn
        return fn
    return deco


class Room:
    def __init__(self):
        self.a = Art()
        self.a.lw = 1.6
        self.surfaces = []

    def surface(self, name, x0, x1, y0, y1, z, weight=1.0):
        self.surfaces.append({'name': name, 'x0': x0, 'x1': x1, 'y0': y0, 'y1': y1, 'z': z, 'w': weight})


# ---------- shell: walls and floor ----------

def shell(r, left_wall, right_wall, floor, floor_kind='wood', skirting='#f4efe6'):
    a = r.a
    big = 700
    # left wall (x = 0 plane, runs along y), right wall (y = 0 plane, runs along x)
    a.face([(0, 0, 0), (0, big, 0), (0, big, WALL_H), (0, 0, WALL_H)], left_wall, None)
    a.face([(0, 0, 0), (big, 0, 0), (big, 0, WALL_H), (0, 0, WALL_H)], right_wall, None)
    a.face([(0, 0, 0), (big, 0, 0), (big, big, 0), (0, big, 0)], floor, None)
    if floor_kind == 'wood':
        for k in range(1, 40):
            a.line3([(0, k * 18, 0.01), (big, k * 18, 0.01)], shade(floor, 0.9), 0.9)
        for k in range(40):
            for j in range(12):
                off = (k * 37 % 3) * 20
                x = j * 60 + off
                a.line3([(x, k * 18, 0), (x, k * 18 + 18, 0)], shade(floor, 0.9), 0.8)
    elif floor_kind == 'tile':
        for k in range(1, 30):
            a.line3([(0, k * 30, 0), (big, k * 30, 0)], shade(floor, 0.9), 1.2)
            a.line3([(k * 30, 0, 0), (k * 30, big, 0)], shade(floor, 0.9), 1.2)
    # skirting boards
    a.face([(0, 0, 0), (0, big, 0), (0, big, 7), (0, 0, 7)], skirting, ink(skirting), 1)
    a.face([(0, 0, 0), (big, 0, 0), (big, 0, 7), (0, 0, 7)], shade(skirting, 0.93), ink(skirting), 1)
    # corner line
    a.line3([(0, 0, 0), (0, 0, WALL_H)], shade(right_wall, 0.8), 1.2)


def wall_pattern(r, col, wall='left', spacing=34, size=5, z0=20, z1=WALL_H):
    """Small eight-point stars over a wall, like a printed wallpaper."""
    a = r.a
    for row, z in enumerate(range(z0, z1, spacing)):
        for k in range(0, 22):
            t = k * spacing + (spacing / 2 if row % 2 else 0)
            p = P(0, t, z) if wall == 'left' else P(t, 0, z)
            star(a, p, size, col)


def star(a, p, s, col, op=1):
    pts = []
    for k in range(16):
        rr = s if k % 2 == 0 else s * 0.62
        ang = math.radians(k * 22.5)
        pts.append((p[0] + rr * math.cos(ang), p[1] + rr * math.sin(ang) * 0.9))
    a.poly(pts, col, None, op=op)


def window_right(r, x0, z0, w, h, scene='day'):
    """An arched window in the right wall, with a view outside."""
    a = r.a
    f = lambda u, v: P(x0 + u, 0, z0 + h - v)
    arch = [(0, h)] + [(w / 2 + w / 2 * math.cos(math.radians(t)), w / 2 - w / 2 * math.sin(math.radians(t)) * 0.95) for t in range(180, -1, -8)] + [(w, h)]
    outer = [(u + (-6 if u < w / 2 else 6) * 1, v - 6 if v < h else v) for u, v in arch]
    frame = '#f7f1e6'
    a.poly([f(u, v) for u, v in outer], frame, ink(frame), 1.4)
    glass = [f(u, v) for u, v in arch]
    gid = a.grad([(0, '#7fd0f0'), (1, '#d5f1f8')], 0, 0, 0, 1)
    a.poly(glass, gid, ink(frame), 1.2)
    # outside: a cloud, a palm, a distant tower
    def outside(s):
        pass
    cx, cy = f(w * 0.68, h * 0.28)
    a.ellipse(cx, cy, 10, 6, '#ffffff', None, op=0.9)
    a.ellipse(cx + 8, cy + 2, 8, 5, '#ffffff', None, op=0.9)
    tx, ty = f(w * 0.25, h)
    a.poly([(tx - 4, ty), (tx - 3, ty - 58), (tx, ty - 66), (tx + 3, ty - 58), (tx + 4, ty)], '#a9c6d6', None, op=0.9)
    px, py = f(w * 0.8, h)
    a.path(f'M{px:.1f},{py:.1f} q-2,-30 4,-48', 'none', '#8b5e34', 3.5)
    for ang in (-150, -115, -70, -35, -95):
        t = math.radians(ang)
        a.path(f'M{px + 4:.1f},{py - 48:.1f} q{math.cos(t) * 12:.1f},{math.sin(t) * 12 - 6:.1f} {math.cos(t) * 22:.1f},{math.sin(t) * 12 + 8:.1f}', 'none', '#4f9a3a', 4)
    # mashrabiya-style bars
    for k in (1, 2):
        u = w * k / 3
        a.line([f(u, h), f(u, w * 0.08)], frame, 3)
    a.line([f(0, h * 0.55), f(w, h * 0.55)], frame, 3)
    # sill
    a.box(x0 - 8, 0, z0 - 4, w + 16, 9, 4, frame)


def window_left(r, y0, z0, w, h):
    a = r.a
    f = lambda u, v: P(0, y0 + u, z0 + h - v)
    arch = [(0, h)] + [(w / 2 + w / 2 * math.cos(math.radians(t)), w / 2 - w / 2 * math.sin(math.radians(t)) * 0.95) for t in range(180, -1, -8)] + [(w, h)]
    outer = [(u + (-6 if u < w / 2 else 6), v - 6 if v < h else v) for u, v in arch]
    frame = '#f7f1e6'
    a.poly([f(u, v) for u, v in outer], frame, ink(frame), 1.4)
    gid = a.grad([(0, '#7fd0f0'), (1, '#d5f1f8')], 0, 0, 0, 1)
    a.poly([f(u, v) for u, v in arch], gid, ink(frame), 1.2)
    for k in (1, 2):
        u = w * k / 3
        a.line([f(u, h), f(u, w * 0.08)], frame, 3)
    a.line([f(0, h * 0.55), f(w, h * 0.55)], frame, 3)
    a.box(0, y0 - 8, z0 - 4, 9, w + 16, 4, frame)


def poster_left(r, y0, z0, w, h, draw):
    """A poster pinned to the left wall. draw(sub) paints inside a w x h box (y down)."""
    a = r.a
    ox, oy = P(0.6, y0 + w, z0 + h)
    # left wall plane, seen from inside the room: u runs toward the corner (-y), v runs down
    sub = Art(); sub.lw = 1.2; sub.n = a.n + 1000
    sub.poly([(0, 0), (w, 0), (w, h), (0, h)], '#ffffff', '#5a4a40', 1.2)
    draw(sub)
    a.defs += sub.defs; a.n = sub.n
    a.raw(f'<g transform="matrix({C:.5f} -0.5 0 1 {ox:.2f} {oy:.2f})">' + ''.join(sub.out) + '</g>')


def poster_right(r, x0, z0, w, h, draw):
    a = r.a
    ox, oy = P(x0, 0.6, z0 + h)
    sub = Art(); sub.lw = 1.2; sub.n = a.n + 1000
    sub.poly([(0, 0), (w, 0), (w, h), (0, h)], '#ffffff', '#5a4a40', 1.2)
    draw(sub)
    a.defs += sub.defs; a.n = sub.n
    a.raw(f'<g transform="matrix({C:.5f} 0.5 0 1 {ox:.2f} {oy:.2f})">' + ''.join(sub.out) + '</g>')


# ---------- furniture ----------

def floor_shadow(r, x0, y0, w, d, grow=6, op=0.16):
    """A soft shadow on the floor under a piece of furniture."""
    a = r.a
    gid = a.uid('blur')
    a.defs.append(f'<filter id="{gid}" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="4"/></filter>')
    pts = [P(x0 - 2, y0 - 2, 0), P(x0 + w + grow, y0 - 2, 0), P(x0 + w + grow, y0 + d + grow, 0), P(x0 - 2, y0 + d + grow, 0)]
    d_ = 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in pts) + ' Z'
    a.raw(f'<path d="{d_}" fill="#3a2010" opacity="{op}" filter="url(#{gid})"/>')


def sunlight(r, x0, w):
    """A patch of sunlight from the window falling across the floor."""
    a = r.a
    gid = a.uid('blur')
    a.defs.append(f'<filter id="{gid}"><feGaussianBlur stdDeviation="6"/></filter>')
    pts = [P(x0, 30, 0), P(x0 + w, 30, 0), P(x0 + w + 40, 190, 0), P(x0 + 40, 190, 0)]
    d_ = 'M' + ' L'.join(f'{x:.1f},{y:.1f}' for x, y in pts) + ' Z'
    a.raw(f'<path d="{d_}" fill="#fff6d6" opacity="0.28" filter="url(#{gid})"/>')


def curtains_right(r, x0, z0, w, h, col='#f0b84a'):
    """Two soft curtains on either side of a window in the right wall."""
    a = r.a
    for side in (-1, 1):
        xa = x0 - 16 if side < 0 else x0 + w + 2
        f = lambda u, v, xa=xa: P(xa + u, 1.5, z0 + h + 26 - v)
        pts = [f(0, 0), f(16, 0), f(15, h * 0.55), f(18, h + 24), f(2, h + 24), f(4, h * 0.6)]
        a.poly(pts, col)
        for u in (5, 10):
            a.line([f(u, 2), f(u + 1, h + 20)], shade(col, 0.85), 1.0)
    rod0, rod1 = P(x0 - 22, 2, z0 + h + 28), P(x0 + w + 22, 2, z0 + h + 28)
    a.line([rod0, rod1], '#8a5a32', 2.6)
    for p in (rod0, rod1):
        a.ellipse(p[0], p[1], 3, 3, '#c9a13b', '#6b4a20', 1)


def wall_shelf_left(r, y0, z0, w):
    """A floating shelf on the left wall with trophies and a model car."""
    a = r.a
    a.box(0, y0, z0, 12, w, 4, '#e9a664')
    # a cup trophy
    p = P(6, y0 + 10, z0 + 4)
    a.cyl(6, y0 + 10, z0 + 4, 4, 3, '#6b4a20')
    a.cone_cyl(6, y0 + 10, z0 + 7, 1.6, 1.6, 6, '#d9b24a')
    a.cone_cyl(6, y0 + 10, z0 + 13, 2.6, 6, 9, '#f2c94c', top='#f7dc7a')
    # a medal on a ribbon hanging from the shelf
    q = P(1, y0 + w * 0.55, z0)
    a.line([q, (q[0] - 2, q[1] + 12)], '#3a6fd8', 2.2)
    a.line([q, (q[0] + 3, q[1] + 12)], '#e94e6b', 2.2)
    a.ellipse(q[0] + 0.5, q[1] + 15, 4, 4, '#f2c94c', '#8a6a1a', 1)
    # a little toy car
    a.box(2, y0 + w - 22, z0 + 4, 8, 14, 4, '#e0433b')
    a.box(3, y0 + w - 18, z0 + 8, 6, 7, 3, '#ffffff', top='#9ad7f0')


def desk_lamp(r, x0, y0, z):
    a = r.a
    a.cyl(x0, y0, z, 5, 1.6, '#2a2d38')
    b = P(x0, y0, z + 1.6)
    m = (b[0] + 6, b[1] - 18)
    t = (m[0] - 4, m[1] - 10)
    a.line([b, m, t], '#2a2d38', 2.2)
    a.ellipse(m[0], m[1], 1.6, 1.6, '#c9a13b', None)
    a.path(f'M{t[0] - 9:.1f},{t[1] + 6:.1f} L{t[0] - 2:.1f},{t[1] - 5:.1f} L{t[0] + 6:.1f},{t[1] - 1:.1f} L{t[0] + 2:.1f},{t[1] + 9:.1f} Z', '#ffd23f', ink('#ffd23f'), 1.3)


def beanbag(r, x0, y0, col='#7a4ad6'):
    a = r.a
    floor_shadow(r, x0 - 4, y0 - 4, 40, 40, 4, 0.2)
    cx, cy = P(x0 + 16, y0 + 16, 0)
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.4" cy="0.3" r="0.8"><stop offset="0" stop-color="{shade(col, 1.3)}"/>'
                  f'<stop offset="0.6" stop-color="{col}"/><stop offset="1" stop-color="{shade(col, 0.7)}"/></radialGradient>')
    a.path(f'M{cx - 30:.1f},{cy:.1f} C{cx - 32:.1f},{cy - 30:.1f} {cx - 8:.1f},{cy - 44:.1f} {cx + 8:.1f},{cy - 38:.1f} '
           f'C{cx + 26:.1f},{cy - 34:.1f} {cx + 32:.1f},{cy - 14:.1f} {cx + 30:.1f},{cy:.1f} C{cx + 26:.1f},{cy + 14:.1f} {cx - 26:.1f},{cy + 14:.1f} {cx - 30:.1f},{cy:.1f} Z',
           f'url(#{gid})', ink(col), 1.6)
    a.path(f'M{cx - 18:.1f},{cy - 14:.1f} C{cx - 8:.1f},{cy - 6:.1f} {cx + 8:.1f},{cy - 6:.1f} {cx + 18:.1f},{cy - 16:.1f}', 'none', shade(col, 0.75), 1.6)


def wall_clock_left(r, y0, z0):
    a = r.a
    ox, oy = P(0.6, y0, z0)
    sub = Art(); sub.lw = 1.2; sub.n = a.n + 1000
    sub.ellipse(0, 0, 13, 13, '#2f6fb5', '#1d3f6e', 1.6)
    sub.ellipse(0, 0, 10.5, 10.5, '#fffaf0', '#1d3f6e', 1)
    for k in range(12):
        t = math.radians(k * 30)
        sub.line([(math.cos(t) * 8, math.sin(t) * 8), (math.cos(t) * 9.6, math.sin(t) * 9.6)], '#1d3f6e', 1)
    sub.line([(0, 0), (0, -7)], '#1d3f6e', 1.4)
    sub.line([(0, 0), (5, 2)], '#1d3f6e', 1.4)
    a.defs += sub.defs; a.n = sub.n
    a.raw(f'<g transform="matrix({C:.5f} -0.5 0 1 {ox:.2f} {oy:.2f})">' + ''.join(sub.out) + '</g>')

def rug_sadu(r, x0, y0, w, d, main='#b8322f'):
    a = r.a
    a.face([(x0, y0, 0.2), (x0 + w, y0, 0.2), (x0 + w, y0 + d, 0.2), (x0, y0 + d, 0.2)], main, ink(main), 1.4)

    def pattern(s):
        for band in (8, d / 2 - 7, d - 22):
            s.poly([(0, band), (w, band), (w, band + 14), (0, band + 14)], '#2a211d', None)
            x = 0
            flip = False
            while x < w - 1:
                if flip:
                    s.poly([(x, band + 1.5), (x + 12, band + 1.5), (x + 6, band + 12.5)], '#f6ecd8', None)
                else:
                    s.poly([(x, band + 12.5), (x + 12, band + 12.5), (x + 6, band + 1.5)], '#e8b04a', None)
                x += 12
                flip = not flip
        for k in range(int(w // 20)):
            s.poly([(10 + k * 20, d * 0.33), (14 + k * 20, d * 0.33 - 4), (18 + k * 20, d * 0.33), (14 + k * 20, d * 0.33 + 4)], '#f6ecd8', None, op=0.9)
            s.poly([(10 + k * 20, d * 0.73), (14 + k * 20, d * 0.73 - 4), (18 + k * 20, d * 0.73), (14 + k * 20, d * 0.73 + 4)], '#f6ecd8', None, op=0.9)
    a.on_top(x0, y0, 0.3, pattern)
    for k in range(int(w // 8)):
        x = x0 + 4 + k * 8
        a.line3([(x, y0 + d, 0.3), (x, y0 + d + 6, 0.3)], '#f3e1bd', 1.6)


def bed(r, x0, y0, w, d, frame='#c98b5a', sheet='#f7f3ea', blanket='#2f8f5b', pillow='#ffffff', pattern='pitch'):
    a = r.a
    # headboard against the left wall
    a.box(x0, y0, 0, 8, d, 62, frame)
    a.box(x0, y0, 0, w, d, 16, frame)
    a.box(x0 + 2, y0 + 2, 16, w - 4, d - 4, 10, sheet)
    # blanket covering the lower two thirds
    bx = x0 + w * 0.36
    a.box(bx, y0 + 1, 15, w - (bx - x0) + 1, d - 2, 12.5, blanket)
    # stripes on the blanket top (football pitch lines)
    def lines(s):
        ww, dd = w - (bx - x0) + 1, d - 2
        if pattern == 'pitch':
            s.poly([(4, 4), (ww - 4, 4), (ww - 4, dd - 4), (4, dd - 4)], 'none', '#ffffff', 1.4)
            s.line([(ww / 2, 4), (ww / 2, dd - 4)], '#ffffff', 1.4)
            s.ellipse(ww / 2, dd / 2, 11, 11, 'none', '#ffffff', 1.4)
        elif pattern == 'hearts':
            for i in range(4):
                for j in range(4):
                    x, y = 10 + i * (ww - 20) / 3, 10 + j * (dd - 20) / 3
                    s.path(f'M{x:.1f},{y - 3:.1f} c-4,3 -5,6 -2.5,7 c1.5,0.8 2.5,0 2.5,-1 c0,1 1,1.8 2.5,1 c2.5,-1 1.5,-4 -2.5,-7 Z', '#ffffff', None, 0.8)
            s.poly([(3, 3), (ww - 3, 3), (ww - 3, dd - 3), (3, dd - 3)], 'none', shade(blanket, 0.85), 1.2)
    a.on_top(bx, y0 + 1, 27.6, lines)
    # pillow
    a.rbox(x0 + 10, y0 + d * 0.15, 26, 22, d * 0.7, 6, pillow, r=5)
    return bx


def desk(r, x0, y0, w, d, h, top='#e9a664', legs='#d68c4c'):
    a = r.a
    for lx, ly in ((x0 + 2, y0 + d - 6), (x0 + w - 6, y0 + d - 6), (x0 + w - 6, y0 + 2)):
        a.box(lx, ly, 0, 4, 4, h - 4, legs)
    # drawer unit on the left side
    a.box(x0, y0, 0, 40, d, h - 4, shade(top, 0.97))
    for k in range(3):
        z = 6 + k * 13
        a.face([(x0 + 4, y0 + d + 0.1, z), (x0 + 36, y0 + d + 0.1, z), (x0 + 36, y0 + d + 0.1, z + 10), (x0 + 4, y0 + d + 0.1, z + 10)], shade(top, 1.05))
        p = P(x0 + 20, y0 + d, z + 5)
        a.ellipse(p[0], p[1], 2.2, 1.4, '#8a5a32', None)
    a.box(x0 - 2, y0 - 1, h - 4, w + 4, d + 2, 4, top)


def chair(r, x0, y0, col='#2f6fb5', seat='#f2e6cf'):
    a = r.a
    for lx, ly in ((x0, y0), (x0 + 22, y0), (x0, y0 + 22), (x0 + 22, y0 + 22)):
        a.box(lx, ly, 0, 3, 3, 28, col)
    a.box(x0 - 1, y0 - 1, 28, 27, 27, 4, seat)
    a.box(x0 - 1, y0 - 1, 32, 4, 27, 28, col)
    a.box(x0 - 1.5, y0 + 2, 40, 5, 21, 16, seat)


def shelf(r, x0, y0, w, d, h, col='#f4efe6', levels=3):
    a = r.a
    a.box(x0, y0, 0, w, d, h, col, left=shade(col, 0.98))
    # open cubbies on the front (facing lower-left)
    lh = (h - 8) / levels
    for k in range(levels):
        z = 4 + k * lh
        for j in range(2):
            cw = (w - 12) / 2
            u0 = x0 + 4 + j * (cw + 4)
            a.face([(u0, y0 + d + 0.1, z), (u0 + cw, y0 + d + 0.1, z), (u0 + cw, y0 + d + 0.1, z + lh - 4), (u0, y0 + d + 0.1, z + lh - 4)], shade(col, 0.82), ink(col), 1)
            # back of cubby shadow
            a.face([(u0, y0 + d + 0.2, z + lh - 4), (u0 + cw, y0 + d + 0.2, z + lh - 4), (u0 + cw, y0 + d + 0.2, z + lh - 9), (u0, y0 + d + 0.2, z + lh - 9)], shade(col, 0.7), None)


def books_row(r, x0, y0, z, n, colors, height=(16, 22)):
    a = r.a
    x = x0
    for k in range(n):
        c = colors[k % len(colors)]
        hh = height[0] + (k * 7) % (height[1] - height[0] + 1)
        a.box(x, y0, z, 3.6, 12, hh, c)
        x += 4


def monitor(r, x0, y0, z):
    a = r.a
    a.box(x0 + 14, y0 + 2, z, 12, 8, 2, '#2a2d38')
    a.box(x0 + 18, y0 + 4, z + 2, 4, 3, 10, '#2a2d38')
    a.box(x0, y0 + 2, z + 12, 40, 3, 26, '#22252f')

    def screen(s):
        g = s.grad([(0, '#3c6fd6'), (1, '#7c4fd6')], 0, 0, 1, 1)
        s.poly([(1.5, 1.5), (38.5, 1.5), (38.5, 24.5), (1.5, 24.5)], g, None)
        s.poly([(4, 18), (14, 10), (22, 16), (30, 8), (37, 14), (37, 23), (4, 23)], '#58d68d', None, op=0.85)
        s.ellipse(30, 6, 2.5, 2.5, '#ffd166', None)
    a.on_left(x0, y0 + 5, z + 38, screen)


def nightstand(r, x0, y0, w=36, d=36, h=34, col='#e9a664'):
    a = r.a
    a.box(x0, y0, 0, w, d, h, col)
    a.face([(x0 + 3, y0 + d + 0.1, 6), (x0 + w - 3, y0 + d + 0.1, 6), (x0 + w - 3, y0 + d + 0.1, h - 6), (x0 + 3, y0 + d + 0.1, h - 6)], shade(col, 1.05))
    p = P(x0 + w / 2, y0 + d, h / 2)
    a.ellipse(p[0], p[1], 2.4, 1.6, '#8a5a32', None)


def lamp_floor(r, x0, y0):
    a = r.a
    a.cyl(x0, y0, 0, 7, 2, '#3a3a40')
    p0, p1 = P(x0, y0, 2), P(x0, y0, 90)
    a.line([p0, p1], '#3a3a40', 2.2)
    a.cone_cyl(x0, y0, 84, 13, 7, 16, '#f6e3b4')


def plant_big(r, x0, y0):
    a = r.a
    a.cone_cyl(x0, y0, 0, 10, 13, 20, '#d9774b')
    cx, cy = P(x0, y0, 20)
    for k, (ang, ln) in enumerate([(-100, 38), (-70, 34), (-130, 32), (-45, 26), (-155, 24), (-85, 44)]):
        t = math.radians(ang)
        ex, ey = cx + math.cos(t) * ln, cy + math.sin(t) * ln
        col = '#3f9a4a' if k % 2 else '#4fb257'
        a.path(f'M{cx:.1f},{cy:.1f} Q{cx + math.cos(t) * ln * 0.5 - 6:.1f},{cy + math.sin(t) * ln * 0.5:.1f} {ex:.1f},{ey:.1f} '
               f'Q{cx + math.cos(t) * ln * 0.5 + 6:.1f},{cy + math.sin(t) * ln * 0.5:.1f} {cx:.1f},{cy:.1f} Z', col, ink(col), 1.1)


def wardrobe(r, x0, y0, w, d, h, col='#f6efe6', knob='#d9b24a'):
    a = r.a
    floor_shadow(r, x0, y0, w, d)
    a.box(x0, y0, 0, w, d, h, col)
    a.box(x0 - 1, y0 - 1, h, w + 2, d + 2, 4, shade(col, 0.95))
    # two doors on the front (facing lower-left)
    for k in range(2):
        u0 = x0 + 3 + k * (w - 6) / 2
        u1 = u0 + (w - 6) / 2 - 1.5
        a.face([(u0, y0 + d + 0.1, 6), (u1, y0 + d + 0.1, 6), (u1, y0 + d + 0.1, h - 4), (u0, y0 + d + 0.1, h - 4)], shade(col, 1.03))
        a.face([(u0 + 4, y0 + d + 0.2, 14), (u1 - 4, y0 + d + 0.2, 14), (u1 - 4, y0 + d + 0.2, h - 14), (u0 + 4, y0 + d + 0.2, h - 14)], shade(col, 0.96))
        p = P(u1 - 2 if k == 0 else u0 + 2, y0 + d, h * 0.5)
        a.ellipse(p[0], p[1], 1.8, 2.4, knob, ink(knob), 0.8)


def vanity(r, x0, w, d, h, col='#ffffff', mirror_frame='#d9b24a'):
    """A dressing table against the right wall with a big oval mirror above it."""
    a = r.a
    floor_shadow(r, x0, 0, w, d)
    for lx in (x0 + 2, x0 + w - 6):
        a.box(lx, d - 6, 0, 4, 4, h - 4, shade(col, 0.92))
    a.box(x0, 0, h - 16, w, d, 12, col)
    a.face([(x0 + 6, d + 0.1, h - 13), (x0 + w - 6, d + 0.1, h - 13), (x0 + w - 6, d + 0.1, h - 7), (x0 + 6, d + 0.1, h - 7)], shade(col, 0.96))
    p = P(x0 + w / 2, d, h - 10)
    a.ellipse(p[0], p[1], 2.2, 1.4, mirror_frame, None)
    a.box(x0 - 1, -1, h - 4, w + 2, d + 2, 4, col)
    # the mirror on the wall
    cx = x0 + w / 2
    f = lambda u, v: P(cx + u, 0.8, h + 60 - v)
    outer = [f(math.cos(math.radians(t)) * 24, math.sin(math.radians(t)) * 32 + 2) for t in range(0, 361, 10)]
    inner = [f(math.cos(math.radians(t)) * 20, math.sin(math.radians(t)) * 28 + 2) for t in range(0, 361, 10)]
    a.poly(outer, mirror_frame)
    g = a.grad([(0, '#e6f6fb'), (1, '#a9d8e8')], 0, 0, 1, 1)
    a.poly(inner, g, ink(mirror_frame), 1)
    a.line([f(-10, -10), f(4, -22)], '#ffffff', 2.4, 0.7)
    a.line([f(-6, 6), f(8, -6)], '#ffffff', 1.6, 0.6)


def stool(r, x0, y0, col='#f49ac1'):
    a = r.a
    floor_shadow(r, x0 - 6, y0 - 6, 14, 14, 4)
    a.cyl(x0, y0, 0, 2, 22, '#d9b24a')
    a.cyl(x0, y0, 22, 10, 7, col)


def round_rug(r, cx, cy, rad, col='#f7c6da', inner='#fde3ee'):
    a = r.a
    pts = [P(cx + math.cos(math.radians(t)) * rad, cy + math.sin(math.radians(t)) * rad, 0.3) for t in range(0, 361, 6)]
    a.poly(pts, col, ink(col), 1.4)
    pts2 = [P(cx + math.cos(math.radians(t)) * rad * 0.72, cy + math.sin(math.radians(t)) * rad * 0.72, 0.4) for t in range(0, 361, 6)]
    a.poly(pts2, inner, None)
    for k in range(18):
        t = math.radians(k * 20)
        p = P(cx + math.cos(t) * rad * 0.86, cy + math.sin(t) * rad * 0.86, 0.5)
        star(a, p, 3, '#ffffff', 0.8)


def fairy_lights(r, wall='right', z=250, span=(20, 330)):
    a = r.a
    pts = []
    for k in range(41):
        t = span[0] + (span[1] - span[0]) * k / 40
        sag = 14 * math.sin(math.pi * ((k % 10) / 10))
        pts.append(P(t, 0.5, z - sag) if wall == 'right' else P(0.5, t, z - sag))
    a.line(pts, '#6b5a50', 0.9, 0.8)
    for k, p in enumerate(pts[::2]):
        c = ['#ffe27a', '#ffffff', '#ffb3d9', '#b9f0ff'][k % 4]
        a.ellipse(p[0], p[1] + 2.6, 4.5, 4.5, c, None, op=0.25)
        a.ellipse(p[0], p[1] + 2.6, 1.8, 2.2, c, ink(c), 0.6)


def floor_cushion(r, x0, y0, col):
    a = r.a
    floor_shadow(r, x0, y0, 30, 30, 3, 0.15)
    a.rbox(x0, y0, 0, 30, 30, 7, col, r=8)
    c = P(x0 + 15, y0 + 15, 7)
    a.ellipse(c[0], c[1], 2, 1.2, shade(col, 0.75), None)


# ================= ROOMS =================

@room('brother')
def brother(r):
    a = r.a
    shell(r, '#9fc7ea', '#b6d6f2', '#d99a62')
    wall_pattern(r, '#8fbbe3', 'left', spacing=40, size=3.5, z0=40)
    wall_pattern(r, '#a3c9ee', 'right', spacing=40, size=3.5, z0=40)
    for el in list(a.out[-200:]):
        pass
    window_right(r, 120, 120, 70, 100)

    def ball_poster(s):
        s.poly([(3, 3), (57, 3), (57, 79), (3, 79)], '#1f8f4e', None)
        s.raw('<text x="30" y="40" font-family="DejaVu Sans" font-weight="bold" font-size="30" fill="#ffffff" text-anchor="middle">7</text>')
        s.ellipse(30, 58, 9, 9, '#ffffff', '#222222', 1.2)
        s.poly([(30, 53), (34, 56), (33, 61), (27, 61), (26, 56)], '#222222', None)
        s.poly([(3, 66), (57, 66), (57, 79), (3, 79)], '#ffd23f', None)
    poster_left(r, 140, 120, 60, 82, ball_poster)

    def flag_poster(s):
        s.poly([(3, 3), (47, 3), (47, 57), (3, 57)], '#2c3e8f', None)
        for k in range(5):
            x, y = 9 + k * 8, 14 + (k % 2) * 8
            s.poly([(x, y - 4), (x + 1.2, y - 1.2), (x + 4, y), (x + 1.2, y + 1.2), (x, y + 4), (x - 1.2, y + 1.2), (x - 4, y), (x - 1.2, y - 1.2)], '#ffd23f', None)
        s.poly([(8, 44), (25, 32), (42, 44)], '#e94e6b', None)
    poster_right(r, 250, 140, 50, 60, flag_poster)

    curtains_right(r, 120, 120, 70, 100)
    wall_shelf_left(r, 30, 150, 70)
    wall_clock_left(r, 112, 235)
    sunlight(r, 120, 70)
    floor_shadow(r, 236, 0, 84, 34)
    shelf(r, 236, 0, 84, 34, 120)
    books_row(r, 244, 4, 120, 9, ['#e94e6b', '#3a6fd8', '#f3b63a', '#2bb3a8', '#7a4ad6'])
    floor_shadow(r, 40, 0, 150, 56)
    desk(r, 40, 0, 150, 56, 66)
    monitor(r, 120, 0, 66)
    desk_lamp(r, 170, 12, 66)
    floor_shadow(r, 0, 40, 36, 36)
    nightstand(r, 0, 40)
    floor_shadow(r, 0, 120, 150, 96, 8, 0.2)
    bx = bed(r, 0, 120, 150, 96)
    floor_shadow(r, 200, 70, 26, 26, 4)
    chair(r, 200, 70)
    rug_sadu(r, 120, 150, 190, 150)
    beanbag(r, 262, 70)
    plant_big(r, 330, 30)

    # where things can go
    r.surface('desk', 46, 118, 8, 50, 66, 1.6)
    r.surface('desk_right', 160, 168, 20, 50, 66, 0.3)
    r.surface('nightstand', 4, 32, 44, 72, 34, 0.5)
    r.surface('shelf_top', 286, 316, 6, 30, 120, 0.4)
    r.surface('bed', 8 + 54, 146, 126, 210, 28, 1.3)
    r.surface('rug', 158, 290, 160, 260, 0.3, 1.0)
    r.surface('floor_front', 40, 120, 240, 330, 0, 1.0)
    r.surface('floor_right', 236, 330, 112, 150, 0, 0.9)
    r.surface('chair', 202, 222, 72, 92, 32, 0.3)


@room('sister')
def sister(r):
    a = r.a
    shell(r, '#f7c3d3', '#fbd5e1', '#e8c49a')
    wall_pattern(r, '#f2aec4', 'left', spacing=40, size=3.5, z0=40)
    wall_pattern(r, '#f6bfd1', 'right', spacing=40, size=3.5, z0=40)
    window_right(r, 40, 120, 64, 96)
    curtains_right(r, 40, 120, 64, 96, '#c7a6ee')
    fairy_lights(r, 'left', 262, (20, 330))

    def singer(s):
        g = s.grad([(0, '#7a4ad6'), (1, '#e94e9b')], 0, 0, 0, 1)
        s.poly([(3, 3), (57, 3), (57, 79), (3, 79)], g, None)
        s.ellipse(30, 30, 11, 11, '#ffd9b8', None)
        s.path('M17,30 Q18,14 30,14 Q42,14 43,30 L45,46 L15,46 Z', '#3a2418', None)
        s.ellipse(30, 31, 9, 10, '#ffd9b8', None)
        s.poly([(20, 52), (40, 52), (44, 79), (16, 79)], '#ffd23f', None)
        s.line([(41, 40), (47, 56)], '#2a2a30', 2.4)
        s.ellipse(40, 38, 3, 3, '#c0c4cc', '#2a2a30', 0.8)
        for k in range(4):
            s.ellipse(10 + k * 14, 8 + (k % 2) * 4, 1.6, 1.6, '#ffffff', None)
    poster_left(r, 150, 130, 60, 82, singer)
    wall_shelf_left(r, 40, 175, 60)

    vanity(r, 112, 80, 34, 60)
    stool(r, 152, 56)
    wardrobe(r, 250, 0, 80, 40, 150)
    floor_shadow(r, 0, 130, 140, 92, 8, 0.2)
    bed(r, 0, 130, 140, 92, frame='#ffffff', sheet='#fff8fb', blanket='#b894f0', pillow='#ffd1e3', pattern='hearts')
    floor_shadow(r, 0, 60, 36, 36)
    nightstand(r, 0, 60, col='#ffffff')
    round_rug(r, 215, 205, 78)
    floor_cushion(r, 300, 90, '#f49ac1')
    floor_cushion(r, 300, 128, '#b894f0')
    plant_big(r, 225, 22)

    r.surface('vanity', 116, 188, 6, 30, 60, 1.4)
    r.surface('nightstand', 4, 32, 64, 92, 34, 0.5)
    r.surface('bed', 62, 136, 136, 216, 28, 1.3)
    r.surface('rug', 160, 280, 150, 270, 0.3, 1.0)
    r.surface('floor_mid', 140, 300, 288, 330, 0, 0.8)
    r.surface('floor_side', 296, 330, 165, 290, 0, 0.5)
    r.surface('cushions', 300, 326, 92, 154, 7, 0.4)
    r.surface('floor_front', 40, 130, 240, 330, 0, 0.9)
    r.surface('wardrobe_top', 256, 324, 4, 36, 154, 0.3)
    r.surface('stool', 146, 158, 50, 62, 29, 0.15)


def render(rid):
    r = Room()
    ROOMS[rid](r)
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{VIEW_W * 3}" height="{VIEW_H * 3}" '
           f'viewBox="{VIEW_X} {VIEW_Y} {VIEW_W / ZOOM:.3f} {VIEW_H / ZOOM:.3f}">'
           f'<defs>{"".join(r.a.defs)}</defs>{"".join(r.a.out)}</svg>')
    data = resvg_py.svg_to_bytes(svg_string=svg)
    im = Image.open(io.BytesIO(bytes(data))).convert('RGB')
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, f'room_{rid}.jpg'), quality=88)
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
