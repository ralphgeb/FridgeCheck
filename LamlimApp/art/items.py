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


# ================= CLOTHES (lying flat, a little rumpled) =================

def flat(a, rot, draw, shadow=(18, 8)):
    a.shadow(*shadow, op=0.13)
    a.on_top(0, 0, 0.8, draw, rot)


def tshirt_shape(s, col, w=30, h=30, sleeve=9):
    hw = w / 2
    pts = [(-hw * 0.62, -h / 2), (-hw * 0.25, -h / 2 - 1.5), (0, -h / 2 + 3.5), (hw * 0.25, -h / 2 - 1.5), (hw * 0.62, -h / 2),
           (hw + 1, -h / 2 + 6), (hw - 3, -h / 2 + sleeve + 3), (hw * 0.6, -h / 2 + sleeve), (hw * 0.62, h / 2),
           (-hw * 0.62, h / 2), (-hw * 0.6, -h / 2 + sleeve), (-hw + 3, -h / 2 + sleeve + 3), (-hw - 1, -h / 2 + 6)]
    s.poly(pts, col, ink(col), 1.1)
    s.path(f'M{-hw * 0.25:.1f},{-h / 2 - 1.5:.1f} Q0,{-h / 2 + 6:.1f} {hw * 0.25:.1f},{-h / 2 - 1.5:.1f}', 'none', shade(col, 0.75), 1.4)
    # soft folds
    s.path(f'M{-hw * 0.4:.1f},{h * 0.1:.1f} q6,-3 12,1', 'none', shade(col, 0.82), 1.0)
    s.path(f'M{hw * 0.1:.1f},{h * 0.3:.1f} q5,-2 8,1', 'none', shade(col, 0.82), 1.0)


@item('shirt', 'shirt_jersey')
def _(a):
    def d(s):
        tshirt_shape(s, '#1f9d55')
        for x in (-3, 0, 3):
            s.line([(x, -9), (x, 13)], '#ffffff', 1.3, 0.85)
        s.line([(10, -8), (13, -11)], '#ffffff', 1.4, 0.85)
        s.line([(-10, -8), (-13, -11)], '#ffffff', 1.4, 0.85)
    flat(a, 15, d)


@item('shirt', 'shirt_rainbow')
def _(a):
    def d(s):
        tshirt_shape(s, '#2b2d36')
        for k, c in enumerate(('#e94e6b', '#ffd23f', '#58c27d', '#3a6fd8')):
            s.path(f'M{-7 + k * 1.6:.1f},4 A{7 - k * 1.6:.1f},{7 - k * 1.6:.1f} 0 0 1 {7 - k * 1.6:.1f},4', 'none', c, 1.6)
    flat(a, -25, d)


@item('shirt', 'shirt_white')
def _(a):
    def d(s):
        tshirt_shape(s, '#f4f1ea')
        s.poly([(3, -6), (9, -6), (9, 0), (3, 0)], 'none', '#c8c2b6', 0.9)
    flat(a, 40, d)


@item('shirt', 'shirt_hoodie')
def _(a):
    def d(s):
        tshirt_shape(s, '#e88a3a', 32, 32, 16)
        s.ellipse(0, -11, 6, 4, shade('#e88a3a', 0.85), ink('#e88a3a'), 1)
        s.poly([(-7, 4), (7, 4), (6, 11), (-6, 11)], shade('#e88a3a', 0.9), ink('#e88a3a'), 0.9)
        s.line([(-1.5, -8), (-2, -1)], '#ffffff', 1.0)
        s.line([(1.5, -8), (2, -1)], '#ffffff', 1.0)
    flat(a, -60, d)


@item('shirt', 'shirt_thobe')
def _(a):
    # a folded white thobe
    def d(s):
        s.poly([(-12, -15), (12, -15), (13, 15), (-13, 15)], '#fbfaf6', '#a59e92', 1.1)
        s.poly([(-12, -15), (12, -15), (12, -9), (-12, -9)], '#f1efe8', '#a59e92', 0.9)
        s.ellipse(0, -12, 3.5, 2.2, '#fbfaf6', '#a59e92', 0.9)
        s.line([(0, -9.8), (0, 3)], '#a59e92', 0.8)
        for y in (-6, -2, 2):
            s.ellipse(0, y, 0.7, 0.7, '#d8d2c4', None)
        s.line([(-11, 8), (11, 9)], '#e4e0d6', 1.2)
    flat(a, 20, d)


