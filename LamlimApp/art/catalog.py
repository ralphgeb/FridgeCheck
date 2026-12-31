"""The full catalogue of items: about ten different designs for every kind of thing.

Every item is drawn lined up with the room's axes (its long side along x). The game mirrors items left-right,
which turns them to line up with the other axis, so each design can face either way.
CAT[id] = (category, draw function, size override in cm or None)."""
import math
from iso import P, C, shade, ink, circle_pts, rounded_rect, convex_hull
from items import L, T, mapped, extrude, depth_vec, clock_face, mug, phone, ball_base, lipstick, polish, teddy, handbag, candle, scrunchie
from items_soft import thobe, lying, fill_grad, crease, tee, HOODIE, scarf, houndstooth, sheila, sneaker, controller, glasses, book, cap

CAT = {}


def reg(cat, iid, size=None):
    def deco(fn):
        CAT[iid] = (cat, fn, size)
        return fn
    return deco


def many(cat, prefix, variants, draw, sizes=None):
    """Register one design per variant: draw(a, *variant)."""
    for k, v in enumerate(variants):
        v = v if isinstance(v, tuple) else (v,)
        CAT[f'{prefix}{k}'] = (cat, (lambda v: lambda a: draw(a, *v))(v), (sizes or {}).get(k))


# ================= CLOCKS =================

def clock_bells(a, col, feet='#3a2a22'):
    a.shadow(15, 5)
    for u in (-6, 6):
        a.line([P(u, 0, 0), P(u * 0.7, 0, 5)], ink(col), 1.6)
    f = L(0, 0, 0)
    cx, cy, r = 0, -15, 11
    extrude(a, mapped(f, circle_pts(cx, cy, r, 32)), depth_vec(6), col)
    for u in (-8, 8):
        bc = f(cx + u, cy - 10)
        a.ellipse(bc[0] + 1.5, bc[1], 5.2, 4.2, shade(col, 0.95), sw=1.1, rot=-20 if u < 0 else 20)
    hm = f(cx, cy - 12)
    a.line([hm, (hm[0], hm[1] - 3)], ink(col), 1.4)
    clock_face(a, f, cx, cy, r - 2.5)


def clock_mantel(a, wood, rim='#d9a441'):
    a.shadow(18, 6)
    a.box(-13, -5, 0, 26, 9, 3.5, shade(wood, 0.85))
    f = L(-11, 4, 3.5)
    arch = [(0, 0)] + [(11 + 11 * math.cos(math.radians(t)), -15 + 11 * math.sin(math.radians(t))) for t in range(180, 361, 10)] + [(22, 0)]
    extrude(a, mapped(f, arch), depth_vec(7), wood)
    clock_face(a, f, 11, -14, 7.6, rim=rim)


def clock_pill(a, col, feet='#4f7fd6'):
    a.shadow(17, 5)
    for u in (-7, 7):
        p = P(u, 0, 0)
        a.ellipse(p[0], p[1] - 1.5, 2.6, 1.9, feet, sw=0.9)
    f = L(0, 0, 3)
    extrude(a, mapped(f, rounded_rect(-13, -17, 26, 17, 8, 8)), depth_vec(7), col)
    a.poly(mapped(f, rounded_rect(-10, -14.5, 20, 12, 6, 8)), '#fff7f0', ink(col), 0.9)
    c = f(0, -8.5)
    a.line([c, f(-3.5, -11)], '#3a2a22', 1.5)
    a.line([c, f(5.5, -9.5)], '#3a2a22', 1.1)
    a.ellipse(c[0], c[1], 1, 1, '#d9534f', None)
    tp = P(0, -3, 20)
    a.ellipse(tp[0], tp[1], 2.4, 1.3, shade(col, 0.85))


def clock_digital(a, col, digits='#5cf08a', screen='#151824'):
    a.shadow(17, 6)
    a.box(-12, -6, 0, 24, 8, 12, col)

    def scr(s):
        s.path('M2,2 h20 a1.5,1.5 0 0 1 1.5,1.5 v6 a1.5,1.5 0 0 1 -1.5,1.5 h-20 a1.5,1.5 0 0 1 -1.5,-1.5 v-6 a1.5,1.5 0 0 1 1.5,-1.5 Z', screen)
        # seven-segment style digits drawn as bars (no font needed)
        for x0, segs in ((4, 'bc'), (9, 'abdeg'), (15.5, 'abcdg'), (20, 'abcdef')):
            for sg in segs:
                p = {'a': ((0, 3), (3, 3)), 'b': ((3, 3), (3, 6)), 'c': ((3, 6), (3, 9)), 'd': ((0, 9), (3, 9)),
                     'e': ((0, 6), (0, 9)), 'f': ((0, 3), (0, 6)), 'g': ((0, 6), (3, 6))}[sg]
                s.line([(x0 + p[0][0], p[0][1]), (x0 + p[1][0], p[1][1])], digits, 0.9)
        s.ellipse(13.2, 5, 0.45, 0.45, digits, None)
        s.ellipse(13.2, 7.4, 0.45, 0.45, digits, None)
    a.on_left(-12, 2, 12, scr)


def clock_deco(a, col, rim='#e0b049'):
    a.shadow(16, 6)
    a.box(-12, -5, 0, 24, 8, 4, shade(col, 0.8))
    f = L(-9, 3, 4)
    shape = [(0, 0), (0, -9), (3, -9), (3, -16), (6, -16), (6, -21), (12, -21), (12, -16), (15, -16), (15, -9), (18, -9), (18, 0)]
    extrude(a, mapped(f, shape), depth_vec(6), col)
    clock_face(a, f, 9, -10.5, 6.2, face='#fff3d6', rim=rim, ticks=False)


for k, (fn, args) in enumerate([(clock_bells, ('#e8504a',)), (clock_bells, ('#2bb3a8',)), (clock_mantel, ('#9b5b34',)),
                                (clock_mantel, ('#3a3a42', '#c0c4cc')), (clock_pill, ('#f4a6c1',)), (clock_pill, ('#9fdcc4', '#f08a3c')),
                                (clock_digital, ('#2d3142',)), (clock_digital, ('#f4f2ee', '#e94e4e', '#2a2b31')),
                                (clock_deco, ('#3f8f6b',)), (clock_deco, ('#2c3e8f', '#f2c94c'))]):
    CAT[f'clock{k}'] = ('clock', (lambda fn, args: lambda a: fn(a, *args))(fn, args), None)


# ================= MUGS =================

def stripes(col, zs=(3.2, 6.2)):
    def d(a, bx, by, rx, ry, h):
        for z in zs:
            a.path(f'M{bx - rx:.2f},{by - z:.2f} A{rx:.2f},{ry:.2f} 0 0 0 {bx + rx:.2f},{by - z:.2f}', 'none', col, 1.6, 0.9)
    return d


def heart(col):
    def d(a, bx, by, rx, ry, h):
        x, y = bx - 1.5, by - h * 0.45
        a.path(f'M{x:.2f},{y + 2.6:.2f} c-3,-2 -4,-4.5 -2,-5.6 c1.2,-0.7 2,0 2,0.8 c0,-0.8 0.8,-1.5 2,-0.8 c2,1.1 1,3.6 -2,5.6 Z', col, ink(col), 0.7)
    return d


def dots(col):
    def d(a, bx, by, rx, ry, h):
        for u, z in ((-3.8, 3), (0.5, 4.5), (3.6, 2.4), (-2, 8.2), (2.8, 8.8), (-4.6, 6.6)):
            a.ellipse(bx + u, by - z, 1.1, 1.0, col, None, op=0.95)
    return d


