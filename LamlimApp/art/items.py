"""Every item in the game, drawn by hand in code. Each category has several different designs."""
import math
from iso import P, C, shade, ink, convex_hull, circle_pts, rounded_rect

REGISTRY = {}


def item(cat, iid):
    def deco(fn):
        REGISTRY[iid] = (cat, fn)
        return fn
    return deco


# ---------- helpers ----------

def L(x0, y0, z0):
    """A point on an upright plane facing lower-left (u along x, v downward)."""
    return lambda u, v: P(x0 + u, y0, z0 - v)


def R(x0, y0, z0):
    """A point on an upright plane facing lower-right (u along -y, v downward)."""
    return lambda u, v: P(x0, y0 - u, z0 - v)


def T(x0, y0, z0, rot=0):
    """A point on the horizontal plane at z0. (u, v) start at (x0, y0); the whole thing turns by rot degrees
    around the world origin, so shapes drawn around (0, 0) stay centred over their shadow."""
    a = math.radians(rot)

    def f(u, v):
        x, y = x0 + u, y0 + v
        return P(x * math.cos(a) - y * math.sin(a), x * math.sin(a) + y * math.cos(a), z0)
    return f


def mapped(f, pts):
    return [f(u, v) for u, v in pts]


def extrude(a, pts, vec, col, side=None, front=None, sw=None):
    """Give a flat shape some thickness: its copy pushed back by vec (screen), joined into a solid."""
    back = [(x + vec[0], y + vec[1]) for x, y in pts]
    a.poly(convex_hull(pts + back), side or shade(col, 0.78), ink(col), sw)
    a.poly(pts, front or col, ink(col), sw)


def depth_vec(t):
    """Screen offset for pushing something t units back (along -y, away from the viewer)."""
    x0, y0 = P(0, 0, 0)
    x1, y1 = P(0, -t, 0)
    return (x1 - x0, y1 - y0)


def depth_vec_x(t):
    x0, y0 = P(0, 0, 0)
    x1, y1 = P(-t, 0, 0)
    return (x1 - x0, y1 - y0)


def clock_face(a, f, cx, cy, r, face='#fbf4e4', rim=None, hands='#3a2a22', h1=-60, h2=40, ticks=True):
    pts = mapped(f, circle_pts(cx, cy, r, 32))
    if rim:
        a.poly(mapped(f, circle_pts(cx, cy, r + 1.8, 32)), rim)
    a.poly(pts, face, ink(face) if not rim else ink(rim), 0.9)
    if ticks:
        for k in range(12):
            ang = math.radians(k * 30)
            rr = r * (0.72 if k % 3 else 0.66)
            a.line(mapped(f, [(cx + math.cos(ang) * rr, cy + math.sin(ang) * rr), (cx + math.cos(ang) * r * 0.84, cy + math.sin(ang) * r * 0.84)]), hands, 0.8 if k % 3 else 1.1)
    for ang, ln, w in ((h1, 0.48, 1.5), (h2, 0.7, 1.1)):
        t = math.radians(ang)
        a.line(mapped(f, [(cx, cy), (cx + math.cos(t) * r * ln, cy + math.sin(t) * r * ln)]), hands, w)
    c = f(cx, cy)
    a.ellipse(c[0], c[1], 1.1, 1.1, '#d9534f', None)


# ================= TABLE CLOCKS =================

@item('clock', 'clock_bells')
def _(a):
    col = '#e8504a'
    a.shadow(15, 5)
    # feet
    for u in (-6, 6):
        a.line([P(u, 0, 0), P(u * 0.7, 0, 5)], ink(col), 1.6)
    f = L(0, 0, 0)
    cx, cy, r = 0, -15, 11
    body = mapped(f, circle_pts(cx, cy, r, 32))
    extrude(a, body, depth_vec(6), col)
    # bells
    for u in (-8, 8):
        bc = f(cx + u, cy - 10)
        a.ellipse(bc[0] + 1.5, bc[1], 5.2, 4.2, shade(col, 0.95), sw=1.1, rot=-20 if u < 0 else 20)
    hm = f(cx, cy - 12)
    a.line([hm, (hm[0], hm[1] - 3)], ink(col), 1.4)
    clock_face(a, f, cx, cy, r - 2.5)