# ================= SHEMAGH / GHUTRA =================

def folded_cloth(a, rot, base, check=None, agal=False):
    def d(s):
        tri = [(-16, -9), (16, -9), (0, 13)]
        s.poly(tri, base, ink(base), 1.1)
        if check:
            gid = s.uid('pat')
            s.defs.append(f'<pattern id="{gid}" width="4" height="4" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">'
                          f'<rect width="4" height="4" fill="{base}"/><rect width="2" height="4" fill="{check}"/>'
                          f'<rect width="4" height="2" fill="{check}" opacity="0.55"/></pattern>')
            s.poly(tri, f'url(#{gid})', ink(check), 1.1)
        # tassels along the edges
        for k in range(7):
            x = -13 + k * 4.3
            s.line([(x, -9), (x - 0.5, -12)], check or shade(base, 0.8), 1.0)
        s.path('M-14,-7 Q0,-3 14,-7', 'none', shade(base, 0.85), 0.9)
        if agal:
            s.ellipse(0, -1, 9, 6, 'none', '#1d1d22', 2.4)
            s.ellipse(0, 1.5, 9, 6, 'none', '#1d1d22', 2.4)
    flat(a, rot, d)


@item('shemagh', 'shemagh_red')
def _(a):
    folded_cloth(a, 10, '#f7f4ee', '#d23a34')


@item('shemagh', 'shemagh_white')
def _(a):
    folded_cloth(a, -30, '#fbfaf7')


@item('shemagh', 'shemagh_agal')
def _(a):
    folded_cloth(a, 50, '#f7f4ee', '#d23a34', agal=True)


@item('shemagh', 'shemagh_black')
def _(a):
    folded_cloth(a, -70, '#f3efe6', '#2a2a30')


# ================= SNEAKERS =================

def sneaker(a, col, side_name, sole='#ffffff', accent=None, lace='#ffffff'):
    """A low trainer with real width: its side profile pushed back into a solid shoe."""
    a.shadow(16, 6)
    accent = accent or shade(col, 0.75)
    body = [(-14, 0), (-14, -5), (-11, -9), (-4, -10), (2, -9), (8, -5), (13, -4), (15, -1), (15, 0)]
    sole_pts = [(-15, 0.5), (16, 0.5), (16.5, 2), (16, 3.2), (-15, 3.2), (-15.5, 2)]
    if side_name == 'left':
        f, vec, z = L(0, 4, 3.2), depth_vec(9), 3.2
    else:
        f, vec, z = R(4, 0, 3.2), depth_vec_x(9), 3.2
    extrude(a, mapped(f, sole_pts), vec, sole, side=shade(sole, 0.85))
    extrude(a, mapped(f, body), vec, col, side=shade(col, 1.1))
    # laces across the top opening
    for k in range(3):
        p0 = f(-6 + k * 3, -9.4)
        a.line([p0, (p0[0] + vec[0] * 0.9, p0[1] + vec[1] * 0.9)], lace, 1.2)
    a.line(mapped(f, [(-9, -2), (-2, -6), (6, -2)]), accent, 2.2)
    a.poly(mapped(f, [(-14, -5), (-11, -9), (-9, -8), (-12, -4)]), shade(col, 0.85), None)


@item('sneaker', 'sneaker_white')
def _(a):
    sneaker(a, '#f4f4f0', 'left', '#e8e2d6', '#3a6fd8')


@item('sneaker', 'sneaker_red')
def _(a):
    sneaker(a, '#e0433b', 'right', '#ffffff', '#ffffff')


@item('sneaker', 'sneaker_black')
def _(a):
    sneaker(a, '#2b2d36', 'left', '#f4f1ea', '#3fd18c')


@item('sneaker', 'sneaker_blue')
def _(a):
    sneaker(a, '#3a7bd5', 'right', '#ffd23f', '#ffd23f')


# ================= BOOKS =================