def star_badge(col):
    def d(a, bx, by, rx, ry, h):
        x, y = bx - 1, by - h * 0.5
        pts = [(x + 3.4 * math.cos(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45),
                y + 3.4 * math.sin(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
        a.poly(pts, col, ink(col), 0.7)
    return d


def moon(col):
    def d(a, bx, by, rx, ry, h):
        x, y = bx - 1, by - h * 0.5
        a.path(f'M{x + 1:.2f},{y - 3.4:.2f} A3.4,3.4 0 1 0 {x + 1:.2f},{y + 3.4:.2f} A2.6,2.6 0 1 1 {x + 1:.2f},{y - 3.4:.2f} Z', col, None)
        a.path(f'M{bx - rx:.2f},{by - 1.8:.2f} A{rx:.2f},{ry:.2f} 0 0 0 {bx + rx:.2f},{by - 1.8:.2f}', 'none', col, 1.1, 0.9)
    return d


def flowers(col):
    def d(a, bx, by, rx, ry, h):
        for u, z in ((-3, 5), (2.6, 8.5), (1, 3.2)):
            for k in range(5):
                t = math.radians(k * 72)
                a.ellipse(bx + u + math.cos(t) * 1.1, by - z + math.sin(t) * 1.1, 0.9, 0.9, col, None)
            a.ellipse(bx + u, by - z, 0.6, 0.6, '#ffd23f', None)
    return d


many('mug', 'mug', [
    ('#2bb3a8', stripes('#ffffff')), ('#f6f1ea', heart('#e94e6b'), 6.5, 13, '#7a4a2b'), ('#f3b63a', dots('#ffffff'), 6, 14, '#f2e7d5'),
    ('#1f8f4e', star_badge('#ffd23f'), 6.8, 12.5), ('#2c3e8f', moon('#ffd37a'), 6.2, 15, '#b9d8e8'),
    ('#e2463f', stripes('#ffffff', (11,)), 6.6, 12), ('#f7c6da', flowers('#ffffff'), 6.2, 13, '#c98b5a'),
    ('#9aa3ad', dots('#5a6470'), 7, 11, '#5b3520'), ('#f08a3c', stripes('#fff2d6', (4, 7, 10)), 5.8, 14.5), ('#8a63d2', heart('#ffd1e3'), 6.4, 13.5, '#f2e7d5'),
], lambda a, col, deco=None, r=6.5, h=13, drink='#5b3520': mug(a, col, deco, r, h, drink))


# ================= BOOKS =================

def d_label(col, lines='#8a2a22'):
    def d(s):
        s.poly([(3, 4), (12, 4), (12, 9), (3, 9)], col, ink(col), 0.4)
        s.line([(4.5, 6), (10.5, 6)], lines, 0.6)
        s.line([(4.5, 7.5), (8.5, 7.5)], lines, 0.6)
        s.line([(1.2, 0.8), (1.2, 20.2)], col, 0.6)
    return d


def d_planet(s):
    s.ellipse(7, 10, 4, 4, '#f6d33a', ink('#f6d33a'), 0.4)
    s.ellipse(7, 10, 6, 1.5, 'none', '#ffffff', 0.5, 0.9)
    for (x, y) in ((3, 4), (11, 5), (4, 16), (11, 16)):
        s.ellipse(x, y, 0.5, 0.5, '#ffffff', None)


def d_star(col):
    def d(s):
        cx, cy = 7.5, 10.5
        pts = []
        for k in range(16):
            r = 5 if k % 2 == 0 else 3.4
            t = math.radians(k * 22.5)
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
        s.poly(pts, 'none', col, 0.6)
        s.ellipse(cx, cy, 2, 2, col, None)
        s.poly([(1.5, 1.5), (13.5, 1.5), (13.5, 19.5), (1.5, 19.5)], 'none', col, 0.5)
    return d


def d_burst(s):
    pts = []
    for k in range(18):
        r = 6 if k % 2 == 0 else 3.6
        t = math.radians(k * 20)
        pts.append((7.5 + r * math.cos(t), 11 + r * math.sin(t)))
    s.poly(pts, '#e94e4e', ink('#e94e4e'), 0.4)
    s.poly([(1, 1), (14, 1), (14, 4.5), (1, 4.5)], '#2f5bb8', None)
    s.ellipse(7.5, 11, 2, 2, '#ffffff', None)


def d_stripes(col):
    def d(s):
        for y in (4, 7, 15):
            s.poly([(0.4, y), (14.6, y), (14.6, y + 1.4), (0.4, y + 1.4)], col, None)
    return d


def d_heart(s):
    s.path('M7.5,14 c-5,-3.5 -6,-7.5 -3,-8.6 c1.8,-0.6 3,0.4 3,1.6 c0,-1.2 1.2,-2.2 3,-1.6 c3,1.1 2,5.1 -3,8.6 Z', '#e94e6b', ink('#e94e6b'), 0.4)


def d_leaf(s):
    s.path('M7.5,16 Q2,10 7.5,4 Q13,10 7.5,16 Z', '#7ccf6a', ink('#7ccf6a'), 0.4)
    s.line([(7.5, 15), (7.5, 5)], '#3f8f3a', 0.5)


def d_dots(col):
    def d(s):
        for i in range(4):
            for j in range(5):
                s.ellipse(2.5 + i * 3.4, 2.5 + j * 4, 0.7, 0.7, col, None)
    return d


def d_moon(s):
    s.path('M9,5 A6,6 0 1 0 9,17 A4.6,4.6 0 1 1 9,5 Z', '#ffd37a', None)
    for (x, y) in ((11, 6), (12, 12), (4, 4)):
        s.ellipse(x, y, 0.5, 0.5, '#ffffff', None)


def d_title(col):
    def d(s):
        s.line([(3, 5), (12, 5)], col, 1.2)
        s.line([(3, 7.5), (9, 7.5)], col, 0.8)
        s.poly([(3, 11), (12, 11), (12, 18), (3, 18)], 'none', col, 0.5)
    return d


many('book', 'book', [
    ('#cf3a34', 15, 21, 3, d_label('#f2c94c')), ('#2f5bb8', 14, 20, 2.6, d_planet), ('#1f7a4c', 15, 21, 3.6, d_star('#e8c35a')),
    ('#f6c33a', 15, 22, 1.4, d_burst), ('#7a4ad6', 14, 20, 3.2, d_stripes('#ffd23f')), ('#f7c6da', 13, 18, 2.4, d_heart),
    ('#e9dcc4', 15, 21, 2.8, d_leaf), ('#26313f', 16, 23, 3.4, d_moon), ('#f08a3c', 14, 19, 2.2, d_dots('#ffffff')),
    ('#2bb3a8', 15, 21, 4.2, d_title('#ffffff')),
], lambda a, col, w, d, t, design: book(a, col, w, d, t, design))


# ================= ELECTRONICS =================

def remote(a, col='#c9ccd4', btn='#2a2b31'):
    def d(s, under):
        body = 'M-2.6,-9 Q-2.6,-10 -1.6,-10 L1.6,-10 Q2.6,-10 2.6,-9 L2.6,9 Q2.6,10 1.6,10 L-1.6,10 Q-2.6,10 -2.6,9 Z'
        if under:
            s.path(body, shade(col, 0.6), None)
            return
        s.path(body, fill_grad(s, col), ink(col))
        s.ellipse(0, -6.6, 1.7, 1.7, shade(col, 0.8), ink(col), 0.4)
        s.ellipse(0, -6.6, 1.0, 1.0, shade(col, 1.1), None)
        for j in range(4):
            for i in (-1, 1):
                s.poly([(i * 1.1 - 0.6, -2 + j * 2.4), (i * 1.1 + 0.6, -2 + j * 2.4), (i * 1.1 + 0.6, -0.9 + j * 2.4), (i * 1.1 - 0.6, -0.9 + j * 2.4)], btn, None)
        s.ellipse(0, 8, 0.6, 0.6, '#e94e4e', None)
        s.path('M-2.1,-8 L-2.1,6', 'none', '#ffffff', 0.5, 0.5)
    lying(a, 0, d, (6, 4), 1.4)


def headphones(a, col='#f6c33a', pad='#f4efe6'):
    a.shadow(11, 4)
    # the band arching up behind, two ear cups lying on their sides
    a.path('M-8,-4 Q-9,-17 0,-17.4 Q9,-17 8,-4', 'none', ink(col), 2.6)
    a.path('M-8,-4 Q-9,-17 0,-17.4 Q9,-17 8,-4', 'none', col, 1.7)
    a.path('M-6.4,-13 Q0,-16 6.4,-13', 'none', '#ffffff', 0.6, 0.5)
    for x in (-7.5, 7.5):
        a.ellipse(x, -3.4, 3.6, 4.4, col, ink(col))
        a.ellipse(x + (1.4 if x < 0 else -1.4), -3.4, 2.2, 3.4, pad, ink(pad), 0.4)
        a.ellipse(x - 1, -5, 0.8, 1.2, '#ffffff', None, op=0.5)


ELEC = [
    lambda a: phone(a, '#7fd1a6', 0), lambda a: phone(a, '#a786df', 0, screen='#243a6b'),
    lambda a: phone(a, '#2e2e33', 0, screen='#2d6fb7'), lambda a: phone(a, '#f07a9c', 0, screen='#1b1e2c'),
    lambda a: controller(a, '#2a2b31', 0), lambda a: controller(a, '#f4f2ee', 0, stick='#3a3b44'),
    lambda a: controller(a, '#d8332e', 0, btns=('#ffffff',) * 4), lambda a: remote(a),
    lambda a: remote(a, '#2a2b31', '#9aa3ad'), lambda a: headphones(a),
]
for k, fn in enumerate(ELEC):
    CAT[f'elec{k}'] = ('electronics', fn, {7: 18, 8: 18, 9: 18}.get(k, 16 if k < 4 else 16))


# ================= CLOTHES =================

def folded(a, col, pattern=None, w=26, d=20, t=4.2, collar=False):
    """A folded top or trousers: a soft flat stack with fold lines."""
    a.shadow(w * 0.7, d * 0.4)
    x, y = -w / 2, -d / 2
    a.rbox(x, y, 0, w, d, t, col, r=3)
    for k in (1, 2):
        z = t * k / 3
        a.line3([(x + 2, y + d + 0.05, z), (x + w - 2, y + d + 0.05, z)], shade(col, 0.75), 0.5)
        a.line3([(x + w + 0.05, y + 2, z), (x + w + 0.05, y + d - 2, z)], shade(col, 0.7), 0.5)

    def top(s):
        shape = f'M3,0 L{w - 3},0 Q{w},0 {w},3 L{w},{d - 3} Q{w},{d} {w - 3},{d} L3,{d} Q0,{d} 0,{d - 3} L0,3 Q0,0 3,0 Z'
        s.clip_open(shape)
        if pattern:
            pattern(s, w, d)
        s.path(f'M{w * 0.3},0 Q{w * 0.32},{d / 2} {w * 0.3},{d}', 'none', shade(col, 0.82), 0.6)
        s.path(f'M{w * 0.7},0 Q{w * 0.68},{d / 2} {w * 0.7},{d}', 'none', shade(col, 0.82), 0.6)
        if collar:
            s.path(f'M{w / 2 - 4},0 Q{w / 2},5 {w / 2 + 4},0', shade(col, 0.7), ink(col), 0.5)
        s.clip_close()
    a.on_top(x, y, t, top)


def knit(col):
    def p(s, w, d):
        for j in range(int(d / 2.4) + 1):
            for i in range(int(w / 2.4) + 1):
                x, y = i * 2.4, j * 2.4
                s.path(f'M{x},{y} L{x + 1.2},{y + 1.4} L{x + 2.4},{y}', 'none', col, 0.5)
    return p


def jeans(s, w, d):
    s.path(f'M{w * 0.15},{d * 0.2} Q{w * 0.15},{d * 0.55} {w * 0.3},{d * 0.6} L{w * 0.3},{d * 0.2}', 'none', '#f2c94c', 0.5, 1, 'stroke-dasharray="0.8 0.5"')
    s.ellipse(w * 0.5, d * 0.12, 0.8, 0.8, '#c9a13b', None)
    s.path(f'M0,{d * 0.08} L{w},{d * 0.08}', 'none', '#f2c94c', 0.4, 1, 'stroke-dasharray="0.8 0.5"')


def plaid(c1, c2):
    def p(s, w, d):
        for k in range(0, int(w) + 4, 5):
            s.poly([(k, 0), (k + 2, 0), (k + 2, d), (k, d)], c1, None, op=0.6)
        for k in range(0, int(d) + 4, 5):
            s.poly([(0, k), (w, k), (w, k + 2), (0, k + 2)], c1, None, op=0.6)
        for k in range(0, int(w) + 4, 5):
            s.line([(k + 3.5, 0), (k + 3.5, d)], c2, 0.4)
    return p


def jersey_print(s):
    for x in (-9, -3, 3, 9):
        s.poly([(x - 1.4, -16), (x + 1.4, -16), (x + 1.4, 16), (x - 1.4, 16)], '#ffffff', None, op=0.9)


def rainbow_print(s):
    for k, c in enumerate(['#e94e4e', '#f6a13a', '#f6d33a', '#58c27d', '#3a8fd8']):
        r = 7.5 - k * 1.2
        s.path(f'M{-r:.1f},2 A{r:.1f},{r:.1f} 0 0 1 {r:.1f},2', 'none', c, 1.2)


def chest_heart(s):
    s.path('M5.5,-4 c-2.6,-2 -3.2,-4.2 -1.6,-4.8 c1,-0.4 1.6,0.2 1.6,0.9 c0,-0.7 0.6,-1.3 1.6,-0.9 c1.6,0.6 1,2.8 -1.6,4.8 Z', '#e94e6b', None)


def big_star(s):
    pts = [(4.5 * math.cos(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45),
            1 + 4.5 * math.sin(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
    s.poly(pts, '#ffd23f', ink('#ffd23f'), 0.4)


def band(col):
    def p(s):
        s.poly([(-18, 3), (18, 3), (18, 6.5), (-18, 6.5)], col, None, op=0.9)
    return p


CLOTHES = [
    lambda a: tee(a, '#1f9d55', 0, jersey_print), lambda a: tee(a, '#2b2d36', 0, rainbow_print),
    lambda a: tee(a, '#f6f3ec', 0, chest_heart), lambda a: tee(a, '#e2463f', 0, band('#ffffff')),
    lambda a: tee(a, '#3c84de', 0, big_star), lambda a: tee(a, '#f08a3c', 0, None, HOODIE, collar=False),
    lambda a: folded(a, '#b79ce8', knit('#9a7fd0'), collar=True), lambda a: folded(a, '#3f6fb3', jeans, 22, 26, 3.4),
    lambda a: folded(a, '#c8322f', plaid('#7a1a18', '#2a2a2a'), collar=True), lambda a: thobe(a, 0),
]
for k, fn in enumerate(CLOTHES):
    CAT[f'cloth{k}'] = ('clothes', fn, {6: 28, 7: 28, 8: 28, 9: 36}.get(k))


# ================= BLANKETS (folded) =================

def blanket(a, col, pattern, w=34, d=26, t=9):
    a.shadow(w * 0.68, d * 0.42, op=0.18)
    x, y = -w / 2, -d / 2
    a.rbox(x, y, 0, w, d, t, col, r=4)
    # the folded layers showing along the sides
    for k in range(1, 4):
        z = t * k / 4
        a.line3([(x + 2.5, y + d + 0.05, z), (x + w - 2.5, y + d + 0.05, z)], shade(col, 0.72), 0.55)
        a.line3([(x + w + 0.05, y + 2.5, z), (x + w + 0.05, y + d - 2.5, z)], shade(col, 0.66), 0.55)

    def top(s):
        shape = f'M4,0 L{w - 4},0 Q{w},0 {w},4 L{w},{d - 4} Q{w},{d} {w - 4},{d} L4,{d} Q0,{d} 0,{d - 4} L0,4 Q0,0 4,0 Z'
        s.clip_open(shape)
        pattern(s, w, d)
        s.path(f'M0,{d * 0.5} Q{w / 2},{d * 0.56} {w},{d * 0.5}', 'none', shade(col, 0.8), 0.6)
        s.clip_close()
        s.path(shape, 'none', ink(col), 0.5)
    a.on_top(x, y, t, top)


def patchwork(cols):
    def p(s, w, d):
        k = 0
        for i in range(int(w / 7) + 1):
            for j in range(int(d / 7) + 1):
                c = cols[(i + j * 2) % len(cols)]
                s.poly([(i * 7, j * 7), (i * 7 + 7, j * 7), (i * 7 + 7, j * 7 + 7), (i * 7, j * 7 + 7)], c, None)
                if (i + j) % 3 == 0:
                    for q in range(5):
                        t = math.radians(q * 72)
                        s.ellipse(i * 7 + 3.5 + math.cos(t) * 1.3, j * 7 + 3.5 + math.sin(t) * 1.3, 1, 1, '#ffffff', None)
                    s.ellipse(i * 7 + 3.5, j * 7 + 3.5, 0.7, 0.7, '#ffd23f', None)
                s.path(f'M{i * 7},{j * 7} L{i * 7 + 7},{j * 7}', 'none', '#ffffff', 0.3, 0.6, 'stroke-dasharray="0.6 0.5"')
    return p


def gingham(c):
    def p(s, w, d):
        for k in range(0, int(w) + 3, 3):
            s.poly([(k, 0), (k + 1.5, 0), (k + 1.5, d), (k, d)], c, None, op=0.45)
        for k in range(0, int(d) + 3, 3):
            s.poly([(0, k), (w, k), (w, k + 1.5), (0, k + 1.5)], c, None, op=0.45)
    return p


def sadu(s, w, d):
    for y0 in (3, d - 9):
        s.poly([(0, y0), (w, y0), (w, y0 + 6), (0, y0 + 6)], '#2a211d', None)
        x = 0
        while x < w:
            s.poly([(x, y0 + 5.4), (x + 4, y0 + 5.4), (x + 2, y0 + 0.6)], '#f6ecd8', None)
            s.poly([(x + 2, y0 + 0.6), (x + 6, y0 + 0.6), (x + 4, y0 + 5.4)], '#e8b04a', None)
            x += 4
    for i in range(int(w / 6)):
        s.poly([(3 + i * 6, d / 2), (5 + i * 6, d / 2 - 2), (7 + i * 6, d / 2), (5 + i * 6, d / 2 + 2)], '#f6ecd8', None)


def border(c):
    def p(s, w, d):
        s.poly([(2, 2), (w - 2, 2), (w - 2, d - 2), (2, d - 2)], 'none', c, 1.4)
        s.poly([(4, 4), (w - 4, 4), (w - 4, d - 4), (4, d - 4)], 'none', c, 0.4)
    return p


def stars(c):
    def p(s, w, d):
        for i in range(int(w / 6)):
            for j in range(int(d / 6)):
                x, y = 3 + i * 6 + (j % 2) * 3, 3 + j * 6
                pts = [(x + 1.6 * math.cos(math.radians(-90 + q * 36)) * (1 if q % 2 == 0 else 0.45),
                        y + 1.6 * math.sin(math.radians(-90 + q * 36)) * (1 if q % 2 == 0 else 0.45)) for q in range(10)]
                s.poly(pts, c, None)
    return p


def hearts(c):
    def p(s, w, d):
        for i in range(int(w / 7)):
            for j in range(int(d / 7)):
                x, y = 3.5 + i * 7 + (j % 2) * 3.5, 2.5 + j * 7
                s.path(f'M{x},{y + 3} c-2.5,-1.8 -3,-3.6 -1.5,-4.2 c0.9,-0.3 1.5,0.2 1.5,0.8 c0,-0.6 0.6,-1.1 1.5,-0.8 c1.5,0.6 1,2.4 -1.5,4.2 Z', c, None)
    return p


def waves(c):
    def p(s, w, d):
        for j in range(0, int(d) + 4, 4):
            s.path(f'M0,{j} ' + ' '.join(f'Q{i + 2},{j - 1.6} {i + 4},{j} T{i + 8},{j}' for i in range(0, int(w) + 8, 8)), 'none', c, 0.8)
    return p


def chevron(c):
    def p(s, w, d):
        for j in range(0, int(d) + 6, 5):
            s.path(f'M0,{j} ' + ' '.join(f'L{i + 3},{j - 2.5} L{i + 6},{j}' for i in range(0, int(w) + 6, 6)), 'none', c, 1.2)
    return p


many('blanket', 'blank', [
    ('#f7c6da', patchwork(['#f7c6da', '#bfe3c8', '#fff0a8', '#ffd1b3'])), ('#ffffff', gingham('#e94e6b')),
    ('#b8322f', sadu), ('#2bb3a8', border('#ffffff')), ('#2c3e8f', stars('#ffd23f')), ('#fde3ee', hearts('#e94e6b')),
    ('#9a9fb0', gingham('#ffffff')), ('#8fd3e8', waves('#ffffff')), ('#f6c33a', chevron('#ffffff')), ('#7a4ad6', border('#f6c33a')),
], blanket)


# ================= CUSHIONS =================

def cushion(a, col, pattern=None, tassel=None):
    w = 20
    shape = f'M{-w / 2},{-w / 2} Q0,{-w / 2 + 2} {w / 2},{-w / 2} Q{w / 2 - 2},0 {w / 2},{w / 2} Q0,{w / 2 - 2} {-w / 2},{w / 2} Q{-w / 2 + 2},0 {-w / 2},{-w / 2} Z'

    def d(s, under):
        if under:
            s.path(shape, shade(col, 0.6), None)
            return
        gid = s.uid('rg')
        s.defs.append(f'<radialGradient id="{gid}" cx="0.4" cy="0.35" r="0.75"><stop offset="0" stop-color="{shade(col, 1.2)}"/>'
                      f'<stop offset="0.7" stop-color="{col}"/><stop offset="1" stop-color="{shade(col, 0.78)}"/></radialGradient>')
        s.path(shape, f'url(#{gid})', ink(col))
        if pattern:
            s.clip_open(shape)
            pattern(s, w)
            s.clip_close()
        s.ellipse(0, 0, 0.9, 0.9, shade(col, 0.65), None)
        if tassel:
            for (x, y) in ((-w / 2, -w / 2), (w / 2, -w / 2), (w / 2, w / 2), (-w / 2, w / 2)):
                s.ellipse(x * 1.06, y * 1.06, 1.1, 1.1, tassel, ink(tassel), 0.3)
    lying(a, 0, d, (13, 7), 3.6)


def c_sadu(s, w):
    for y in (-3, 1):
        s.poly([(-w, y), (w, y), (w, y + 2.6), (-w, y + 2.6)], '#2a211d', None)
        for x in range(-12, 12, 3):
            s.poly([(x, y + 2.2), (x + 3, y + 2.2), (x + 1.5, y + 0.4)], '#e8b04a', None)


def c_rings(c):
    def p(s, w):
        for r in (3, 5.5, 8):
            s.ellipse(0, 0, r, r, 'none', c, 0.8)
    return p


def c_diamond(c):
    def p(s, w):
        s.poly([(0, -7), (7, 0), (0, 7), (-7, 0)], c, None, op=0.85)
        s.poly([(0, -3.6), (3.6, 0), (0, 3.6), (-3.6, 0)], '#ffffff', None, op=0.8)
    return p


def c_stripes(c):
    def p(s, w):
        for x in range(-12, 12, 4):
            s.poly([(x, -12), (x + 2, -12), (x + 2, 12), (x, 12)], c, None, op=0.8)
    return p


def c_star8(c):
    def p(s, w):
        pts = []
        for k in range(16):
            r = 6.5 if k % 2 == 0 else 4.4
            t = math.radians(k * 22.5)
            pts.append((r * math.cos(t), r * math.sin(t)))
        s.poly(pts, c, ink(c), 0.4)
    return p


def c_dots(c):
    def p(s, w):
        for i in range(-3, 4):
            for j in range(-3, 4):
                s.ellipse(i * 3 + (j % 2) * 1.5, j * 3, 0.6, 0.6, c, None)
    return p


many('cushion', 'cush', [
    ('#b8322f', c_sadu, '#e8b04a'), ('#f6c33a', c_rings('#ffffff')), ('#2bb3a8', c_diamond('#1f7a70')), ('#f7c6da', c_dots('#ffffff'), '#ffffff'),
    ('#2c3e8f', c_star8('#f2c94c'), '#f2c94c'), ('#e9dcc4', c_stripes('#c98b5a')), ('#7a4ad6', c_rings('#ffd1e3')),
    ('#3f8f6b', c_star8('#ffffff')), ('#f08a3c', c_stripes('#ffffff'), '#ffffff'), ('#ffffff', c_diamond('#3a7fe0')),
], lambda a, col, pat=None, tas=None: cushion(a, col, pat, tas))


# ================= FRUIT =================

def glossy(a, cx, cy, rx, ry, col, light=1.3):
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="{shade(col, light)}"/>'
                  f'<stop offset="0.6" stop-color="{col}"/><stop offset="1" stop-color="{shade(col, 0.72)}"/></radialGradient>')
    return f'url(#{gid})'


def leaf(a, x, y, ang, ln=4, col='#4fb257'):
    t = math.radians(ang)
    ex, ey = x + math.cos(t) * ln, y + math.sin(t) * ln
    nx, ny = -math.sin(t) * ln * 0.35, math.cos(t) * ln * 0.35
    mx, my = (x + ex) / 2, (y + ey) / 2
    a.path(f'M{x:.2f},{y:.2f} Q{mx + nx:.2f},{my + ny:.2f} {ex:.2f},{ey:.2f} Q{mx - nx:.2f},{my - ny:.2f} {x:.2f},{y:.2f} Z', col, ink(col), 0.5)
    a.line([(x, y), (ex, ey)], shade(col, 0.75), 0.35)


def apple(a, col='#e2463f'):
    a.shadow(6.5, 2.2)
    d = 'M0,-9.6 C-3,-11.4 -7.6,-10 -7.4,-5 C-7.2,-1 -4,0.6 -2,0 C-1,-0.4 1,-0.4 2,0 C4,0.6 7.2,-1 7.4,-5 C7.6,-10 3,-11.4 0,-9.6 Z'
    a.path(d, glossy(a, 0, -5, 7, 6, col), ink(col))
    a.path('M0,-9.6 Q0.6,-12.4 1.6,-13', 'none', '#6b4a20', 0.9)
    leaf(a, 1.2, -11.6, -20, 4.2)
    a.ellipse(-3.6, -7, 1.2, 1.8, '#ffffff', None, op=0.5)


def pear(a, col='#b8d64a'):
    a.shadow(6, 2.2)
    d = 'M0,-14 C-2,-14 -2.6,-11 -3,-9 C-3.6,-6.6 -7,-5.6 -6.6,-2.6 C-6.2,0.4 -2,0.6 0,0.6 C2,0.6 6.2,0.4 6.6,-2.6 C7,-5.6 3.6,-6.6 3,-9 C2.6,-11 2,-14 0,-14 Z'
    a.path(d, glossy(a, 0, -5, 7, 7, col), ink(col))
    a.path('M0,-14 Q0.4,-16 1.4,-16.6', 'none', '#6b4a20', 0.9)
    leaf(a, 0.6, -15.4, -150, 3.6)
    a.ellipse(-3, -4, 1, 1.8, '#ffffff', None, op=0.45)


def orange(a, col='#f6922a', lemon=False):
    a.shadow(6.5, 2.2)
    if lemon:
        a.path('M-8,-5.4 Q-7,-10.4 0,-10.6 Q7,-10.4 8,-5.4 Q7,-0.4 0,-0.2 Q-7,-0.4 -8,-5.4 Z', glossy(a, 0, -5, 8, 5, col), ink(col))
        a.ellipse(8.4, -5.4, 0.9, 0.7, shade(col, 0.85), ink(col), 0.4)
        a.ellipse(-8.4, -5.4, 0.9, 0.7, shade(col, 0.85), ink(col), 0.4)
    else:
        a.ellipse(0, -6.4, 6.8, 6.4, glossy(a, 0, -6, 7, 7, col), ink(col))
        for (x, y) in ((-3, -8), (2, -9.6), (3.4, -5), (-1, -4), (-4, -4.6), (1, -7)):
            a.ellipse(x, y, 0.3, 0.3, shade(col, 0.8), None)
        leaf(a, 0.4, -12.6, -30, 3.4)
    a.ellipse(-2.8, -8.4, 1.2, 1.6, '#ffffff', None, op=0.5)


def bananas(a, col='#f6d33a'):
    a.shadow(11, 3.4)
    for k, dy in enumerate((0, -2.4, -4.6)):
        d = f'M-9,{-3 + dy} Q-1,{3 + dy} 9,{-4.6 + dy} Q9.6,{-6.4 + dy} 8.2,{-6.2 + dy} Q-1,{-1.4 + dy} -8.2,{-6 + dy} Z'
        a.path(d, a.grad([(0, shade(col, 1.15)), (1, shade(col, 0.85))], 0, 0, 0, 1), ink(col))
        a.ellipse(8.8, -5.4 + dy, 0.6, 0.6, '#5a3a1a', None)
    a.path('M-9.6,-4 L-11,-10 L-8.4,-10.6 L-7.8,-6', '#8fa83a', ink('#8fa83a'), 0.5)
    a.path('M-6,-4.4 Q0,-1.6 6,-6.6', 'none', '#ffffff', 0.6, 0.5)


def grapes(a, col='#9ccf5a'):
    a.shadow(8, 3)
    pts = [(-4, -3), (0, -2.4), (4, -3.4), (-2, -6), (2, -6.4), (-5, -7.4), (5.4, -7.2), (0, -9.6), (-3, -10.8), (3, -11), (0, -13.8)]
    for (x, y) in sorted(pts, key=lambda p: p[1]):
        a.ellipse(x, y, 2.4, 2.4, glossy(a, x, y, 2.4, 2.4, col), ink(col), 0.4)
        a.ellipse(x - 0.8, y - 0.8, 0.6, 0.6, '#ffffff', None, op=0.55)
    a.path('M0,-15.4 Q0.4,-17.4 2,-18', 'none', '#6b4a20', 0.8)
    leaf(a, 1, -16.6, -10, 4, '#7cbf4a')


def pomegranate(a, col='#c42c3a'):
    a.shadow(7, 2.4)
    a.ellipse(0, -6.6, 7, 6.6, glossy(a, 0, -6, 7, 7, col), ink(col))
    a.path('M-2,-12.6 L-2.2,-14.6 L-0.8,-13.6 L0,-15.2 L0.8,-13.6 L2.2,-14.6 L2,-12.6 Z', shade(col, 0.85), ink(col), 0.5)
    a.ellipse(-3, -8.6, 1.4, 2, '#ffffff', None, op=0.4)


def mango(a):
    a.shadow(8, 2.6)
    d = 'M-8,-4 Q-8,-11 0,-11 Q8,-11.4 8.6,-5 Q8.6,0 0,0 Q-8,0.4 -8,-4 Z'
    g = a.grad([(0, '#f6d33a'), (0.6, '#f6922a'), (1, '#e2463f')], 0, 0, 1, 0.6)
    a.path(d, g, ink('#f6922a'))
    leaf(a, 6.6, -10.6, -40, 4, '#4fb257')
    a.ellipse(-3.4, -7.4, 1.6, 1.2, '#ffffff', None, op=0.45)


def dates_bowl(a):
    a.shadow(10, 3.4)
    cx, cy, rx, ry = a.cone_cyl(0, 0, 0, 5, 8.6, 5, '#f4efe6', top='#e9dcc4')
    for (x, y) in ((-4, 0), (0, -1.6), (4, 0), (-2, 1.4), (2.4, 1.6), (0, 0.4)):
        a.ellipse(cx + x, cy + y - 1.4, 2.4, 1.4, '#7a3a1a', '#3a1a08', 0.4, rot=20 if x > 0 else -20)
        a.ellipse(cx + x - 0.6, cy + y - 1.9, 0.8, 0.3, '#c27a4a', None, op=0.7)
    b = P(0, 0, 0)
    a.path(f'M{b[0] - 7:.1f},{b[1] - 3:.1f} Q{b[0]:.1f},{b[1] - 0.6:.1f} {b[0] + 7:.1f},{b[1] - 3:.1f}', 'none', '#2bb3a8', 0.8)


def watermelon(a):
    a.shadow(9, 2.6)
    a.path('M-9,-1 Q0,4 9,-1 L0,-12 Z', '#f05a5a', ink('#f05a5a'))
    a.path('M-9,-1 Q0,4 9,-1 Q0,6 -9,-1 Z', '#3f9a4a', ink('#3f9a4a'))
    a.path('M-8.2,-0.6 Q0,3.4 8.2,-0.6', 'none', '#f4f2d8', 1.0)
    for (x, y) in ((-3, -3), (0, -5.6), (3, -3), (0, -1.6), (-1.6, -8)):
        a.ellipse(x, y, 0.5, 0.8, '#2a2a2a', None)


FRUIT = [lambda a: apple(a), lambda a: apple(a, '#8fd14f'), lambda a: pear(a), lambda a: orange(a), bananas, grapes,
         pomegranate, lambda a: orange(a, '#f6e04a', lemon=True), mango, dates_bowl]
for k, fn in enumerate(FRUIT):
    CAT[f'fruit{k}'] = ('fruit', fn, {4: 18, 5: 14, 9: 15, 6: 10}.get(k, 9))
CAT['fruit10'] = ('fruit', watermelon, 14)


# ================= PLANTS =================

def pot(a, col, r=5, h=8, rim=True):
    cx, cy, rx, ry = a.cone_cyl(0, 0, 0, r * 0.78, r, h, col)
    if rim:
        a.cyl(0, 0, h - 1.6, r + 0.4, 1.8, shade(col, 1.05))
    a.ellipse(cx, cy + 0.3, rx * 0.86, ry * 0.8, '#5a3a22', None)
    return cx, cy


def plant(a, kind, potc):
    a.shadow(7, 2.6)
    cx, cy = pot(a, potc)
    g, g2 = '#4fb257', '#3f9a4a'
    if kind == 'cactus':
        a.path(f'M{cx - 3.6},{cy} Q{cx - 4.2},{cy - 11} {cx},{cy - 11.6} Q{cx + 4.2},{cy - 11} {cx + 3.6},{cy} Z', glossy(a, cx, cy - 6, 4, 6, '#5fb860'), ink('#5fb860'))
        for x in (-1.6, 1.6):
            a.line([(cx + x, cy - 1), (cx + x * 1.1, cy - 10)], '#3f8f3a', 0.4)
        for (x, y) in ((-2.4, -4), (2.2, -6), (-1, -8.6), (1.4, -2.6)):
            a.line([(cx + x - 0.5, cy + y), (cx + x + 0.5, cy + y - 0.6)], '#ffffff', 0.35)
        for k in range(5):
            t = math.radians(k * 72)
            a.ellipse(cx + math.cos(t) * 1.3, cy - 12.2 + math.sin(t) * 1.0, 1.1, 1.1, '#f27aa5', None)
        a.ellipse(cx, cy - 12.2, 0.7, 0.7, '#ffd23f', None)
    elif kind == 'tallcactus':
        a.path(f'M{cx - 2},{cy} L{cx - 2.2},{cy - 16} Q{cx},{cy - 18.4} {cx + 2.2},{cy - 16} L{cx + 2},{cy} Z', glossy(a, cx, cy - 8, 3, 8, '#5fb860'), ink('#5fb860'))
        a.path(f'M{cx + 2},{cy - 7} L{cx + 5},{cy - 7} Q{cx + 6.4},{cy - 7} {cx + 6.4},{cy - 9} L{cx + 6.4},{cy - 12} Q{cx + 5},{cy - 13.6} {cx + 4.4},{cy - 12} L{cx + 4.4},{cy - 9} L{cx + 2},{cy - 9}', '#5fb860', ink('#5fb860'))
        a.path(f'M{cx - 2},{cy - 10} L{cx - 4.4},{cy - 10} L{cx - 4.4},{cy - 13} Q{cx - 5.4},{cy - 14.6} {cx - 6.2},{cy - 13} L{cx - 6.2},{cy - 9.4} Q{cx - 6},{cy - 8} {cx - 4.6},{cy - 8} L{cx - 2},{cy - 8}', '#5fb860', ink('#5fb860'))
    elif kind == 'succulent':
        for ring, (n, ln, col) in enumerate(((8, 6, '#7cc8a0'), (7, 4.4, '#8fd6b0'), (5, 2.6, '#a8e4c4'))):
            for k in range(n):
                t = math.radians(-180 + k * 180 / (n - 1)) if ring == 0 else math.radians(-170 + k * 160 / max(1, n - 1))
                leaf(a, cx, cy - 1 - ring, math.degrees(t), ln, col)
    elif kind == 'aloe':
        for ang, ln in ((-150, 9), (-125, 11), (-100, 12), (-80, 12), (-55, 11), (-30, 9)):
            t = math.radians(ang)
            ex, ey = cx + math.cos(t) * ln, cy + math.sin(t) * ln
            a.path(f'M{cx - 1},{cy} Q{cx + math.cos(t) * ln * 0.5 - 1.6},{cy + math.sin(t) * ln * 0.5} {ex},{ey} Q{cx + math.cos(t) * ln * 0.5 + 1.6},{cy + math.sin(t) * ln * 0.5} {cx + 1},{cy} Z', '#6cbf8a', ink('#6cbf8a'), 0.5)
    elif kind == 'snake':
        for x, h, lean in ((-2.4, 14, -1.4), (0, 17, 0.4), (2.4, 12.6, 1.6), (-0.6, 10, -2)):
            a.path(f'M{cx + x - 1.4},{cy} Q{cx + x + lean - 1.8},{cy - h * 0.6} {cx + x + lean},{cy - h} Q{cx + x + lean + 1.8},{cy - h * 0.6} {cx + x + 1.4},{cy} Z', '#3f8f4a', ink('#3f8f4a'), 0.5)
            a.path(f'M{cx + x + lean * 0.5 - 0.6},{cy - h * 0.3} L{cx + x + lean * 0.7 + 0.6},{cy - h * 0.6}', 'none', '#f2e27a', 0.5)
    elif kind == 'monstera':
        for ang, ln in ((-140, 9), (-100, 11), (-60, 9.6), (-120, 7), (-75, 7)):
            t = math.radians(ang)
            ex, ey = cx + math.cos(t) * ln, cy + math.sin(t) * ln
            a.line([(cx, cy), (ex, ey)], '#3f8f3a', 0.6)
            a.ellipse(ex, ey, 4.2, 3.2, '#3f9a4a', ink('#3f9a4a'), 0.5, rot=ang + 90)
            a.line([(ex - math.cos(t + 1.57) * 3, ey - math.sin(t + 1.57) * 3), (ex + math.cos(t + 1.57) * 3, ey + math.sin(t + 1.57) * 3)], '#2f7a3a', 0.3)
    elif kind == 'tulips':
        for x, h, col in ((-2.6, 11, '#e94e6b'), (0.4, 13, '#f6c33a'), (3, 10.4, '#f27aa5')):
            a.line([(cx + x * 0.4, cy), (cx + x, cy - h)], '#3f8f3a', 0.7)
            a.path(f'M{cx + x - 1.8},{cy - h} Q{cx + x - 2},{cy - h - 3.6} {cx + x - 0.8},{cy - h - 2.4} L{cx + x},{cy - h - 3.6} L{cx + x + 0.8},{cy - h - 2.4} Q{cx + x + 2},{cy - h - 3.6} {cx + x + 1.8},{cy - h} Q{cx + x},{cy - h + 1.4} {cx + x - 1.8},{cy - h} Z', col, ink(col), 0.4)
        leaf(a, cx - 1, cy, -120, 6, g)
        leaf(a, cx + 1, cy, -60, 6, g)
    elif kind == 'lily':
        for ang in (-160, -130, -50, -20, -100, -75):
            leaf(a, cx, cy, ang, 8, g2 if ang % 20 else g)
        for x, h in ((-1.6, 12), (1.8, 13.6)):
            a.line([(cx, cy), (cx + x, cy - h)], '#3f8f3a', 0.5)
            a.path(f'M{cx + x},{cy - h + 1} Q{cx + x - 2.6},{cy - h - 2} {cx + x},{cy - h - 4.6} Q{cx + x + 2.6},{cy - h - 2} {cx + x},{cy - h + 1} Z', '#ffffff', '#b8b8a8', 0.4)
            a.line([(cx + x, cy - h), (cx + x + 0.3, cy - h - 2.4)], '#f2d23a', 0.7)
    elif kind == 'bonsai':
        a.path(f'M{cx},{cy} Q{cx - 1.6},{cy - 4} {cx + 1},{cy - 6.4} Q{cx + 3},{cy - 8} {cx + 1.4},{cy - 10}', 'none', '#6b4a20', 1.4)
        for (x, y, r) in ((-3.6, -10, 3.4), (2.6, -11.6, 3.6), (-0.6, -13.4, 3.2), (4.6, -8.6, 2.4)):
            a.ellipse(cx + x, cy + y, r, r * 0.7, glossy(a, 0, 0, 1, 1, '#4fa84a'), ink('#4fa84a'), 0.5)
    else:  # round bush (basil / mint)
        for (x, y, r) in ((-3, -5, 3.4), (3, -5, 3.4), (0, -8, 3.8), (-1.6, -3.4, 3), (1.8, -3.2, 3)):
            a.ellipse(cx + x, cy + y, r, r * 0.86, glossy(a, 0, 0, 1, 1, '#5cbf5a'), ink('#5cbf5a'), 0.5)
        for (x, y) in ((-2, -8), (2, -6), (-3.6, -4.6), (0.6, -3.4)):
            a.line([(cx + x - 0.8, cy + y + 0.4), (cx + x + 0.8, cy + y - 0.4)], '#3f8f3a', 0.4)


many('plant', 'plant', [('cactus', '#e98a5a'), ('tallcactus', '#f4efe6'), ('succulent', '#7fb6d6'), ('aloe', '#f6c33a'),
                        ('snake', '#2a2b31'), ('monstera', '#d9774b'), ('tulips', '#f7c6da'), ('lily', '#f27aa5'),
                        ('bonsai', '#2bb3a8'), ('bush', '#c98b5a')], plant, {1: 20, 4: 20, 6: 18, 7: 18})


# ================= CANDLES =================

def twisted(a, col='#f27aa5'):
    a.shadow(5, 2)
    a.cyl(0, 0, 0, 3.6, 2, '#d9a43a')
    b = P(0, 0, 2)
    pts = []
    for k in range(9):
        y = b[1] - k * 2
        pts.append((b[0] + (1.6 if k % 2 else -1.6) * 0.5, y))
    a.path(f'M{b[0] - 1.8},{b[1]} ' + ' '.join(f'Q{b[0] + (2.6 if k % 2 else -2.6)},{b[1] - k * 2 - 1} {b[0] - 1.8},{b[1] - k * 2 - 2}' for k in range(8)) +
           f' L{b[0] + 1.8},{b[1] - 16} ' + ' '.join(f'Q{b[0] + (2.6 if k % 2 else -2.6) * -1},{b[1] - 16 + k * 2 + 1} {b[0] + 1.8},{b[1] - 16 + k * 2 + 2}' for k in range(8)) + ' Z',
           a.grad([(0, shade(col, 1.2)), (1, shade(col, 0.85))]), ink(col))
    a.line([(b[0], b[1] - 16), (b[0], b[1] - 18)], '#2a1a10', 0.6)


def candle_holder(a, col='#f7f3ea'):
    a.shadow(6, 2.4)
    a.cyl(0, 0, 0, 5, 1.4, '#d9a43a')
    a.cyl(0, 0, 1.4, 1.2, 4, '#d9a43a')
    a.cyl(0, 0, 5.4, 3, 1, '#d9a43a')
    candle(a, col, 2.2, 11) if False else None
    cx, cy, rx, ry = a.cyl(0, 0, 6.4, 2, 11, col)
    a.line([(cx, cy), (cx, cy - 2)], '#2a1a10', 0.7)
    a.path(f'M{cx:.1f},{cy - 7:.1f} q2,3 0,5 q-2,-2 0,-5 Z', '#ffcf3f', '#e8862a', 0.5)


CANDLES = [lambda a: candle(a, '#f7f3ea', 4.6, 14), lambda a: candle(a, '#f6c1d6', 5, 9, jar='#c9e6f0'), lambda a: candle(a, '#fbf6e9', 4, 2.5),
           lambda a: candle(a, '#c7a6ee', 5.5, 8, jar='#7a4ad6'), lambda a: candle(a, '#bfe3c8', 4, 11), lambda a: candle(a, '#f6c33a', 5, 8, jar='#e8a64a'),
           twisted, lambda a: twisted(a, '#7fb6d6'), candle_holder, lambda a: candle(a, '#f27aa5', 3.6, 16)]
for k, fn in enumerate(CANDLES):
    CAT[f'candle{k}'] = ('candle', fn, {2: 7, 6: 15, 7: 15, 8: 15, 9: 15}.get(k))
CAT['candle10'] = ('candle', lambda a: __import__('items').REGISTRY['candle_lantern'][1](a), 20)


# ================= ARABIC COFFEE AND TEA =================

def dallah(a, col='#d9a43a'):
    a.shadow(9, 3.4)
    a.cone_cyl(0, 0, 0, 5.2, 4.2, 2, shade(col, 0.9))
    cx, cy, rx, ry = a.cone_cyl(0, 0, 2, 4.2, 2.2, 8, col)
    a.cone_cyl(0, 0, 10, 2.2, 3.6, 3, col)
    a.cone_cyl(0, 0, 13, 3.6, 2.4, 2.4, shade(col, 1.08))
    a.cone_cyl(0, 0, 15.4, 2.4, 0.4, 4, col)
    t = P(0, 0, 19.4)
    a.ellipse(t[0], t[1] - 0.6, 0.8, 0.8, col, ink(col), 0.4)
    b = P(0, 0, 6)
    # the crescent spout and the handle
    a.path(f'M{b[0] + 3.4},{b[1] - 1} Q{b[0] + 6},{b[1] - 6} {b[0] + 9.6},{b[1] - 10.4} L{b[0] + 10.4},{b[1] - 9.4} Q{b[0] + 7},{b[1] - 4} {b[0] + 3.6},{b[1] + 1.6} Z', col, ink(col), 0.5)
    a.path(f'M{b[0] - 3.4},{b[1] - 6} Q{b[0] - 9},{b[1] - 5} {b[0] - 3.6},{b[1] + 2}', 'none', ink(col), 1.6)
    a.path(f'M{b[0] - 3.4},{b[1] - 6} Q{b[0] - 9},{b[1] - 5} {b[0] - 3.6},{b[1] + 2}', 'none', col, 0.9)
    a.path(f'M{b[0] - 2.4},{b[1] - 1} Q{b[0] - 2.4},{b[1] - 5} {b[0] - 1.4},{b[1] - 6}', 'none', '#ffffff', 0.6, 0.6)


def finjan(a, col='#ffffff', band='#d9a43a', pair=False):
    a.shadow(5 if not pair else 9, 2)
    for k, x in enumerate((-3.4, 3.4) if pair else (0,)):
        cx, cy, rx, ry = a.cone_cyl(x, -x, 0, 2.2, 3.2, 4, col)
        a.ellipse(cx, cy + 0.2, rx * 0.8, ry * 0.7, '#c9a061', None)
        b = P(x, -x, 3.2)
        a.path(f'M{b[0] - rx * 0.96},{b[1]} A{rx},{ry} 0 0 0 {b[0] + rx * 0.96},{b[1]}', 'none', band, 0.7)


def istikana(a, tea='#b8322f', saucer='#ffffff', rim='#d9a43a'):
    a.shadow(7, 2.6)
    a.cyl(0, 0, 0, 5.4, 0.8, saucer)
    b = P(0, 0, 0.8)
    a.ellipse(b[0], b[1], 3, 1.4, shade(saucer, 0.9), None)
    # a waisted tea glass
    w = [(2.2, 0), (1.6, 3), (2.4, 6.6)]
    g = a.grad([(0, shade(tea, 1.2)), (1, shade(tea, 0.8))])
    p0 = P(0, 0, 0.8)
    pts = [(p0[0] - 2.6, p0[1]), (p0[0] - 1.9, p0[1] - 3), (p0[0] - 2.8, p0[1] - 6.4), (p0[0] + 2.8, p0[1] - 6.4), (p0[0] + 1.9, p0[1] - 3), (p0[0] + 2.6, p0[1])]
    a.poly(pts, g, ink(tea))
    a.ellipse(p0[0], p0[1] - 6.4, 2.8, 1.1, shade(tea, 1.3), ink(tea), 0.4)
    a.line([(p0[0] - 2.8, p0[1] - 6.4), (p0[0] + 2.8, p0[1] - 6.4)], rim, 0.6)
    a.line([(p0[0] - 1.6, p0[1] - 1), (p0[0] - 1.8, p0[1] - 5)], '#ffffff', 0.5, 0.6)
    a.path(f'M{p0[0] + 1},{p0[1] - 6.6} L{p0[0] + 3},{p0[1] - 11}', 'none', '#c0c4cc', 0.6)


def teapot(a, col='#7fb6d6'):
    a.shadow(9, 3.2)
    a.ellipse(0, -6, 6.6, 5.8, glossy(a, 0, -6, 6, 6, col), ink(col))
    a.ellipse(0, -11.2, 3.2, 1.2, shade(col, 1.08), ink(col), 0.5)
    a.ellipse(0, -12.6, 1, 1, shade(col, 0.9), ink(col), 0.4)
    a.path('M5.6,-6 Q9,-7 10,-11 L11,-10.6 Q10,-5 6,-3.4 Z', col, ink(col), 0.5)
    a.path('M-6,-9 Q-10.6,-7 -6,-3', 'none', ink(col), 1.6)
    a.path('M-6,-9 Q-10.6,-7 -6,-3', 'none', col, 0.9)
    for k in range(5):
        t = math.radians(k * 72)
        a.ellipse(-1 + math.cos(t) * 1.4, -6 + math.sin(t) * 1.4, 1, 1, '#ffffff', None)
    a.ellipse(-1, -6, 0.7, 0.7, '#f6c33a', None)


def thermos(a, col='#c8322f', cap_col='#d9a43a'):
    a.shadow(6, 2.4)
    a.cyl(0, 0, 0, 3.6, 15, col)
    a.cyl(0, 0, 15, 2.6, 2, cap_col)
    a.cyl(0, 0, 17, 1.4, 2.4, cap_col)
    b = P(0, 0, 0)
    for z in (3, 12):
        a.path(f'M{b[0] - 4.4},{b[1] - z} A4.4,1.8 0 0 0 {b[0] + 4.4},{b[1] - z}', 'none', cap_col, 0.8)
    a.path(f'M{b[0] + 4.2},{b[1] - 13} Q{b[0] + 7},{b[1] - 8} {b[0] + 4.2},{b[1] - 4}', 'none', ink(cap_col), 1.4)
    a.path(f'M{b[0] + 4.2},{b[1] - 13} Q{b[0] + 7},{b[1] - 8} {b[0] + 4.2},{b[1] - 4}', 'none', cap_col, 0.8)


COFFEE = [dallah, lambda a: dallah(a, '#c0c4cc'), finjan, lambda a: finjan(a, '#ffffff', '#2bb3a8', True), istikana,
          lambda a: istikana(a, '#d98a3a', '#f4efe6', '#c0c4cc'), teapot, lambda a: teapot(a, '#f7c6da'), thermos,
          lambda a: thermos(a, '#2c3e8f', '#c0c4cc')]
for k, fn in enumerate(COFFEE):
    CAT[f'coffee{k}'] = ('coffee', fn, {0: 18, 1: 18, 2: 6, 3: 10, 4: 9, 5: 9, 6: 15, 7: 15, 8: 17, 9: 17}[k])


# ================= SNACKS =================

def chips(a, col, window='#ffd23f'):
    a.shadow(9, 3.6)

    def bag(s):
        body = 'M-8,-13 Q0,-14.4 8,-13 Q10.4,-3 8.6,8 Q0,9.6 -8.6,8 Q-10.4,-3 -8,-13 Z'
        s.path(body, s.grad([(0, shade(col, 1.2)), (0.5, col), (1, shade(col, 0.8))], 0, 0, 1, 0.3), ink(col))
        for y0, y1 in ((-13, -14.6), (8, 9.8)):
            pts = [(-8.4 + k * 1.4, y1 if k % 2 else y0) for k in range(13)]
            s.poly(pts + [(8.4, y0), (-8.4, y0)], shade(col, 0.85), ink(col), 0.4)
        s.ellipse(0, -2, 5, 5, window, ink(window), 0.5)
        s.path('M-3,-2.4 Q0,-5.4 3,-2 Q0,0.6 -3,-2.4 Z', '#f6b03a', ink('#f6b03a'), 0.4)
        s.poly([(-8.8, 3), (8.8, 3), (8.6, 5.4), (-8.6, 5.4)], window, None, op=0.9)
        s.path('M-6,-11 Q-7.4,-3 -6.2,5', 'none', '#ffffff', 1.4, 0.35)
    a.on_top(0, 0, 1.4, bag)


def choc(a, wrap, foil='#8a5a2b'):
    a.shadow(9, 4)
    a.box(-4, -9, 0, 8, 18, 1.6, wrap, top=shade(wrap, 1.1))

    def t(s):
        s.poly([(0, 0), (8, 0), (8, 5), (0, 5)], foil, ink(foil), 0.4)
        s.line([(4, 0), (4, 5)], shade(foil, 0.7), 0.4)
        s.poly([(1.4, 8), (6.6, 8), (6.6, 15), (1.4, 15)], '#ffd23f', None, op=0.9)
        s.ellipse(4, 11.5, 1.6, 1.6, wrap, None)
    a.on_top(-4, -9, 1.6, t)


def juice(a, col, fruit='#ff8a3a'):
    a.shadow(7, 3)
    a.box(-4, -3, 0, 8, 6, 14, col, top='#ffffff')
    a.poly(mapped(L(-4, 3, 14), [(1.4, 4), (6.6, 4), (6.6, 9.6), (1.4, 9.6)]), '#ffffff', None, op=0.85)
    c = L(-4, 3, 14)(4, 6.8)
    a.ellipse(c[0], c[1], 1.8, 1.8, fruit, ink(fruit), 0.4)
    p = P(2, -1, 14)
    a.line([p, (p[0] + 2, p[1] - 7)], '#ffffff', 1.2)
    a.line([p, (p[0] + 2, p[1] - 7)], '#e94e6b', 0.5, 0.8)


def can(a, col, band='#ffffff'):
    a.shadow(6, 2.4)
    cx, cy, rx, ry = a.cyl(0, 0, 0, 3.4, 12, col, top='#c9ccd4')
    a.ellipse(cx + 0.6, cy, 1.2, 0.6, '#8a8f99', None)
    b = P(0, 0, 0)
    a.path(f'M{b[0] - rx},{b[1] - 7} q{rx},2.4 {2 * rx},-0.8', 'none', band, 1.1, 0.9)


def popcorn(a):
    a.shadow(8, 3)
    cx, cy, rx, ry = a.cone_cyl(0, 0, 0, 4, 5.6, 12, '#ffffff', top='#fff2c2')
    b = P(0, 0, 0)
    for k in range(4):
        x0 = b[0] - 4.8 + k * 2.9
        a.poly([(x0, b[1] - 11), (x0 + 1.4, b[1] - 11), (x0 + 1.1, b[1]), (x0 + 0.3, b[1])], '#e94e3b', None, op=0.95)
    for (dx, dy) in ((-3, -1.6), (0, -2.8), (3, -1.6), (-1.6, -0.4), (2, -0.4), (0, -4.8)):
        a.ellipse(cx + dx, cy + dy, 2, 1.8, '#fff6d8', '#d9b46a', 0.5)


def cookies(a, col='#2c6fd0'):
    a.shadow(10, 4)
    a.box(-8, -5, 0, 16, 10, 5, col)

    def t(s):
        for (x, y) in ((4, 5), (9, 4), (13, 6)):
            s.ellipse(x, y, 2.6, 2.6, '#d9a061', ink('#d9a061'), 0.4)
            for (u, v) in ((-0.8, -0.6), (0.9, 0.4), (-0.2, 1.1)):
                s.ellipse(x + u, y + v, 0.45, 0.45, '#5a3a1a', None)
    a.on_top(-8, -5, 5, t)


SNACKS = [lambda a: chips(a, '#e8483a'), lambda a: chips(a, '#3a7fe0', '#f6f2e6'), lambda a: choc(a, '#6b3a8a'), lambda a: choc(a, '#c8322f', '#c0c4cc'),
          lambda a: juice(a, '#58c27d'), lambda a: juice(a, '#f6c33a', '#e94e4e'), lambda a: can(a, '#d9403a'), lambda a: can(a, '#2f9a5e', '#ffd23f'),
          popcorn, cookies]
for k, fn in enumerate(SNACKS):
    CAT[f'snack{k}'] = ('snack', fn, {0: 18, 1: 18, 2: 15, 3: 15, 4: 12, 5: 12, 6: 11, 7: 11, 8: 14, 9: 16}[k])


# ================= SHOES AND SLIPPERS =================

def slippers(a, col, kind='fluffy', sole='#f4efe6', accent=None):
    """A pair of house slippers lying side by side, toes pointing along x."""
    a.shadow(15, 6)
    sole_d = 'M-11,-3 Q-12,-6.2 -8,-6.2 L6,-5.6 Q11.6,-5.2 11.6,-2.6 Q11.6,0 6,0.4 L-8,0.8 Q-12,0.6 -11,-3 Z'
    for k, off in enumerate((-6.2, 1.6)):
        def d(s, off=off):
            s.path(sole_d.replace('', ''), shade(sole, 0.75), ink(sole), 0.5)
        a.on_top(0, off, 0, lambda s, off=off: s.path(sole_d, shade(sole, 0.8), ink(sole), 0.5))
        a.on_top(0, off, 1.6, lambda s: s.path(sole_d, s.grad([(0, shade(sole, 1.05)), (1, shade(sole, 0.9))]), ink(sole), 0.5))
        # the upper over the toes
        if kind == 'fluffy':
            def up(s):
                for i in range(7):
                    for j in range(3):
                        x, y = 0 + i * 1.6, -5.4 + j * 2.4
                        s.ellipse(x, y, 1.6, 1.6, col if (i + j) % 2 else shade(col, 1.08), None)
                s.path('M-0.4,-6 Q6,-7.6 11,-2.6 Q6,2.4 -0.4,0.8', 'none', shade(col, 0.8), 0.5)
            a.on_top(0, off, 4.4, up)
        elif kind == 'slide':
            def up(s):
                s.path('M-2,-6.6 L4.6,-6.4 L4.6,1 L-2,1.2 Z', col, ink(col), 0.5)
                s.line([(-1, -6.4), (3.6, -6.2)], '#ffffff', 0.5, 0.6)
                if accent:
                    s.ellipse(1.3, -2.6, 1.6, 1.6, accent, None)
            a.on_top(0, off, 3.6, up)
        else:  # closed house slipper
            def up(s):
                s.path('M-1,-6 Q6,-7 11,-2.6 Q6,1.8 -1,0.6 Q-2,-2.6 -1,-6 Z', s.grad([(0, shade(col, 1.15)), (1, shade(col, 0.85))]), ink(col), 0.5)
                s.path('M-1,-6 Q-2.2,-2.6 -1,0.6', 'none', '#f4efe6', 1.4)
                if accent:
                    s.ellipse(6, -2.6, 1.5, 1.5, accent, ink(accent), 0.3)
            a.on_top(0, off, 4.6, up)


SHOES = [lambda a: sneaker(a, '#f4f2ee', accent='#3a6fd8'), lambda a: sneaker(a, '#e2463f', accent='#ffffff', toe='#f4f2ee'),
         lambda a: sneaker(a, '#33343c', accent='#3fd08a', high=True), lambda a: sneaker(a, '#3c84de', sole='#ffd23f', accent='#ffd23f'),
         lambda a: sneaker(a, '#f27aa5', accent='#ffffff', high=True), lambda a: slippers(a, '#f7a6c4'),
         lambda a: slippers(a, '#ffffff', sole='#f7c6da'), lambda a: slippers(a, '#2a2b31', 'slide', '#3a3b44', '#e94e4e'),
         lambda a: slippers(a, '#3a7fe0', 'slide', '#f4f2ee'), lambda a: slippers(a, '#9b5b34', 'closed', '#5a3a22', '#f6c33a')]
for k, fn in enumerate(SHOES):
    CAT[f'shoe{k}'] = ('shoes', fn, 28 if k < 5 else 26)


# ================= CAPS =================

def lg_circle(c, inner):
    def l(s):
        s.ellipse(-1.4, -7.6, 3.2, 3.2, c, ink(c), 0.4)
        s.path('M-3,-7.6 L-1.4,-9.4 L0.2,-7.6 L-1.4,-5.8 Z', inner, None)
    return l


def lg_seven(c):
    return lambda s: s.path('M-3.4,-10 L0.6,-10 L-1.6,-4.6', 'none', c, 1.3)


def lg_peak(c):
    return lambda s: s.path('M-4,-6 L-1.4,-9.6 L1.2,-6', 'none', c, 1.2)


def lg_dots(c):
    def l(s):
        for k in range(5):
            t = math.radians(k * 72 - 90)
            s.ellipse(-1.6 + math.cos(t) * 2.2, -8 + math.sin(t) * 2.2, 0.7, 0.7, c, None)
    return l


def lg_bolt(c):
    return lambda s: s.path('M-1,-11 L-3.4,-7.4 L-1.4,-7.4 L-2.6,-4.4 L1,-8.4 L-1,-8.4 L0.2,-11 Z', c, ink(c), 0.3)


def lg_palm(c):
    def l(s):
        s.path('M-1.4,-4.6 Q-1.6,-7.4 -1,-9.4', 'none', c, 0.7)
        for ang in (-160, -120, -60, -20):
            t = math.radians(ang)
            s.path(f'M-1,-9.4 q{math.cos(t) * 1.6:.1f},{math.sin(t) * 1.6 - 1:.1f} {math.cos(t) * 3:.1f},{math.sin(t) * 1.4 + 0.8:.1f}', 'none', c, 0.7)
    return l


CAPS = [('#d8332e', None, lg_circle('#ffffff', '#d8332e'), False, None), ('#22336e', '#f4f2ee', lg_seven('#f6c33a'), True, None),
        ('#2a2b31', None, lg_peak('#3fd08a'), False, None), ('#2f9a5e', '#ffd23f', lg_dots('#ffd23f'), True, '#ffd23f'),
        ('#f4f2ee', '#3a7fe0', lg_bolt('#3a7fe0'), False, None), ('#f6c33a', '#2a2b31', lg_peak('#2a2b31'), True, None),
        ('#7fb6d6', None, lg_palm('#ffffff'), False, None), ('#f27aa5', '#ffffff', lg_circle('#ffffff', '#f27aa5'), True, None),
        ('#9b5b34', '#f4efe6', lg_seven('#f4efe6'), False, None), ('#7a4ad6', '#f6c33a', lg_bolt('#f6c33a'), True, '#f6c33a')]
many('cap', 'cap', CAPS, lambda a, col, brim, logo, flip, button: cap(a, col, brim, logo, flip, button))


# ================= GLASSES =================

def glass_case(a, col='#2c4f8f'):
    a.shadow(11, 4.5)
    a.rbox(-8, -3.2, 0, 16, 6.4, 5.6, col, r=3)
    p0, p1 = P(-7.6, 3.2, 3), P(7.6, 3.2, 3)
    a.line([p0, p1], shade(col, 0.6), 0.6)
    c = P(0, 3.2, 3)
    a.ellipse(c[0], c[1], 1.4, 0.8, '#d9a43a', ink('#d9a43a'), 0.4)


GLASSES = [lambda a: glasses(a, '#2b2d36', '#cfeaf5', 'round', tint_op=0.45), lambda a: glasses(a, '#1d1d22', '#2b2d40', 'square', 1.5, tint_op=0.92),
           lambda a: glasses(a, '#3a7fe0', '#bfe3ff', 'cat', 1.3, tint_op=0.5), lambda a: glasses(a, '#d9a43a', '#7a4a20', 'aviator', 0.7, tint_op=0.75),
           lambda a: glasses(a, '#e94e6b', '#ffd1e3', 'round', 1.3, tint_op=0.6), lambda a: glasses(a, '#8a5a2b', '#f6e3c0', 'square', 1.2, tint_op=0.4),
           lambda a: glasses(a, '#c0c4cc', '#9fdcf0', 'aviator', 0.7, tint_op=0.7), lambda a: glasses(a, '#2f9a5e', '#d6f5c8', 'cat', 1.2, tint_op=0.5),
           lambda a: glass_case(a), lambda a: glass_case(a, '#c8322f')]
for k, fn in enumerate(GLASSES):
    CAT[f'glass{k}'] = ('glasses', fn, 15 if k < 8 else 16)


# ================= PERFUME AND INCENSE =================

def bottle_square(a, col, cap_col='#26262b', label='#ffffff', w=12, d=8, h=14):
    a.shadow(w * 0.8, 4)
    a.box(-w / 2, -d / 2, 0, w, d, h, col, top=shade(col, 1.25))
    a.poly(mapped(L(-w / 2, d / 2, h), [(2, 4), (w - 2, 4), (w - 2, 9), (2, 9)]), label, None, op=0.85)
    a.box(-2.5, -2, h, 5, 4, 2, cap_col)
    a.box(-3.5, -3, h + 2, 7, 6, 6, cap_col, top=shade(cap_col, 1.3))


def bottle_round(a, col, cap_col='#d9b24a'):
    a.shadow(9, 3.5)
    a.sphere(0, -9, 8.5, col)
    a.ellipse(-3, -12, 2.4, 3.6, '#ffffff', None, op=0.5)
    a.cyl(0, 0, 16.5, 2, 3, cap_col)
    a.cyl(0, 0, 19.5, 3, 5, cap_col)


def bottle_tall(a, col, cap_col='#2a2d38'):
    a.shadow(8, 3)
    a.cone_cyl(0, 0, 0, 4.8, 3.6, 22, col)
    a.line([P(-2, 2, 4), P(-2, 2, 18)], '#ffffff', 1.4, 0.55)
    a.cyl(0, 0, 22, 1.8, 2.5, '#c0c4cc')
    a.cyl(0, 0, 24.5, 2.8, 6, cap_col)


def oud_bottle(a, col='#5a2340', gold='#c9a13b'):
    a.shadow(9, 3.5)
    a.box(-5, -5, 0, 10, 10, 16, col, top=shade(col, 1.3))
    a.box(-5, -5, 16, 10, 10, 1.5, gold)
    a.cyl(0, 0, 17.5, 2.4, 3, gold)
    a.cyl(0, 0, 20.5, 3.8, 7, shade(col, 0.5), top=gold)
    a.poly(mapped(L(-5, 5, 13), [(2.5, 0), (7.5, 0), (7.5, 6), (2.5, 6)]), gold, None, op=0.9)


def mabkhara(a, wood='#7b3f22', metal='#d4a24a'):
    a.shadow(10, 4)
    a.box(-6, -6, 0, 12, 12, 3, wood)
    a.cone_cyl(0, 0, 3, 4, 6.5, 9, shade(wood, 1.4))
    a.cyl(0, 0, 12, 6.5, 2, metal, top='#3a2a20')
    cx, cy = P(0, 0, 14)
    for dx in (-1.5, 1.5):
        a.path(f'M{cx + dx:.1f},{cy - 1:.1f} q-3,-5 0,-9 q3,-4 0,-8', 'none', '#c9c4d6', 1.3, 0.75)
    for z in (6, 9):
        p = P(0, 6.5, z)
        a.ellipse(p[0], p[1], 1, 1, metal, None)


def oud_box(a, col='#7b3f22', gold='#d9a43a'):
    a.shadow(11, 4.4)
    a.box(-8, -6, 0, 16, 12, 6, col)
    a.box(-8.4, -6.4, 6, 16.8, 12.8, 2.4, shade(col, 1.1))

    def t(s):
        pts = []
        for k in range(16):
            r = 4.4 if k % 2 == 0 else 3
            q = math.radians(k * 22.5)
            pts.append((8.4 + r * math.cos(q), 6.4 + r * math.sin(q)))
        s.poly(pts, 'none', gold, 0.6)
        s.poly([(1, 1), (15.8, 1), (15.8, 11.8), (1, 11.8)], 'none', gold, 0.5)
    a.on_top(-8.4, -6.4, 8.4, t)


PERFUMES = [lambda a: oud_bottle(a), lambda a: oud_bottle(a, '#1f3f6b'), lambda a: bottle_round(a, '#f2a7c3'), lambda a: bottle_round(a, '#9fdcc4', '#c0c4cc'),
            lambda a: bottle_tall(a, '#8fd3e8'), lambda a: bottle_tall(a, '#f6c33a', '#7a3a1a'), lambda a: bottle_square(a, '#e8b04a'),
            lambda a: bottle_square(a, '#2a2b31', '#d9a43a', '#d9a43a', 10, 7, 16), mabkhara, oud_box]
for k, fn in enumerate(PERFUMES):
    CAT[f'perf{k}'] = ('perfume', fn, {8: 16, 9: 17}.get(k, 13))


# ================= BALLS =================

def football(a):
    cx, cy = ball_base(a, 10, '#f7f7f2')
    pent = lambda x, y, s: [(x + s * math.cos(math.radians(-90 + k * 72)), y + s * math.sin(math.radians(-90 + k * 72))) for k in range(5)]
    a.poly(pent(cx + 1, cy - 1, 3.6), '#26262b', None)
    for ang in (-90, -18, 54, 126, 198):
        t = math.radians(ang)
        x, y = cx + 1 + math.cos(t) * 8.4, cy - 1 + math.sin(t) * 8.4
        if (x - cx) ** 2 + (y - cy) ** 2 < 85:
            a.poly(pent(x, y, 2.6), '#26262b', None, op=0.95)
        a.line([(cx + 1 + math.cos(t) * 3.6, cy - 1 + math.sin(t) * 3.6), (cx + 1 + math.cos(t) * 6.2, cy - 1 + math.sin(t) * 6.2)], '#6b6b70', 0.8)
    a.ellipse(cx, cy, 10, 10, 'none', ink('#f7f7f2'), 1.3)


def basketball(a):
    cx, cy = ball_base(a, 10.5, '#ef7d2d')
    k = '#5a2a10'
    a.line([(cx - 10.5, cy), (cx + 10.5, cy)], k, 1.0)
    a.line([(cx, cy - 10.5), (cx, cy + 10.5)], k, 1.0)
    a.path(f'M{cx - 7.5:.1f},{cy - 7.5:.1f} q5,7.5 0,15', 'none', k, 1.0)
    a.path(f'M{cx + 7.5:.1f},{cy - 7.5:.1f} q-5,7.5 0,15', 'none', k, 1.0)


def beachball(a, cols=('#e94e4e', '#ffffff', '#3a7fe0', '#ffffff', '#f6c33a', '#ffffff')):
    r = 10
    a.shadow(r * 0.95, r * 0.3, op=0.18)
    circle = f'M{-r},{-r} A{r},{r} 0 1 0 {r},{-r} A{r},{r} 0 1 0 {-r},{-r} Z'
    a.ellipse(0, -r, r, r, '#ffffff', None)
    a.clip_open(circle)
    for k, c in enumerate(cols):
        t0, t1 = math.radians(k * 60), math.radians(k * 60 + 60)
        a.path(f'M-2,{-r - 4} L{math.cos(t0) * 30 - 2},{-r - 4 + math.sin(t0) * 30} L{math.cos(t1) * 30 - 2},{-r - 4 + math.sin(t1) * 30} Z', c, None)
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#ffffff" stop-opacity="0.55"/>'
                  f'<stop offset="0.6" stop-color="#ffffff" stop-opacity="0"/><stop offset="1" stop-color="#3a2a1a" stop-opacity="0.3"/></radialGradient>')
    a.ellipse(0, -r, r, r, f'url(#{gid})', None)
    a.clip_close()
    a.ellipse(-2, -r - 4, 1.6, 1.2, '#ffffff', ink('#ffffff'), 0.3)
    a.ellipse(0, -r, r, r, 'none', '#6a5a50')


def plain_ball(col, deco=None, r=9):
    def f(a):
        cx, cy = ball_base(a, r, col)
        if deco:
            deco(a, cx, cy, r)
        a.ellipse(cx, cy, r, r, 'none', ink(col), 1.2)
    return f


def stars_deco(a, cx, cy, r):
    for (x, y) in ((-3, -3), (3, 1), (-2, 4), (4, -5)):
        pts = [(cx + x + 2 * math.cos(math.radians(-90 + q * 36)) * (1 if q % 2 == 0 else 0.45),
                cy + y + 2 * math.sin(math.radians(-90 + q * 36)) * (1 if q % 2 == 0 else 0.45)) for q in range(10)]
        a.poly(pts, '#ffffff', None)


def baseball_deco(a, cx, cy, r):
    a.path(f'M{cx - 5},{cy - 7} Q{cx - 1},{cy} {cx - 5},{cy + 7}', 'none', '#e94e4e', 0.6, 1, 'stroke-dasharray="0.8 0.6"')
    a.path(f'M{cx + 5},{cy - 7} Q{cx + 1},{cy} {cx + 5},{cy + 7}', 'none', '#e94e4e', 0.6, 1, 'stroke-dasharray="0.8 0.6"')


def tennis_deco(a, cx, cy, r):
    a.path(f'M{cx - r + 0.6},{cy - 2} q{r},5 {2 * r - 1.2},-1.6', 'none', '#ffffff', 0.9)
    a.path(f'M{cx - r + 1.6},{cy + 4} q{r - 1},-4.6 {2 * r - 2.8},0.6', 'none', '#ffffff', 0.9)


def green_deco(a, cx, cy, r):
    for ang in range(0, 360, 60):
        t = math.radians(ang)
        a.poly([(cx + math.cos(t) * r * 0.5, cy + math.sin(t) * r * 0.5), (cx + math.cos(t + 0.5) * r * 0.92, cy + math.sin(t + 0.5) * r * 0.92),
                (cx + math.cos(t - 0.5) * r * 0.92, cy + math.sin(t - 0.5) * r * 0.92)], '#ffffff', None, op=0.85)


def volleyball(a):
    from items_soft import REGISTRY_SOFT_VOLLEY
    REGISTRY_SOFT_VOLLEY(a)


BALLS = [football, basketball, beachball, lambda a: beachball(a, ('#58c27d', '#ffffff', '#f27aa5', '#ffffff', '#7a4ad6', '#ffffff')),
         plain_ball('#d8f04a', tennis_deco, 5), plain_ball('#1f9d55', green_deco), plain_ball('#f7f7f2', baseball_deco, 6),
         plain_ball('#e94e4e', stars_deco, 8), plain_ball('#3a7fe0', stars_deco, 8)]
for k, fn in enumerate(BALLS):
    CAT[f'ball{k}'] = ('ball', fn, {4: 8, 6: 9, 7: 16, 8: 16}.get(k, 21))
CAT['ball9'] = ('ball', lambda a: __import__('items').REGISTRY['ball_volley'][1](a), 21)


# ================= TOYS (soft toys) =================

def duck(a, col='#f6d33a'):
    a.shadow(10, 3.6)
    a.ellipse(0, -7, 9, 7, glossy(a, 0, 0, 1, 1, col), ink(col))
    a.ellipse(-3, -16, 5.4, 5.4, glossy(a, 0, 0, 1, 1, col), ink(col))
    a.path('M-7.6,-15.6 L-11.6,-14.6 L-7.6,-13.2 Z', '#f08a3c', ink('#f08a3c'), 0.4)
    a.ellipse(-4.6, -17.4, 0.8, 1, '#2a1a10', None)
    a.ellipse(-2, -14, 1.4, 0.9, '#f7a6b4', None, op=0.7)
    a.path('M2,-8 Q6,-12 9,-7', 'none', shade(col, 0.8), 0.7)
    a.path('M-1.4,-21 Q-2,-23.4 -0.6,-23.6', 'none', ink(col), 0.8)


def dino(a, col='#8fd14f', spikes='#f08a3c'):
    a.shadow(13, 3.6)
    for (x, y) in ((-7, -8.4), (-3, -9.6), (1, -9.4), (5, -8)):
        a.path(f'M{x - 1.6},{y + 1} L{x},{y - 2.4} L{x + 1.6},{y + 1} Z', spikes, ink(spikes), 0.4)
    a.path('M-12,-3 Q-12,-10 -4,-9.6 Q6,-10 9,-4 L14,-3 Q11,-0.4 6,0 L-9,0 Q-12,0 -12,-3 Z', glossy(a, 0, 0, 1, 1, col), ink(col))
    for x in (-8, -3, 2, 6):
        a.ellipse(x, -0.4, 1.8, 1.2, shade(col, 0.85), ink(col), 0.4)
    a.ellipse(-9, -6, 0.8, 0.9, '#2a1a10', None)
    a.ellipse(-7, -4, 1.3, 0.8, '#f7a6b4', None, op=0.7)
    a.path('M-11,-3.4 Q-10,-2.6 -9,-3.4', 'none', '#2a1a10', 0.4)


def frog(a, col='#3fb89a'):
    a.shadow(10, 3.4)
    a.ellipse(0, -6.4, 8, 6.6, glossy(a, 0, 0, 1, 1, col), ink(col))
    a.ellipse(0, -5.4, 5, 4, shade(col, 1.35), None)
    for x in (-4, 4):
        a.ellipse(x, -13, 3, 3, col, ink(col))
        a.ellipse(x, -13.2, 1.8, 1.8, '#ffffff', None)
        a.ellipse(x + 0.3, -13, 0.9, 0.9, '#2a1a10', None)
    a.path('M-3,-9.4 Q0,-7.4 3,-9.4', 'none', '#2a1a10', 0.5)
    for x in (-5, 5):
        a.ellipse(x * 1.1, -0.8, 2.4, 1.4, shade(col, 0.9), ink(col), 0.4)
        a.ellipse(x * 0.95, -10, 1.2, 0.7, '#f7a6b4', None, op=0.8)


def cat(a, col='#9aa3ad'):
    a.shadow(10, 3.4)
    a.ellipse(0, -6, 7.4, 6.4, glossy(a, 0, 0, 1, 1, col), ink(col))
    a.path('M6,-3 Q11,-4 10,-10', 'none', ink(col), 2.4)
    a.path('M6,-3 Q11,-4 10,-10', 'none', col, 1.5)
    for x in (-4, 4):
        a.path(f'M{x - 2.6},-16 L{x - 1.6},-21 L{x + 1.4},-17 Z', col, ink(col), 0.5)
        a.path(f'M{x - 1.8},-16.6 L{x - 1.4},-19.4 L{x + 0.6},-17 Z', '#f7a6b4', None)
    a.ellipse(0, -14.4, 6, 5, glossy(a, 0, 0, 1, 1, col), ink(col))
    for x in (-2.2, 2.2):
        a.ellipse(x, -15, 0.8, 1.1, '#2a1a10', None)
    a.path('M-0.6,-13.4 L0.6,-13.4 L0,-12.6 Z', '#e94e6b', None)
    for s_ in (-1, 1):
        a.line([(s_ * 1.6, -13), (s_ * 5, -13.6)], '#5a5a60', 0.3)
        a.line([(s_ * 1.6, -12.6), (s_ * 5, -12.2)], '#5a5a60', 0.3)


def camel(a):
    return __import__('items').REGISTRY['teddy_camel'][1](a)


TOYS = [lambda a: teddy(a, '#b9773f', bow='#e94e6b'), lambda a: teddy(a, '#f6a6c4', '#fde6ee', bow='#7a4ad6'),
        lambda a: teddy(a, '#f4f1ea', '#ffffff', ears='bunny'), camel, duck, dino, frog, cat, lambda a: dino(a, '#b894f0', '#f6d33a'),
        lambda a: teddy(a, '#7fb6d6', '#eaf6fb', bow='#f6c33a')]
for k, fn in enumerate(TOYS):
    CAT[f'toy{k}'] = ('toy', fn, {3: 26, 4: 18, 5: 26, 6: 16, 7: 18, 8: 26}.get(k, 24))


# ================= MAKEUP =================

MAKEUP = [lambda a: lipstick(a, '#1d1d22', '#d9203a'), lambda a: lipstick(a, '#f6c1d6', '#ff5a8a', rot_lying=0),
          lambda a: lipstick(a, '#d9b24a', '#b8325a', cap_on=True), lambda a: lipstick(a, '#7a4a3a', '#d98a6a', rot_lying=0),
          lambda a: __import__('items').REGISTRY['lip_gloss'][1](a), lambda a: polish(a, '#d9203a'), lambda a: polish(a, '#b894f0', 'square', '#ffffff'),
          lambda a: polish(a, '#2bb3a8', 'cone'), lambda a: polish(a, '#f2c94c', 'round', '#d9b24a')]
for k, fn in enumerate(MAKEUP):
    CAT[f'makeup{k}'] = ('makeup', fn, 9 if k < 5 else 8)


def compact(a, col='#f7a6c4'):
    a.shadow(6, 2.6)
    a.cyl(0, 0, 0, 4.4, 1.6, col, top=shade(col, 1.15))
    c = P(0, 0, 1.6)
    a.ellipse(c[0], c[1], 2.4, 1.2, '#ffffff', None, op=0.6)


CAT['makeup9'] = ('makeup', compact, 9)


# ================= BAGS =================

BAGS = [('#f07aa5',), ('#2a2b31', 18, 12, 6, 'arc', '#e6e6ea'), ('#c98b5a', 22, 14, 8), ('#8fd8c0', 16, 11, 6, 'arc', '#ffffff'),
        ('#7a4ad6', 20, 12, 7), ('#f6c33a', 18, 13, 7, 'arc', '#2a2b31'), ('#e2463f', 17, 11, 6), ('#3a7fe0', 22, 13, 8, 'arc', '#ffffff'),
        ('#f4efe6', 19, 13, 7, 'arc', '#c98b5a'), ('#3f8f6b', 18, 12, 7)]
many('bag', 'bag', BAGS, lambda a, *v: handbag(a, *v))


# ================= HAIR THINGS =================

def hair_clip(a, col):
    a.shadow(8, 3)
    t = T(0, 0, 2, 0)
    for side in (-1, 1):
        pts = [(-7, side * 0.4), (-4.6, side * 3), (4.6, side * 3), (7, side * 0.4)]
        a.poly(mapped(t, pts), col if side < 0 else shade(col, 0.85))
    for k in range(-2, 3):
        a.line(mapped(T(0, 0, 2.2, 0), [(k * 2.4, -2.4), (k * 2.4, 2.4)]), shade(col, 0.7), 0.7)


def hair_bow(a, col):
    a.shadow(9, 3)
    x, y = P(0, 0, 2)
    for side in (-1, 1):
        a.path(f'M{x:.1f},{y:.1f} C{x + side * 5:.1f},{y - 7:.1f} {x + side * 10:.1f},{y - 5:.1f} {x + side * 9.4:.1f},{y:.1f} '
               f'C{x + side * 10:.1f},{y + 5:.1f} {x + side * 5:.1f},{y + 5.4:.1f} {x:.1f},{y:.1f} Z', col, ink(col), 0.6)
        a.path(f'M{x:.1f},{y:.1f} l{side * 3:.1f},7 l{side * 1.6:.1f},-0.8 Z', shade(col, 0.85), ink(col), 0.5)
    a.ellipse(x, y, 2, 2.4, shade(col, 0.85), ink(col), 0.6)


def headband(a, col, deco=None):
    a.shadow(9, 3.4)
    a.path('M-8,-0.6 Q-8.6,-11 0,-11.4 Q8.6,-11 8,-0.6', 'none', ink(col), 2.8)
    a.path('M-8,-0.6 Q-8.6,-11 0,-11.4 Q8.6,-11 8,-0.6', 'none', col, 2)
    a.path('M-6,-6 Q-5,-9.6 0,-10.2', 'none', '#ffffff', 0.6, 0.5)
    if deco:
        for x in (-2.4, 0, 2.4):
            a.ellipse(x, -11.4 + abs(x) * 0.2, 1.2, 1.2, deco, ink(deco), 0.3)


HAIR = [lambda a: scrunchie(a, '#f49ac1'), lambda a: scrunchie(a, '#e9d3b6'), lambda a: scrunchie(a, '#7fb6d6'), lambda a: scrunchie(a, '#2a2b31'),
        lambda a: hair_clip(a, '#e94e6b'), lambda a: hair_clip(a, '#f6c33a'), lambda a: hair_bow(a, '#7a4ad6'), lambda a: hair_bow(a, '#e94e4e'),
        lambda a: headband(a, '#f27aa5', '#ffffff'), lambda a: headband(a, '#3a7fe0')]
for k, fn in enumerate(HAIR):
    CAT[f'hair{k}'] = ('hair', fn, 10 if k < 4 else 11)


# ================= SCARVES (shemagh, ghutra, sheila) =================

SCARVES = [lambda a: scarf(a, 0, '#ffffff', houndstooth('#d9302f'), '#d9302f', '#d9302f'),
           lambda a: scarf(a, 0, '#ffffff', houndstooth('#26262c'), '#26262c', '#26262c'),
           lambda a: scarf(a, 0, '#ffffff', lambda s, w, h: [s.line([(k, -h), (k + h, h)], '#e9e4da', 0.35) for k in range(-int(w), int(w), 2)], '#e3ddd0', None),
           lambda a: scarf(a, 0, '#ffffff', lambda s, w, h: [s.line([(k, -h), (k + h, h)], '#e9e4da', 0.35) for k in range(-int(w), int(w), 2)], None, None, agal=True),
           lambda a: scarf(a, 0, '#ffffff', houndstooth('#d9302f'), None, '#d9302f', agal=True),
           lambda a: sheila(a, '#25252b', 0, '#c9a13b', '#c9a13b'), lambda a: sheila(a, '#e7a3b3', 0, '#ffffff'),
           lambda a: sheila(a, '#d6c19c', 0, None, '#ffffff'), lambda a: sheila(a, '#2c3e6f', 0, '#8fb3ff', '#8fb3ff'),
           lambda a: sheila(a, '#7a4a5a', 0, '#f6c33a')]
for k, fn in enumerate(SCARVES):
    CAT[f'scarf{k}'] = ('scarf', fn, 32)