@item('clock', 'clock_mantel')
def _(a):
    wood = '#9b5b34'
    a.shadow(18, 6)
    a.box(-13, -5, 0, 26, 9, 3.5, shade(wood, 0.85))
    f = L(-11, 4, 3.5)
    # arched body outline on the front plane
    arch = [(0, 0)] + [(11 + 11 * math.cos(math.radians(t)), -15 + 11 * math.sin(math.radians(t))) for t in range(180, 361, 10)] + [(22, 0)]
    arch = [(u, -v if False else v) for u, v in arch]
    pts = mapped(f, arch)
    extrude(a, pts, depth_vec(7), wood)
    clock_face(a, f, 11, -14, 7.6, rim='#d9a441')


@item('clock', 'clock_pill')
def _(a):
    col = '#f4a6c1'
    a.shadow(17, 5)
    for u in (-7, 7):
        p = P(u, 0, 0)
        a.ellipse(p[0], p[1] - 1.5, 2.6, 1.9, '#4f7fd6', sw=0.9)
    f = L(0, 0, 3)
    pts = mapped(f, rounded_rect(-13, -17, 26, 17, 8, 8))
    extrude(a, pts, depth_vec(7), col)
    face = mapped(f, rounded_rect(-10, -14.5, 20, 12, 6, 8))
    a.poly(face, '#fff7f0', ink(col), 0.9)
    c = f(0, -8.5)
    a.line([c, f(-3.5, -11)], '#3a2a22', 1.5)
    a.line([c, f(5.5, -9.5)], '#3a2a22', 1.1)
    a.ellipse(c[0], c[1], 1, 1, '#d9534f', None)
    # button on top
    tp = P(0, -3, 20)
    a.ellipse(tp[0], tp[1], 2.4, 1.3, shade(col, 0.85))


@item('clock', 'clock_digital')
def _(a):
    col = '#2d3142'
    a.shadow(17, 6)
    a.box(-12, -6, 0, 24, 8, 12, col, top='#454a5e', left='#353a4d', right='#24283a')
    f = L(-12, 2, 12)

    def screen(s):
        s.path('M2,2 h20 a1.5,1.5 0 0 1 1.5,1.5 v6 a1.5,1.5 0 0 1 -1.5,1.5 h-20 a1.5,1.5 0 0 1 -1.5,-1.5 v-6 a1.5,1.5 0 0 1 1.5,-1.5 Z', '#151824')
        s.raw('<text x="12" y="9.4" font-family="DejaVu Sans Mono, monospace" font-weight="bold" font-size="7.4" fill="#5cf08a" text-anchor="middle">7:30</text>')
    a.on_left(-12, 2, 12, screen)
    a.line([P(-12, 2, 12), P(12, 2, 12)], shade(col, 1.6), 0.6, 0.6)


@item('clock', 'clock_deco')
def _(a):
    col = '#3f8f6b'
    a.shadow(16, 6)
    a.box(-12, -5, 0, 24, 8, 4, shade(col, 0.8))
    f = L(-9, 3, 4)
    shape = [(0, 0), (0, -9), (3, -9), (3, -16), (6, -16), (6, -21), (12, -21), (12, -16), (15, -16), (15, -9), (18, -9), (18, 0)]
    pts = mapped(f, shape)
    extrude(a, pts, depth_vec(6), col)
    clock_face(a, f, 9, -10.5, 6.2, face='#fff3d6', rim='#e0b049', ticks=False)


# ================= MUGS =================