def book(a, col, rot, thick=4, w=18, d=24, cover=None, deco=None):
    a.shadow(16, 7, op=0.12)
    t = T(-w / 2, -d / 2, 0, rot)

    def at(u, v, z):
        x, y = t(u, v); return (x, y - z)
    base = [(0, 0), (w, 0), (w, d), (0, d)]
    bot = [at(u, v, 0) for u, v in base]
    top = [at(u, v, thick) for u, v in base]
    a.poly(convex_hull(bot + top), '#f6efdf', ink(col))
    # page lines on the side
    for k in (1, 2):
        a.line([at(w, 1, thick * k / 3), at(w, d - 1, thick * k / 3)], '#d8ccb2', 0.6)
    a.poly(top, col, ink(col))
    a.line([at(2.2, 0, thick + 0.1), at(2.2, d, thick + 0.1)], shade(col, 0.7), 1.2)
    if deco:
        deco(a, lambda u, v: at(u, v, thick + 0.2))


@item('book', 'book_red')
def _(a):
    book(a, '#d9403a', 20, deco=lambda a, f: a.poly([f(7, 7), f(14, 7), f(14, 12), f(7, 12)], '#ffd23f', None))


@item('book', 'book_blue')
def _(a):
    def deco(a, f):
        c = f(10, 12)
        a.ellipse(c[0], c[1], 4.5, 2.8, '#ffd23f', None)
    book(a, '#2f5fb8', -35, thick=5, deco=deco)


@item('book', 'book_green')
def _(a):
    book(a, '#3e9a5a', 70, thick=3.5, w=16, d=22, deco=lambda a, f: [a.line([f(5, 6 + k * 3), f(13, 6 + k * 3)], '#ffffff', 1.0, 0.8) for k in range(3)])


@item('book', 'book_comic')
def _(a):
    def deco(a, f):
        a.poly([f(4, 4), f(15, 4), f(15, 11), f(4, 11)], '#ffffff', None)
        a.poly([f(4, 12), f(15, 12), f(15, 21), f(4, 21)], '#6fd3f0', None)
        c = f(9.5, 16.5)
        a.ellipse(c[0], c[1], 3, 2, '#ff6b4a', None)
    book(a, '#f3b63a', -10, thick=1.6, deco=deco)


# ================= SNACKS =================

@item('snack', 'snack_chips')
def _(a):
    col = '#e94e3b'

    def d(s):
        s.path('M-11,-14 L11,-14 Q13,0 11,14 L-11,14 Q-13,0 -11,-14 Z', col, ink(col), 1.1)
        for y in (-14, 14):
            for k in range(8):
                s.line([(-10 + k * 2.8, y - 1), (-9 + k * 2.8, y + 1)], shade(col, 0.75), 0.7)
        s.ellipse(0, 1, 7, 6, '#ffd23f', ink('#ffd23f'), 0.9)
        s.ellipse(-1, 0, 3.5, 2.5, '#f5a623', None)
    flat(a, 25, d)


@item('snack', 'snack_choc')
def _(a):
    def d(s):
        s.poly([(-6, -15), (6, -15), (6, 15), (-6, 15)], '#6b3a8a', ink('#6b3a8a'), 1.1)
        s.poly([(-6, -15), (6, -15), (6, -8), (-6, -8)], '#8a5a2b', ink('#8a5a2b'), 0.9)
        s.line([(0, -15), (0, -8)], '#6b3f1f', 0.7)
        s.raw('<text x="0" y="5" font-family="DejaVu Sans" font-weight="bold" font-size="5" fill="#ffd23f" text-anchor="middle" transform="rotate(-90 0 3)">CHOCO</text>')
    flat(a, -40, d)


@item('snack', 'snack_juice')
def _(a):
    a.shadow(9, 4)
    col = '#58c27d'
    a.box(-5, -4, 0, 10, 8, 17, col, top='#ffffff')
    f = L(-5, 4, 17)
    a.poly(mapped(f, [(2, 5), (8, 5), (8, 11), (2, 11)]), '#ff8a3a', None)
    c = f(5, 8)
    a.ellipse(c[0], c[1], 1.8, 1.8, '#ffd23f', None)
    p = P(2, -1, 17)
    a.line([p, (p[0] + 2, p[1] - 9)], '#ffffff', 1.6)
    a.line([p, (p[0] + 2, p[1] - 9)], '#e94e6b', 0.7, 0.8)


