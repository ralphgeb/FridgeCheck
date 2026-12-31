"""New, bigger things: sneakers in pairs, game consoles and handhelds, crumpled towels.

All drawn in 3D lined up with the room (the long side along x), like everything else.
The designs are in the spirit of well-known shoes and consoles, but carry no logos or names.
TH[id] says how thick something is on top (in cm) if other things can be piled on it."""
import math, random
from iso import P, C, shade, ink, rounded_rect, circle_pts, convex_hull
from items import L, T, mapped, extrude, depth_vec
from items_soft import lying, fill_grad, crease, controller

CAT = {}
TH = {}


def pathd(pts, close=True):
    return 'M' + ' L'.join(f'{x:.2f},{y:.2f}' for x, y in pts) + (' Z' if close else '')


def smooth(pts, n=6):
    """Rounds off a polygon's corners (Chaikin), so drawn outlines look soft and hand-made."""
    for _ in range(n // 2):
        out = []
        for i in range(len(pts)):
            p, q = pts[i], pts[(i + 1) % len(pts)]
            out += [(p[0] * 0.75 + q[0] * 0.25, p[1] * 0.75 + q[1] * 0.25), (p[0] * 0.25 + q[0] * 0.75, p[1] * 0.25 + q[1] * 0.75)]
        pts = out
    return pts


# ================= SNEAKERS (always in pairs) =================
# Each shoe is built from thin cross-sections from heel to toe (like slicing bread), drawn back to front,
# so it gets a real rounded toe, a dip at the laces and a padded collar, all at the room's angle.

def interp(pts, u):
    for (u0, v0), (u1, v1) in zip(pts, pts[1:]):
        if u0 <= u <= u1:
            return v0 + (v1 - v0) * (u - u0) / max(1e-6, u1 - u0)
    return pts[0][1] if u < pts[0][0] else pts[-1][1]


HW = [(0, 3.2), (3, 3.9), (8, 4.2), (14, 4.4), (19, 4.9), (23, 4.6), (26, 3.8), (27.8, 2.6), (28.8, 0.9)]
TOP_HIGH = [(0, 15.5), (1, 17.0), (6, 17.4), (9.5, 16.2), (11.2, 17.6), (12.6, 16.6), (15, 12.6), (18, 9.6), (22, 7.4), (25.5, 6.0), (28, 4.4), (28.8, 2.6)]
TOP_LOW = [(0, 8.6), (1, 10.2), (6, 10.6), (9.5, 9.8), (11.2, 11.6), (12.6, 11.0), (15, 9.6), (18, 8.4), (22, 7.0), (25.5, 5.8), (28, 4.2), (28.8, 2.6)]
TOP_SLIP = [(0, 8.0), (1, 9.2), (6, 9.4), (10, 8.6), (14, 8.2), (18, 7.6), (22, 6.8), (25.5, 5.6), (28, 4.2), (28.8, 2.6)]


def shoe_section(u, top, hw, z0=0.0, n=14):
    pts = []
    for i in range(n + 1):
        t = math.pi * i / n
        c, sn = math.cos(t), math.sin(t)
        y = -hw * c * (1 + 0.08 * sn)
        z = z0 + (top - z0) * (sn ** 0.55)
        pts.append((u, y, z))
    return pts


def one_shoe(a, ox, oy, sp):
    top = sp['top']
    us = [i * 0.16 for i in range(0, 181)]
    secs = []
    for u in us:
        hw = interp(HW, u)
        secs.append((u, hw, interp(top, u)))
    pr = lambda x, y, z: P(ox + x, oy + y, z)

    def poly(sec, clampz=None):
        u, hw, tp = sec
        pts = shoe_section(u, tp, hw)
        if clampz is not None:
            pts = [(x, y, min(z, clampz)) for x, y, z in pts]
        return [pr(*p) for p in pts]

    lw = 1.7
    # 1: every slice in the outline colour with a thick edge (only the outer edge will stay visible)
    outline = ink(sp['upper']) if sp['upper'] not in ('#f6f3ee', '#e9e9ec') else '#5a4a40'
    for sec in secs:
        a.poly(poly(sec), outline, outline, lw)
    # 2: the slices themselves, banded in the shoe's colours
    g_cache = {}

    def gfill(c):
        if c not in g_cache:
            g_cache[c] = a.grad([(0, shade(c, 1.16)), (0.5, c), (1, shade(c, 0.84))], 0, 0, 0.3, 1)
        return g_cache[c]
    for sec in secs:
        u = sec[0]
        bands = sp['bands'](u)            # [(z_max, colour), ...] from the top band down
        a.poly(poly(sec), gfill(bands[0][1]), gfill(bands[0][1]), 0.5)
        for zmax, c in bands[1:]:
            a.poly(poly(sec, zmax), gfill(c), gfill(c), 0.5)
    # the side we see: the near half of each slice. Stitching along the side, just above the sole
    sh = sp.get('sole_h', 2.6)
    a.line([pr(u, interp(HW, u) * 1.02, sh + 1.0) for u in us[2:-4]], shade(sp['upper'], 0.7), 0.45, 1, dash='1 0.8')
    a.line([pr(u, interp(HW, u) * 1.04, sh) for u in us[1:-2]], shade(sp['sole'], 0.72), 0.7)
    if sp.get('air'):
        a.poly([pr(2.5, 3.95, 0.6), pr(9, 4.25, 0.6), pr(9, 4.25, sh - 0.5), pr(2.5, 3.95, sh - 0.5)], '#bfe6ff', '#5f9ac6', 0.6)
        a.line([pr(3.4, 4.0, sh - 1.0), pr(8, 4.2, sh - 1.0)], '#ffffff', 0.5, 0.9)
    if sp.get('check'):
        for i in range(13):
            for j in range(3):
                if (i + j) % 2:
                    u0, u1 = 2 + i * 2, 4 + i * 2
                    z0, z1 = sh + 0.4 + j * 1.8, sh + 2.2 + j * 1.8
                    if z1 < interp(top, u1) - 1.2:
                        y0, y1 = interp(HW, u0) * 1.03, interp(HW, u1) * 1.03
                        a.poly([pr(u0, y0, z0), pr(u1, y1, z0), pr(u1, y1, z1), pr(u0, y0, z1)], sp['check'], None)
    # the opening, lined inside
    ring = [(u, 0.62) for u in (1.2, 2.5, 4, 5.5, 7, 8.6, 9.6)]
    pts = [pr(u, interp(HW, u) * f, interp(top, u) - 0.35) for u, f in ring] + [pr(u, -interp(HW, u) * f, interp(top, u) - 0.35) for u, f in ring[::-1]]
    a.poly(smooth(pts, 2), sp.get('lining', '#3a2a22'), ink(sp['upper']), 0.6)
    # the tongue
    tg = [pr(9.4, -1.6, interp(top, 9.4) + 0.6), pr(11.4, -1.4, interp(top, 11.2) + 1.0), pr(11.6, 1.4, interp(top, 11.2) + 1.0), pr(9.6, 1.6, interp(top, 9.4) + 0.6)]
    a.poly(smooth(tg, 2), shade(sp.get('tongue', sp['upper']), 1.05), ink(sp['upper']), 0.6)
    # laces across the top of the foot
    if sp.get('laces'):
        for k in range(6):
            u = 11.6 + k * 1.35
            hw = interp(HW, u) * 0.5
            z = interp(top, u) - 0.15
            a.line([pr(u, -hw, z - 0.25), pr(u + 0.7, hw, z - 0.25)], ink(sp['laces']), 1.5)
            a.line([pr(u, -hw, z - 0.25), pr(u + 0.7, hw, z - 0.25)], sp['laces'], 0.9)
    # a soft shine along the top
    a.line([pr(u, 1.2, interp(top, u) - 0.2) for u in (16, 19, 22, 25)], '#ffffff', 1.0, 0.45)


def sneakers(a, **sp):
    """A pair, one a little ahead of the other, as if just kicked off."""
    a.shadow(26, 10, 3, 2, 0.18)
    one_shoe(a, -12.6, -6.2, sp)
    one_shoe(a, -15.4, 6.0, sp)


def bands(sole, sole_h, upper, toe=None, heel=None, collar=None, swing=None, mid=None):
    def f(u):
        out = []
        if collar and u < 10.5:
            out.append((99, collar))
            out.append((13.2 if u < 9 else 12, upper))
        else:
            out.append((99, upper))
        if swing and 5 < u < 19:
            out.append((sole_h + 2.6 + 3.2 * math.sin(math.pi * (u - 5) / 14), swing))
        if toe and u > 19.5:
            out.append((99 if u > 22.5 else sole_h + 4.2, toe))
        if heel and u < 6.5:
            out.append((sole_h + 6 + 7 * max(0.0, 1 - u / 6.5) ** 0.7, heel))
        if mid:
            out.append((sole_h, mid))
            out.append((sole_h * 0.45, sole))
        else:
            out.append((sole_h, sole))
        # bands are drawn top to bottom, each clamped below its height: keep them in falling order
        head, rest = out[0], out[1:]
        rest.sort(key=lambda b: -b[0])
        return [head] + rest
    return f


SNEAKERS = [
    # white, red and black high-tops (the classic basketball look)
    dict(top=TOP_HIGH, upper='#f6f3ee', sole='#ffffff', laces='#ffffff', bands=bands('#ffffff', 2.8, '#f6f3ee', '#d7263d', '#d7263d', '#22232a', '#22232a', '#e9e2d6')),
    # royal blue and black high-tops
    dict(top=TOP_HIGH, upper='#22232a', sole='#ffffff', laces='#22232a', bands=bands('#ffffff', 2.8, '#22232a', '#2d64d8', '#2d64d8', '#2d64d8', None, '#e9e2d6')),
    # black and red high-tops
    dict(top=TOP_HIGH, upper='#22232a', sole='#d7263d', laces='#22232a', bands=bands('#d7263d', 2.8, '#22232a', '#d7263d', '#d7263d', '#d7263d', None, '#ffffff')),
    # a runner with an air bubble in the heel
    dict(top=TOP_LOW, upper='#e9e9ec', sole='#ffffff', air=True, sole_h=3.6, laces='#ffffff', bands=bands('#ffffff', 3.6, '#e9e9ec', '#c9ccd4', '#e2463f', None, '#e2463f')),
    # black and white low-tops (the "panda" look)
    dict(top=TOP_LOW, upper='#f6f3ee', sole='#ffffff', laces='#ffffff', bands=bands('#ffffff', 2.6, '#f6f3ee', '#22232a', '#22232a', None, '#22232a')),
    # canvas high-tops with a rubber toe
    dict(top=TOP_HIGH, upper='#22232a', sole='#f4efe6', sole_h=3.4, laces='#ffffff', bands=bands('#f4efe6', 3.4, '#22232a', '#f4efe6', None, None, None, '#d7263d')),
    # checkerboard slip-ons
    dict(top=TOP_SLIP, upper='#f6f3ee', sole='#ffffff', check='#22232a', sole_h=3.0, bands=bands('#ffffff', 3.0, '#f6f3ee')),
    # neon runners
    dict(top=TOP_LOW, upper='#b8f03a', sole='#ffffff', air=True, sole_h=3.6, laces='#22232a', bands=bands('#ffffff', 3.6, '#b8f03a', '#22232a', '#22232a', None, '#ffffff')),
]
for k, sp in enumerate(SNEAKERS):
    CAT[f'sneak{k}'] = ('shoes', (lambda sp: lambda a: sneakers(a, **sp))(sp), 34)


# ================= GAME CONSOLES AND HANDHELDS =================

def led(a, pts, col='#5fb8ff'):
    a.line(pts, col, 1.8, 0.35)
    a.line(pts, '#e6f6ff', 0.6)


def console_wings(a):
    """A big white console with a black middle, lying flat."""
    a.shadow(32, 13, 2, 2)
    x, y, w, d = -20, -13, 40, 26
    a.rbox(x, y, 0, w, d, 3.4, '#f4f4f6', r=4)
    a.box(x + 2.5, y + 1.5, 3.4, w - 5, d - 3, 3.6, '#24252b')
    led(a, [P(x + 4, y + d - 1.5, 5.2), P(x + w - 3, y + d - 1.5, 5.2)])
    a.rbox(x, y, 7.0, w, d, 3.4, '#f7f7f9', r=4)

    def top(s):
        s.path(f'M3,4 Q{w / 2},{-2} {w - 3},4', 'none', '#d9dbe2', 1.0)
        s.path(f'M6,{d - 5} Q{w / 2},{d - 9} {w - 6},{d - 5}', 'none', '#ffffff', 1.6, 0.8)
        for i in range(10):
            s.ellipse(w - 8 + (i % 5) * 1.2, 7 + (i // 5) * 1.2, 0.35, 0.35, '#b9bcc6', None)
    a.on_top(x, y, 10.4, top)


def console_slab(a):
    """A black slab console with a groove and a light strip."""
    a.shadow(28, 12, 2, 2)
    x, y, w, d = -16, -14, 32, 28
    a.box(x, y, 0, w, d, 2.2, '#1d1e23')
    a.box(x - 0.6, y - 0.4, 2.2, w + 1.2, d + 0.8, 3.4, '#26272e')

    def top(s):
        s.poly([(0, 0), (w * 0.5, 0), (w * 0.5, d), (0, d)], s.grad([(0, '#3a3c46'), (1, '#24252b')], 0, 0, 1, 1), None)
        s.line([(w * 0.5, 0), (w * 0.5, d)], '#121317', 0.9)
        s.line([(w * 0.5 + 0.8, 1), (w * 0.5 + 0.8, d - 1)], '#5fb8ff', 0.6, 0.9)
        s.path(f'M2,3 L{w * 0.45},3', 'none', '#ffffff', 0.9, 0.25)
    a.on_top(x - 0.6, y - 0.4, 5.6, top)


def console_tower(a):
    """A tall black box standing up, its top a round vent glowing green."""
    a.shadow(15, 9)
    x, y, w = -7.5, -7.5, 15
    a.box(x, y, 0, w, w, 30, '#24252b')

    def top(s):
        s.ellipse(w / 2, w / 2, 6.4, 6.4, '#3fbf5a', None)
        s.ellipse(w / 2, w / 2, 5.6, 5.6, '#141518', None)
        for r in (1.6, 3.0, 4.4):
            for t in range(0, 360, 30 if r > 2 else 60):
                s.ellipse(w / 2 + math.cos(math.radians(t)) * r, w / 2 + math.sin(math.radians(t)) * r, 0.45, 0.45, '#2b2d33', None)
    a.on_top(x, y, 30, top)
    fx = lambda u, v: P(x + u, y + w, 30 - v)
    a.ellipse(*fx(3, 3), 0.8, 0.8, '#ffffff', None)
    a.line([fx(4, 26), fx(11, 26)], '#3a3c46', 0.8)


def console_small(a):
    """A small white box console with a black round vent."""
    a.shadow(22, 9)
    x, y, w, d = -14, -7.5, 28, 15
    a.rbox(x, y, 0, w, d, 6.5, '#f4f4f6', r=2)

    def top(s):
        s.ellipse(w * 0.72, d / 2, 5.4, 5.4, '#1d1e23', None)
        for i in range(-2, 3):
            for j in range(-2, 3):
                if i * i + j * j <= 5:
                    s.ellipse(w * 0.72 + i * 1.8, d / 2 + j * 1.8, 0.45, 0.45, '#3a3c46', None)
    a.on_top(x, y, 6.5, top)


def handheld(a, col='#c9c7c0', screen='#9cb83a', btn='#9a2257', dark='#5b5d66'):
    """A chunky handheld lying on its back: screen up top, a cross pad and two round buttons."""
    a.shadow(11, 8)
    x, y, w, d = -5.2, -8.4, 10.4, 16.8
    a.rbox(x, y, 0, w, d, 3.2, col, r=1.2)

    def top(s):
        s.path(pathd(smooth([(1.1, 1.2), (w - 1.1, 1.2), (w - 1.1, 7.6), (w - 2.4, 8.8), (1.1, 8.8)], 2)), dark, ink(dark), 0.5)
        s.poly([(2.6, 2.4), (w - 2.6, 2.4), (w - 2.6, 7.4), (2.6, 7.4)], s.grad([(0, shade(screen, 1.1)), (1, shade(screen, 0.85))], 0, 0, 1, 1), None)
        s.line([(3.2, 3.2), (5, 3.2)], '#ffffff', 0.4, 0.5)
        s.ellipse(1.8, 4.4, 0.35, 0.35, '#e94e4e', None)
        # cross pad
        s.path('M2.2,11 L3.2,11 L3.2,10 L4.2,10 L4.2,11 L5.2,11 L5.2,12 L4.2,12 L4.2,13 L3.2,13 L3.2,12 L2.2,12 Z', '#2a2b31', None)
        for bx, by in ((8.2, 10.6), (6.6, 11.6)):
            s.ellipse(bx, by, 0.9, 0.9, btn, ink(btn), 0.3)
            s.ellipse(bx - 0.25, by - 0.3, 0.3, 0.25, '#ffffff', None, op=0.6)
        for i in range(2):
            s.line([(3.6 + i * 2, 14.6), (4.8 + i * 2, 14.2)], '#7d7f88', 0.6)
        for i in range(4):
            s.line([(7 + i * 0.8, 15.8), (8.2 + i * 0.8, 14.4)], shade(col, 0.75), 0.4)
    a.on_top(x, y, 3.2, top)


def switchy(a):
    """A tablet console with a blue and a red grip at its ends."""
    a.shadow(20, 7)
    a.rbox(-11, -5, 0, 22, 10, 1.4, '#2b2d33', r=1)
    a.rbox(-14.6, -5, 0, 3.8, 10, 1.6, '#16b8e6', r=1.6)
    a.rbox(10.8, -5, 0, 3.8, 10, 1.6, '#ff5b5b', r=1.6)

    def top(s):
        s.poly([(1, 1), (21, 1), (21, 9), (1, 9)], s.grad([(0, '#4a5ad8'), (1, '#e05ab0')], 0, 0, 1, 1), None)
        s.line([(3, 2.5), (8, 2.5)], '#ffffff', 0.5, 0.5)
    a.on_top(-11, -5, 1.4, top)
    for (cx, cy) in ((-12.7, -2), (12.7, 2)):
        p = P(cx, cy, 1.6)
        a.ellipse(p[0], p[1] - 0.5, 1.1, 0.8, '#2a2b31', None)


def retro_box(a):
    """An old grey game box with a darker lower half and two plugs at the front."""
    a.shadow(22, 10)
    x, y, w, d = -13, -10, 26, 20
    a.box(x, y, 0, w, d, 4.5, '#6c6e76')
    a.box(x, y, 4.5, w, d, 3.8, '#c9c7c0')

    def top(s):
        s.poly([(3, 3), (w - 6, 3), (w - 6, d * 0.55), (3, d * 0.55)], '#b4b2aa', ink('#c9c7c0'), 0.4)
        for i in range(6):
            s.line([(4, 4.5 + i * 1.3), (w - 7, 4.5 + i * 1.3)], '#a19f98', 0.4)
    a.on_top(x, y, 8.3, top)
    fx = lambda u, v: P(x + u, y + d, 4.5 - v)
    for u in (4, 9):
        a.poly([fx(u, -1), fx(u + 3, -1), fx(u + 3, 2.4), fx(u, 2.4)], '#2a2b31', None)
    a.ellipse(*fx(20, 2), 0.7, 0.7, '#e94e4e', None)


def wide_handheld(a):
    """A wide black handheld with a screen between the buttons."""
    a.shadow(16, 6)
    a.rbox(-9, -3.6, 0, 18, 7.2, 2.0, '#1f2026', r=3)

    def top(s):
        s.poly([(4.6, 0.9), (13.4, 0.9), (13.4, 6.3), (4.6, 6.3)], s.grad([(0, '#2f8fd8'), (1, '#7ad1a0')], 0, 0, 1, 1), None)
        s.path('M1.4,3.1 L2.2,3.1 L2.2,2.3 L3,2.3 L3,3.1 L3.8,3.1 L3.8,3.9 L3,3.9 L3,4.7 L2.2,4.7 L2.2,3.9 L1.4,3.9 Z', '#4a4c55', None)
        for (bx, by), c in zip([(16, 2.4), (16.9, 3.4), (15.1, 3.4), (16, 4.4)], ('#58c27d', '#e94e6b', '#3a8fd8', '#ffd23f')):
            s.ellipse(bx, by, 0.45, 0.45, c, None)
    a.on_top(-9, -3.6, 2.0, top)


GAMES = [(console_wings, 34, 8), (console_slab, 32, 5), (console_tower, 30, 0), (console_small, 28, 6),
         (lambda a: handheld(a), 16, 0), (lambda a: handheld(a, '#8b5fd6', '#b7e07a', '#ffd23f', '#3c2a6e'), 16, 0),
         (lambda a: handheld(a, '#3fc0b0', '#c9e47a', '#e94e6b', '#245c58'), 16, 0), (switchy, 26, 0), (retro_box, 28, 8),
         (wide_handheld, 18, 0)]
for k, (fn, size, th) in enumerate(GAMES):
    CAT[f'game{k}'] = ('games', fn, size)
    if th:
        TH[f'game{k}'] = th


# ================= TOWELS (crumpled, just dropped) =================

def blob(seed, rx, ry, n=16, wob=0.22):
    rnd = random.Random(seed)
    pts = []
    for i in range(n):
        t = 2 * math.pi * i / n
        r = 1 + rnd.uniform(-wob, wob)
        pts.append((math.cos(t) * rx * r, math.sin(t) * ry * r))
    return smooth(pts, 4)


def towel(a, col, stripe=None, seed=1, band='#ffffff'):
    """A towel dropped in a soft heap: a few loose layers of cloth bunched on each other, one corner turned back."""
    rnd = random.Random(seed)

    def fabric(s, shape, c, under, edge=True):
        if under:
            s.path(pathd(shape), shade(c, 0.66), None)
            return
        s.path(pathd(shape), s.grad([(0, shade(c, 1.2)), (0.6, c), (1, shade(c, 0.82))], 0, 0, 0.8, 1), ink(c))
        s.clip_open(pathd(shape))
        if stripe:
            for k in range(-5, 6):
                s.path(f'M{-40},{k * 7 + 2} Q0,{k * 7 - 2} 40,{k * 7 + 3}', 'none', stripe, 2.6, 0.95)
        elif edge:
            for x in (-17, -14.6):
                s.path(f'M{x},-20 Q{x + 2},0 {x},20', 'none', band if c != '#ffffff' else '#9fd0f0', 1.2, 0.9)
        for i in range(30):
            px, py = rnd.uniform(-24, 24), rnd.uniform(-16, 16)
            s.ellipse(px, py, 0.45, 0.3, shade(c, 1.3), None, op=0.55)
        s.clip_close()
        s.path(pathd(shape), 'none', ink(c), 0.8)

    base = blob(seed, 25, 16, 14, 0.16)
    lying(a, 0, lambda s, u: fabric(s, base, col, u), (29, 12), 2.2)
    # loose layers bunched on top, each a little smaller and higher
    z = 2.2
    for k in range(3):
        rx, ry = 19 - k * 4, 12 - k * 2.4
        dx, dy = rnd.uniform(-6, 6), rnd.uniform(-4, 3)
        sh = [(x + dx, y + dy) for x, y in blob(seed * 7 + k, rx, ry, 12, 0.22)]
        a.on_top(0, 0, z + 0.4, lambda s, sh=sh: s.path(pathd(sh), shade(col, 0.66), None))
        z += 2.0 + k * 0.4
        c = shade(col, 1.0 + 0.04 * k)
        a.on_top(0, 0, z, lambda s, sh=sh, c=c, dx=dx, dy=dy: (fabric(s, sh, c, False, k == 0),
                 crease(s, f'M{dx - 8},{dy - 2} Q{dx},{dy + 3} {dx + 8},{dy - 1}', c, 0.9)))
    # the corner thrown back
    flip = smooth([(4, -14), (22, -12), (24, -2), (12, -4)], 6)
    a.on_top(0, 0, z + 0.3, lambda s: s.path(pathd(flip), shade(col, 0.6), None))
    a.on_top(0, 0, z + 1.2, lambda s: fabric(s, flip, shade(col, 0.95), False, False))


TOWELS = [('#ffffff', None), ('#7fc3ef', None), ('#f7a6c4', None), ('#8fdcb8', None), ('#ffd45a', None),
          ('#ffffff', '#3a8fd8'), ('#f6ead6', '#c8322f'), ('#2c3e8f', '#ffffff'), ('#c9b3f0', None), ('#ff9a4a', '#ffd45a')]
for k, (c, st) in enumerate(TOWELS):
    CAT[f'towel{k}'] = ('towel', (lambda c, st, k: lambda a: towel(a, c, st, seed=k * 11 + 3))(c, st, k), 46)
    TH[f'towel{k}'] = 4