def mug(a, col, deco=None, r=6.5, h=13, drink='#5b3520', handle_col=None):
    a.shadow(13, 5)
    cx, cy, rx, ry = a.cyl(0, 0, 0, r, h, col)
    # drink inside
    a.ellipse(cx, cy + 0.6, rx * 0.84, ry * 0.8, drink, ink(drink), 0.7)
    a.ellipse(cx - rx * 0.25, cy, rx * 0.25, ry * 0.25, shade(drink, 1.35), None, op=0.7)
    # handle on the right
    hc = handle_col or col
    bx, by = P(0, 0, 0)
    a.path(f'M{bx + rx - 0.5:.2f},{by - h * 0.8:.2f} c6,-1 7.5,8 0.5,9.5', 'none', ink(hc), 4.4)
    a.path(f'M{bx + rx - 0.5:.2f},{by - h * 0.8:.2f} c6,-1 7.5,8 0.5,9.5', 'none', hc, 2.4)
    if deco:
        deco(a, bx, by, rx, ry, h)


@item('mug', 'mug_teal')
def _(a):
    def stripes(a, bx, by, rx, ry, h):
        for z in (3.2, 6.2):
            a.path(f'M{bx - rx:.2f},{by - z:.2f} A{rx:.2f},{ry:.2f} 0 0 0 {bx + rx:.2f},{by - z:.2f}', 'none', '#ffffff', 1.6, 0.9)
    mug(a, '#2bb3a8', stripes)


@item('mug', 'mug_heart')
def _(a):
    def heart(a, bx, by, rx, ry, h):
        x, y = bx - 1.5, by - h * 0.45
        a.path(f'M{x:.2f},{y + 2.6:.2f} c-3,-2 -4,-4.5 -2,-5.6 c1.2,-0.7 2,0 2,0.8 c0,-0.8 0.8,-1.5 2,-0.8 c2,1.1 1,3.6 -2,5.6 Z', '#e94e6b', ink('#e94e6b'), 0.7)
    mug(a, '#f6f1ea', heart, drink='#7a4a2b')


@item('mug', 'mug_dots')
def _(a):
    def dots(a, bx, by, rx, ry, h):
        for u, z in ((-3.8, 3), (0.5, 4.5), (3.6, 2.4), (-2, 8.2), (2.8, 8.8), (-4.6, 6.6)):
            a.ellipse(bx + u, by - z, 1.1, 1.0, '#ffffff', None, op=0.95)
    mug(a, '#f3b63a', dots, r=6, h=14, drink='#f2e7d5')


@item('mug', 'mug_club')
def _(a):
    def badge(a, bx, by, rx, ry, h):
        x, y = bx - 1, by - h * 0.5
        pts = [(x + 3.4 * math.cos(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45),
                y + 3.4 * math.sin(math.radians(-90 + k * 36)) * (1 if k % 2 == 0 else 0.45)) for k in range(10)]
        a.poly(pts, '#ffd23f', ink('#ffd23f'), 0.7)
        a.path(f'M{bx - rx:.2f},{by - h + 2:.2f} A{rx:.2f},{ry:.2f} 0 0 0 {bx + rx:.2f},{by - h + 2:.2f}', 'none', '#ffffff', 1.3, 0.85)
    mug(a, '#1f8f4e', badge, r=6.8, h=12.5)


@item('mug', 'mug_navy')
def _(a):
    def text(a, bx, by, rx, ry, h):
        a.raw(f'<text x="{bx - 1:.2f}" y="{by - h * 0.38:.2f}" font-family="DejaVu Sans" font-weight="bold" font-size="4.6" fill="#ffd37a" text-anchor="middle">☾</text>')
        a.path(f'M{bx - rx:.2f},{by - 1.8:.2f} A{rx:.2f},{ry:.2f} 0 0 0 {bx + rx:.2f},{by - 1.8:.2f}', 'none', '#ffd37a', 1.1, 0.9)
    mug(a, '#2c3e8f', text, r=6.2, h=15, drink='#b9d8e8')


# ================= PHONES (lying on the table) =================