@item('snack', 'snack_can')
def _(a):
    a.shadow(8, 3)
    col = '#d9403a'
    cx, cy, rx, ry = a.cyl(0, 0, 0, 4.6, 15, col, top='#c9ccd4')
    a.ellipse(cx + 0.8, cy, 1.6, 0.8, '#8a8f99', None)
    b = P(0, 0, 0)
    a.path(f'M{b[0] - rx:.1f},{b[1] - 9:.1f} q{rx:.1f},3 {2 * rx:.1f},-1', 'none', '#ffffff', 1.4, 0.9)


@item('snack', 'snack_popcorn')
def _(a):
    a.shadow(10, 4)
    cx, cy, rx, ry = a.cone_cyl(0, 0, 0, 5, 7, 15, '#ffffff', top='#fff2c2')
    b = P(0, 0, 0)
    for k in range(4):
        x0 = b[0] - 6 + k * 3.6
        a.poly([(x0, b[1] - 15 + 1), (x0 + 1.8, b[1] - 15 + 1), (x0 + 1.4, b[1]), (x0 + 0.4, b[1])], '#e94e3b', None, op=0.95)
    for k, (dx, dy) in enumerate(((-4, -2), (0, -3.5), (4, -2), (-2, -0.5), (2.5, -0.5), (0, -6))):
        a.ellipse(cx + dx, cy + dy, 2.6, 2.3, '#fff6d8', '#d9b46a', 0.7)


# ================= LIPSTICK =================

def lipstick(a, case, bullet, rot_lying=None, cap_on=False):
    if rot_lying is None:
        a.shadow(6, 2.5)
        a.cyl(0, 0, 0, 3, 9, case)
        a.cyl(0, 0, 9, 2.6, 1.2, '#d9b24a')
        cx, cy = P(0, 0, 10.2)
        if cap_on:
            a.cyl(0, 0, 10.2, 3, 7, case)
        else:
            a.path(f'M{cx - 2.4:.1f},{cy:.1f} L{cx - 2.4:.1f},{cy - 6:.1f} L{cx + 2.4:.1f},{cy - 9:.1f} L{cx + 2.4:.1f},{cy:.1f} Z', bullet, ink(bullet), 1)
    else:
        a.shadow(12, 4)
        t = T(0, 0, 3, rot_lying)
        pts = mapped(t, [(-11, -3), (5, -3), (5, 3), (-11, 3)])
        a.poly(pts, case)
        a.poly(mapped(t, [(5, -2.8), (7, -2.8), (7, 2.8), (5, 2.8)]), '#d9b24a')
        a.poly(mapped(t, [(7, -2.4), (13, -2.4), (11, 2.4), (7, 2.4)]), bullet)
        a.line(mapped(t, [(-10, -1.6), (3, -1.6)]), '#ffffff', 0.9, 0.5)


@item('lipstick', 'lip_red')
def _(a):
    lipstick(a, '#1d1d22', '#d9203a')


@item('lipstick', 'lip_pink')
def _(a):
    lipstick(a, '#f6c1d6', '#ff5a8a', rot_lying=20)


@item('lipstick', 'lip_gold')
def _(a):
    lipstick(a, '#d9b24a', '#b8325a', cap_on=True)


@item('lipstick', 'lip_nude')
def _(a):
    lipstick(a, '#7a4a3a', '#d98a6a', rot_lying=-50)


@item('lipstick', 'lip_gloss')
def _(a):
    a.shadow(5, 2)
    cx, cy, rx, ry = a.cyl(0, 0, 0, 2.6, 13, '#ff9ec4', top='#ffd1e3')
    a.cyl(0, 0, 13, 2.2, 6, '#2a2a30')
    b = P(0, 0, 0)
    a.line([(b[0] - 1, b[1] - 2), (b[0] - 1, b[1] - 11)], '#ffffff', 1.0, 0.6)


# ================= NAIL POLISH =================