def phone(a, case, rot, screen='#1c2233', w=13, d=25, glare=True, bump='#2a2a2a', sticker=None):
    t = T(-w / 2, -d / 2, 0, rot)

    def at(u, v, z):
        x, y = t(u, v)
        return (x, y - z)
    base = rounded_rect(0, 0, w, d, 3, 6)
    a.shadow(15, 8, op=0.13)
    bot = [at(u, v, 0) for u, v in base]
    top = [at(u, v, 2.2) for u, v in base]
    g = a.grad([(0, shade(case, 0.95)), (1, shade(case, 0.7))])
    a.poly(convex_hull(bot + top), g, ink(case))
    a.poly(top, case, ink(case))
    scr = [at(u, v, 2.3) for u, v in rounded_rect(1.3, 1.3, w - 2.6, d - 2.6, 2, 5)]
    a.poly(scr, screen, ink(screen), 0.8)
    if glare:
        a.poly([at(2.5, 3, 2.4), at(6, 3, 2.4), at(2.5, 12, 2.4)], '#ffffff', None, op=0.18)
    # earpiece notch
    n0, n1 = at(w / 2 - 2, 2.4, 2.4), at(w / 2 + 2, 2.4, 2.4)
    a.line([n0, n1], '#0b0d14', 1.2)
    return at


@item('phone', 'phone_green')
def _(a):
    phone(a, '#7fd1a6', 25)


@item('phone', 'phone_purple')
def _(a):
    phone(a, '#a786df', -35, screen='#243a6b')


@item('phone', 'phone_black')
def _(a):
    at = phone(a, '#2e2e33', 70, screen='#2d6fb7')
    # wallpaper sun on the screen
    c = at(6.5, 9, 2.5)
    a.ellipse(c[0], c[1], 2.6, 1.6, '#ffd166', None, op=0.9)


@item('phone', 'phone_pinkcase')
def _(a):
    at = phone(a, '#f07a9c', -10, screen='#1b1e2c')
    for k in range(3):
        c = at(3 + k * 3.5, 20, 2.5)
        a.ellipse(c[0], c[1], 1, 0.6, '#ffffff', None, op=0.6)


@item('phone', 'phone_flip')
def _(a):
    case = '#c9ced8'
    a.shadow(12, 6)
    t = T(-7, -9, 0, 15)

    def at(u, v, z):
        x, y = t(u, v); return (x, y - z)
    base = rounded_rect(0, 0, 14, 16, 5, 6)
    bot = [at(u, v, 0) for u, v in base]
    top = [at(u, v, 3.2) for u, v in base]
    a.poly(convex_hull(bot + top), shade(case, 0.78), ink(case))
    a.poly(top, case, ink(case))
    c = at(7, 6, 3.3)
    a.ellipse(c[0], c[1], 3.6, 2.2, '#20242e', ink('#20242e'), 0.8)
    a.line([at(1.5, 12.5, 3.3), at(12.5, 12.5, 3.3)], shade(case, 0.7), 0.8)


# ================= GLASSES =================

def specs(a, frame, lens, rot=0, shape='round', w=1.8, lens_op=0.85):
    t = T(0, 0, 0.8, rot)
    a.shadow(15, 6, op=0.12)
    # folded arms first (they sit behind the lenses)
    for side in (-1, 1):
        a.line(mapped(T(0, 0, 2.2, rot), [(side * 11, 0.5), (side * 10.5, -3.4), (side * -3, -4.2)]), frame, w * 0.9)
    for side in (-1, 1):
        cx = side * 6.2
        if shape == 'round':
            pts = circle_pts(cx, 0, 4.8, 28)
        elif shape == 'square':
            pts = rounded_rect(cx - 5.2, -4, 10.4, 8, 2.2, 4)
        else:  # cat-eye
            pts = [(cx + 5.4 * math.cos(math.radians(k * 15)),
                    4 * math.sin(math.radians(k * 15)) * (0.75 if math.sin(math.radians(k * 15)) < 0 else 1.1) - (1.2 * side * math.cos(math.radians(k * 15)) if math.sin(math.radians(k * 15)) < 0 else 0)) for k in range(25)]
        a.poly(mapped(t, pts), lens, None, op=lens_op)
        a.poly(mapped(t, pts), 'none', frame, w)
        g1, g2 = t(cx - 2.6, -1.2), t(cx - 0.6, -2.6)
        a.line([g1, g2], '#ffffff', 1.0, 0.75)
    a.line(mapped(t, [(-1.4, -1), (0, -2), (1.4, -1)]), frame, w)


@item('glasses', 'glasses_round')
def _(a):
    specs(a, '#2f2a28', '#bfe3ef', 20, 'round')


@item('glasses', 'glasses_sun')
def _(a):
    specs(a, '#1d1d22', '#2b2f3d', -25, 'cat', 2.0, 0.95)


@item('glasses', 'glasses_blue')
def _(a):
    specs(a, '#3a6fd8', '#d4edf7', 35, 'square', 2.0)


@item('glasses', 'glasses_gold')
def _(a):
    specs(a, '#c79a3a', '#f6e2b0', -50, 'round', 1.4)


@item('glasses', 'glasses_case')
def _(a):
    col = '#203a78'
    a.shadow(17, 7)
    t = T(-10, -4, 0, 20)

    def at(u, v, z):
        x, y = t(u, v); return (x, y - z)
    base = rounded_rect(0, 0, 21, 9, 4, 6)
    bot = [at(u, v, 0) for u, v in base]
    top = [at(u, v, 5) for u, v in base]
    a.poly(convex_hull(bot + top), shade(col, 0.8), ink(col))
    a.poly(top, '#c8ccd6', ink(col))
    inner = [at(u, v, 5.1) for u, v in rounded_rect(1.6, 1.6, 17.8, 5.8, 3, 5)]
    a.poly(inner, '#e8ebf0', ink('#c8ccd6'), 0.7)
    for cx in (6, 15):
        c = at(cx, 4.5, 5.3)
        a.ellipse(c[0], c[1], 3.4, 2.0, '#bfe3ee', '#222222', 1.1)


# ================= BALLS =================

def ball_base(a, r, col):
    a.shadow(r * 1.1, r * 0.4)
    a.sphere(0, -r, r, col)
    return (0, -r)


@item('ball', 'ball_football')
def _(a):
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


@item('ball', 'ball_basket')
def _(a):
    cx, cy = ball_base(a, 10.5, '#ef7d2d')
    k = '#5a2a10'
    a.line([(cx - 10.5, cy), (cx + 10.5, cy)], k, 1.0)
    a.line([(cx, cy - 10.5), (cx, cy + 10.5)], k, 1.0)
    a.path(f'M{cx - 7.5:.1f},{cy - 7.5:.1f} q5,7.5 0,15', 'none', k, 1.0)
    a.path(f'M{cx + 7.5:.1f},{cy - 7.5:.1f} q-5,7.5 0,15', 'none', k, 1.0)


@item('ball', 'ball_volley')
def _(a):
    cx, cy = ball_base(a, 9.5, '#fbf6e6')
    for ang, col in ((0, '#3a6fd8'), (120, '#ffd23f'), (240, '#3a6fd8')):
        t = math.radians(ang)
        a.path(f'M{cx:.1f},{cy:.1f} q{math.cos(t) * 9 - math.sin(t) * 5:.1f},{math.sin(t) * 9 + math.cos(t) * 5:.1f} {math.cos(t) * 9.4:.1f},{math.sin(t) * 9.4:.1f}', 'none', col, 3.2, 0.9)
    a.ellipse(cx, cy, 9.5, 9.5, 'none', ink('#fbf6e6'), 1.3)


@item('ball', 'ball_tennis')
def _(a):
    cx, cy = ball_base(a, 5.5, '#d8f04a')
    a.path(f'M{cx - 5:.1f},{cy - 2:.1f} q5,3 10,-1', 'none', '#ffffff', 1.1)
    a.path(f'M{cx - 4:.1f},{cy + 3.5:.1f} q4,-3 8.5,0.5', 'none', '#ffffff', 1.1)