def polish(a, col, shape='round', cap='#2a2a30'):
    a.shadow(6, 2.5)
    if shape == 'round':
        a.sphere(0, -5, 5, col)
        a.ellipse(-1.6, -6.4, 1.2, 1.8, '#ffffff', None, op=0.6)
        a.cyl(0, 0, 9.2, 2, 7, cap)
    elif shape == 'square':
        a.box(-4, -4, 0, 8, 8, 9, col, top=shade(col, 1.2))
        a.cyl(0, 0, 9, 2, 8, cap)
    else:
        a.cone_cyl(0, 0, 0, 4.4, 3, 9, col)
        a.cyl(0, 0, 9, 1.6, 9, cap)


@item('nail', 'nail_red')
def _(a):
    polish(a, '#d9203a')


@item('nail', 'nail_lilac')
def _(a):
    polish(a, '#b894f0', 'square', '#ffffff')


@item('nail', 'nail_teal')
def _(a):
    polish(a, '#2bb3a8', 'cone')


@item('nail', 'nail_gold')
def _(a):
    polish(a, '#f2c94c', 'round', '#d9b24a')


# ================= TEDDIES =================

def teddy(a, fur, muzzle='#f6e3c6', bow=None, ears='round'):
    a.shadow(13, 5)
    b = P(0, 0, 0)
    x, y = b
    # legs
    for dx in (-6, 6):
        a.ellipse(x + dx, y - 3, 4.6, 3.6, fur)
        a.ellipse(x + dx, y - 2.5, 2.6, 2.0, muzzle, None)
    a.ellipse(x, y - 11, 8, 8.5, fur)               # body
    a.ellipse(x, y - 10, 4.6, 5, muzzle, None, op=0.85)
    for dx in (-8, 8):                                # arms
        a.ellipse(x + dx, y - 12, 3, 4.6, fur, rot=-20 if dx < 0 else 20)
    if ears == 'round':
        for dx in (-6, 6):
            a.ellipse(x + dx, y - 31, 3.6, 3.6, fur)
            a.ellipse(x + dx, y - 31, 1.8, 1.8, muzzle, None)
    else:  # bunny
        for dx in (-3.5, 3.5):
            a.ellipse(x + dx, y - 36, 2.6, 8, fur, rot=-8 if dx < 0 else 8)
            a.ellipse(x + dx, y - 36, 1.2, 5.5, '#ffb3cf', None)
    a.ellipse(x, y - 24, 8.4, 7.6, fur)              # head
    a.ellipse(x, y - 21.5, 3.6, 2.8, muzzle, ink(muzzle), 0.8)
    a.ellipse(x, y - 22.6, 1.2, 0.9, '#2a1a10', None)
    for dx in (-3.2, 3.2):
        a.ellipse(x + dx, y - 25.5, 1.1, 1.3, '#2a1a10', None)
    if bow:
        a.poly([(x, y - 17), (x - 5, y - 19.5), (x - 5, y - 14.5)], bow)
        a.poly([(x, y - 17), (x + 5, y - 19.5), (x + 5, y - 14.5)], bow)
        a.ellipse(x, y - 17, 1.3, 1.3, shade(bow, 0.8), None)


@item('teddy', 'teddy_brown')
def _(a):
    teddy(a, '#b9773f', bow='#e94e6b')


@item('teddy', 'teddy_pink')
def _(a):
    teddy(a, '#f6a6c4', '#fde6ee', bow='#7a4ad6')


@item('teddy', 'teddy_bunny')
def _(a):
    teddy(a, '#f4f1ea', '#ffffff', ears='bunny')


@item('teddy', 'teddy_camel')
def _(a):
    # a little plush camel
    fur = '#e3b06b'
    a.shadow(14, 5)
    x, y = P(0, 0, 0)
    for dx in (-7, -3, 3, 7):
        a.line([(x + dx, y - 1), (x + dx, y - 9)], ink(fur), 3.6)
        a.line([(x + dx, y - 1.5), (x + dx, y - 9)], fur, 2.2)
    a.ellipse(x, y - 13, 10, 6, fur)
    a.ellipse(x - 2, y - 19, 4.6, 4, fur)
    a.path(f'M{x + 8:.1f},{y - 15:.1f} q4,-6 2,-12', 'none', ink(fur), 4)
    a.path(f'M{x + 8:.1f},{y - 15:.1f} q4,-6 2,-12', 'none', fur, 2.6)
    a.ellipse(x + 11, y - 28, 4.2, 3, fur)
    a.ellipse(x + 12, y - 29, 0.8, 0.8, '#2a1a10', None)
    a.poly([(x - 9, y - 15), (x + 3, y - 15), (x + 3, y - 11), (x - 9, y - 11)], '#b8322f', None, op=0.9)