@item('ball', 'ball_green')
def _(a):
    cx, cy = ball_base(a, 9.5, '#1f9d55')
    for ang in range(0, 360, 60):
        t = math.radians(ang)
        a.poly([(cx + math.cos(t) * 5, cy + math.sin(t) * 5), (cx + math.cos(t + 0.5) * 9, cy + math.sin(t + 0.5) * 9),
                (cx + math.cos(t - 0.5) * 9, cy + math.sin(t - 0.5) * 9)], '#ffffff', None, op=0.85)
    a.ellipse(cx, cy, 9.5, 9.5, 'none', ink('#1f9d55'), 1.3)


# ================= GAME CONTROLLERS =================

def controller(a, col, rot, accent='#26262b', btn=('#e94e6b', '#3a6fd8', '#58c27d', '#ffd23f')):
    a.shadow(15, 7, op=0.14)
    t = T(0, 0, 0, rot)
    out = [(-13, -3), (-10, -6), (10, -6), (13, -3), (14.5, 5), (11, 8), (6, 4), (-6, 4), (-11, 8), (-14.5, 5)]
    # smooth outline via many points
    body = []
    for k in range(len(out)):
        x0, y0 = out[k]
        x1, y1 = out[(k + 1) % len(out)]
        for s in range(4):
            body.append((x0 + (x1 - x0) * s / 4, y0 + (y1 - y0) * s / 4))
    bot = mapped(T(0, 0, 0, rot), body)
    top = mapped(T(0, 0, 4.5, rot), body)
    a.poly(convex_hull(bot + top), shade(col, 0.72), ink(col))
    a.poly(top, col, ink(col))
    tt = T(0, 0, 4.6, rot)
    # d-pad
    for dx, dy in ((0, 0),):
        c = tt(-8, -0.5)
        a.poly(mapped(tt, [(-9.4, -1.1), (-6.6, -1.1), (-6.6, 0.1), (-9.4, 0.1)]), accent, None)
        a.poly(mapped(tt, [(-8.6, -2), (-7.4, -2), (-7.4, 1), (-8.6, 1)]), accent, None)
    for (bx, by), c in zip(((8, -2.6), (10.4, -0.4), (8, 1.8), (5.6, -0.4)), btn):
        p = tt(bx, by)
        a.ellipse(p[0], p[1], 1.2, 0.8, c, None)
    for sx in (-3.5, 3.5):
        p = tt(sx, 1.6)
        a.ellipse(p[0], p[1] - 0.6, 2.1, 1.4, shade(accent, 1.3), ink(accent), 0.7)


@item('controller', 'pad_black')
def _(a):
    controller(a, '#3a3d48', 15)


@item('controller', 'pad_white')
def _(a):
    controller(a, '#eef0f4', -30, '#3a3d48')


@item('controller', 'pad_red')
def _(a):
    controller(a, '#e0433b', 40, '#2a2a2f', ('#ffffff',) * 4)


@item('controller', 'pad_camo')
def _(a):
    controller(a, '#6f8a4a', -60, '#3a3220', ('#ffd23f', '#ffd23f', '#ffd23f', '#ffd23f'))


# ================= PERFUME (every Gulf teen has a shelf of these) =================

@item('perfume', 'perfume_oud')
def _(a):
    a.shadow(9, 3.5)
    gold = '#c9a13b'
    a.box(-5, -5, 0, 10, 10, 16, '#5a2340', top='#7a3558')
    a.box(-5, -5, 16, 10, 10, 1.5, gold)
    a.cyl(0, 0, 17.5, 2.4, 3, gold)
    a.cyl(0, 0, 20.5, 3.8, 7, '#2a1420', top=gold)
    f = L(-5, 5, 13)
    a.poly(mapped(f, [(2.5, 0), (7.5, 0), (7.5, 6), (2.5, 6)]), gold, None, op=0.9)


@item('perfume', 'perfume_round')
def _(a):
    a.shadow(9, 3.5)
    col = '#f2a7c3'
    a.sphere(0, -9, 8.5, col)
    a.ellipse(-3, -12, 2.4, 3.6, '#ffffff', None, op=0.5)
    a.cyl(0, 0, 16.5, 2, 3, '#d9b24a')
    a.cyl(0, 0, 19.5, 3, 5, '#d9b24a')