# ================= HANDBAGS =================

def handbag(a, col, w=20, h=13, d=7, strap='arc', clasp='#d9b24a'):
    a.shadow(14, 5)
    a.rbox(-w / 2, -d / 2, 0, w, d, h, col, r=2.5)
    f = L(-w / 2, d / 2, h)
    if strap == 'arc':
        s0, s1 = P(-w / 2 + 4, 0, h), P(w / 2 - 4, 0, h)
        a.path(f'M{s0[0]:.1f},{s0[1]:.1f} C{s0[0]:.1f},{s0[1] - 14:.1f} {s1[0]:.1f},{s1[1] - 14:.1f} {s1[0]:.1f},{s1[1]:.1f}', 'none', ink(col), 3)
        a.path(f'M{s0[0]:.1f},{s0[1]:.1f} C{s0[0]:.1f},{s0[1] - 14:.1f} {s1[0]:.1f},{s1[1] - 14:.1f} {s1[0]:.1f},{s1[1]:.1f}', 'none', shade(col, 0.9), 1.6)
    # flap and clasp
    a.poly(mapped(f, [(0, -0.2), (w, -0.2), (w, 5), (w / 2, 7.5), (0, 5)]), shade(col, 0.9))
    c = f(w / 2, 6.5)
    a.ellipse(c[0], c[1], 1.8, 1.4, clasp, ink(clasp), 0.8)


@item('bag', 'bag_pink')
def _(a):
    handbag(a, '#f07aa5')


@item('bag', 'bag_black')
def _(a):
    handbag(a, '#2a2a30', 18, 12, 6, clasp='#e6e6ea')


@item('bag', 'bag_tan')
def _(a):
    handbag(a, '#c98b5a', 22, 14, 8)


@item('bag', 'bag_mint')
def _(a):
    handbag(a, '#8fd8c0', 16, 11, 6, clasp='#ffffff')


# ================= CANDLES =================

def candle(a, col, r=5, h=10, jar=None, flame=True):
    a.shadow(r * 1.5, r * 0.55)
    if jar:
        a.cyl(0, 0, 0, r + 1.2, h + 2, jar)
        cx, cy = P(0, 0, h + 2)
        a.ellipse(cx, cy, (r + 0.2) * 1.22, (r + 0.2) * 0.7, col, ink(col), 0.8)
        top = h + 2
    else:
        a.cyl(0, 0, 0, r, h, col)
        top = h
    cx, cy = P(0, 0, top)
    a.line([(cx, cy), (cx, cy - 2.6)], '#2a1a10', 0.9)
    if flame:
        a.path(f'M{cx:.1f},{cy - 9:.1f} q2.6,4 0,6.4 q-2.6,-2.4 0,-6.4 Z', '#ffcf3f', '#e8862a', 0.7)
        a.ellipse(cx, cy - 4.6, 0.9, 1.6, '#fff6c8', None)


@item('candle', 'candle_white')
def _(a):
    candle(a, '#f7f3ea', 4.6, 14)


@item('candle', 'candle_jar')
def _(a):
    candle(a, '#f6c1d6', 5, 9, jar='#c9e6f0')


@item('candle', 'candle_tea')
def _(a):
    candle(a, '#fbf6e9', 4, 2.5, flame=True)


@item('candle', 'candle_lilac')
def _(a):
    candle(a, '#c7a6ee', 5.5, 8, jar='#7a4ad6')