@item('perfume', 'perfume_tall')
def _(a):
    a.shadow(8, 3)
    col = '#8fd3e8'
    a.cone_cyl(0, 0, 0, 4.8, 3.6, 22, col)
    a.line([P(-2, 2, 4), P(-2, 2, 18)], '#ffffff', 1.4, 0.55)
    a.cyl(0, 0, 22, 1.8, 2.5, '#c0c4cc')
    a.cyl(0, 0, 24.5, 2.8, 6, '#2a2d38')


@item('perfume', 'perfume_square')
def _(a):
    a.shadow(10, 4)
    col = '#e8b04a'
    a.box(-6, -4, 0, 12, 8, 14, col, top=shade(col, 1.25))
    f = L(-6, 4, 14)
    a.poly(mapped(f, [(2, 4), (10, 4), (10, 9), (2, 9)]), '#ffffff', None, op=0.85)
    a.box(-2.5, -2, 14, 5, 4, 2, '#26262b')
    a.box(-3.5, -3, 16, 7, 6, 6, '#26262b', top='#3a3a42')


@item('perfume', 'perfume_dukhoon')
def _(a):
    # a small incense burner (mabkhara), the smell of every Gulf home
    a.shadow(10, 4)
    wood = '#7b3f22'
    a.box(-6, -6, 0, 12, 12, 3, wood)
    a.cone_cyl(0, 0, 3, 4, 6.5, 9, '#b0702e')
    a.cyl(0, 0, 12, 6.5, 2, '#d4a24a', top='#3a2a20')
    cx, cy = P(0, 0, 14)
    for k, dx in enumerate((-1.5, 1.5)):
        a.path(f'M{cx + dx:.1f},{cy - 1:.1f} q-3,-5 0,-9 q3,-4 0,-8', 'none', '#c9c4d6', 1.3, 0.75)


# ================= CAPS =================

def cap(a, col, rot, brim=None, logo=None):
    brim = brim or shade(col, 0.9)
    a.shadow(13, 5)
    tb = T(0, 0, 0.5, rot)
    bp = [(9 * math.cos(math.radians(t)) * 0.9, 6 + 7 * math.sin(math.radians(t))) for t in range(-10, 191, 10)]
    a.poly(mapped(tb, bp), brim, ink(col))
    cx, cy = P(0, 0, 0)
    a.path(f'M{cx - 10:.1f},{cy:.1f} C{cx - 10:.1f},{cy - 16:.1f} {cx + 10:.1f},{cy - 16:.1f} {cx + 10:.1f},{cy:.1f} '
           f'A10,4.5 0 0 1 {cx - 10:.1f},{cy:.1f} Z', col, ink(col))
    a.path(f'M{cx:.1f},{cy - 12:.1f} C{cx - 2:.1f},{cy - 6:.1f} {cx - 2:.1f},{cy - 2:.1f} {cx - 1:.1f},{cy + 3.5:.1f}', 'none', shade(col, 0.75), 0.8)
    a.ellipse(cx, cy - 12, 1.6, 1, shade(col, 0.8), None)
    if logo:
        logo(a, cx, cy)


@item('cap', 'cap_red')
def _(a):
    cap(a, '#d9403a', 200, logo=lambda a, x, y: a.ellipse(x - 4.5, y - 5.5, 2.4, 2.4, '#ffffff', None))


@item('cap', 'cap_navy')
def _(a):
    cap(a, '#22346b', 160, brim='#f4efe6', logo=lambda a, x, y: a.raw(f'<text x="{x - 4:.1f}" y="{y - 3.6:.1f}" font-family="DejaVu Sans" font-weight="bold" font-size="5" fill="#ffd23f" text-anchor="middle">7</text>'))


@item('cap', 'cap_black')
def _(a):
    cap(a, '#2a2a30', 230, brim='#2a2a30', logo=lambda a, x, y: a.line([(x - 7, y - 4), (x - 2, y - 7)], '#3fd18c', 1.6))


@item('cap', 'cap_green')
def _(a):
    cap(a, '#3e9a5a', 180, brim='#ffd23f')