@item('candle', 'candle_lantern')
def _(a):
    # a small Ramadan lantern holding a candle
    gold = '#d9a43a'
    a.shadow(9, 3.5)
    a.box(-5, -5, 0, 10, 10, 2.5, gold)
    a.box(-4.5, -4.5, 2.5, 9, 9, 14, '#fff3c9', top=gold, left='#ffe9a0', right='#f2d27a')
    for u in (0, 4.5, 9):
        a.line([P(-4.5 + u, 4.5, 2.5), P(-4.5 + u, 4.5, 16.5)], gold, 1.1)
    cx, cy = P(0, 0, 16.5)
    a.path(f'M{cx - 7.5:.1f},{cy:.1f} L{cx:.1f},{cy - 9:.1f} L{cx + 7.5:.1f},{cy:.1f} Z', gold, ink(gold), 1)
    a.ellipse(cx, cy - 10, 1.4, 1.4, gold, ink(gold), 0.7)
    c = P(0, 4.5, 9)
    a.ellipse(c[0], c[1], 2, 3, '#ffb238', None, op=0.9)


# ================= HAIR (scrunchies and clips) =================

def scrunchie(a, col, rot=0):
    a.shadow(10, 4)
    t = T(0, 0, 1.5, rot)
    for k in range(14):
        ang = math.radians(k * 360 / 14)
        c = t(math.cos(ang) * 6.5, math.sin(ang) * 6.5)
        a.ellipse(c[0], c[1] - 1, 3.6, 2.8, col if k % 2 else shade(col, 0.9), ink(col), 0.8)
    c = t(0, 0)
    a.ellipse(c[0], c[1], 3.6, 2.0, '#2a1a10', None, op=0.25)


@item('hair', 'hair_pink')
def _(a):
    scrunchie(a, '#f49ac1')


@item('hair', 'hair_satin')
def _(a):
    scrunchie(a, '#e9d3b6', 30)


@item('hair', 'hair_clip')
def _(a):
    col = '#e94e6b'
    a.shadow(11, 4)
    t = T(0, 0, 3, 25)
    for side in (-1, 1):
        pts = [(-9, side * 0.5), (-6, side * 4), (6, side * 4), (9, side * 0.5)]
        a.poly(mapped(t, pts), col if side < 0 else shade(col, 0.85))
    for k in range(-2, 3):
        a.line(mapped(T(0, 0, 3.2, 25), [(k * 3, -3), (k * 3, 3)]), shade(col, 0.7), 1.0)


@item('hair', 'hair_bow')
def _(a):
    col = '#7a4ad6'
    a.shadow(11, 4)
    x, y = P(0, 0, 3)
    for side in (-1, 1):
        a.path(f'M{x:.1f},{y:.1f} C{x + side * 6:.1f},{y - 9:.1f} {x + side * 13:.1f},{y - 6:.1f} {x + side * 12:.1f},{y:.1f} '
               f'C{x + side * 13:.1f},{y + 6:.1f} {x + side * 6:.1f},{y + 7:.1f} {x:.1f},{y:.1f} Z', col, ink(col), 1.1)
        a.path(f'M{x:.1f},{y:.1f} l{side * 4:.1f},9 l{side * 2:.1f},-1 Z', shade(col, 0.85), ink(col), 0.9)
    a.ellipse(x, y, 2.6, 3, shade(col, 0.85), ink(col), 1)


# ================= SHEILA (a folded head scarf) =================

def sheila(a, col, rot, pattern=None):
    def d(s):
        pts = [(-13, -10), (13, -10), (14, 10), (-14, 10)]
        s.poly(pts, col, ink(col), 1.1)
        s.path('M-12,-3 Q0,0 12,-4', 'none', shade(col, 0.85), 1.1)
        s.path('M-13,4 Q0,7 13,3', 'none', shade(col, 0.85), 1.1)
        if pattern:
            for k in range(6):
                s.ellipse(-9 + k * 3.6, -6.5 + (k % 2) * 1.5, 0.9, 0.9, pattern, None)
                s.ellipse(-8 + k * 3.6, 7 - (k % 2) * 1.5, 0.9, 0.9, pattern, None)
        s.line([(-14, 10), (-16, 13)], ink(col), 0.9)
    flat(a, rot, d, (17, 7))


@item('sheila', 'sheila_black')
def _(a):
    sheila(a, '#26262c', 15, '#c9a13b')


@item('sheila', 'sheila_rose')
def _(a):
    sheila(a, '#e8a7b5', -30)


@item('sheila', 'sheila_sand')
def _(a):
    sheila(a, '#d8c3a0', 60, '#ffffff')


@item('sheila', 'sheila_navy')
def _(a):
    sheila(a, '#2c3e6f', -70, '#8fb3ff')
