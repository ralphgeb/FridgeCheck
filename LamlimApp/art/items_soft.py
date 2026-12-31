"""Redrawn items: clothes, scarves, shoes, controllers, glasses, books, a volleyball and a bag of chips.

Soft things lie flat with a little thickness under them. Shoes and glasses are drawn like an illustrator
would, in a three-quarter view, rather than built from boxes."""
import math
from iso import P, C, shade, ink, circle_pts
from items import item, T, mapped


# ---------- helpers ----------

def lying(a, rot, draw, shadow=(16, 7), thick=1.3):
    """Something soft lying on a surface: a soft shadow, its darker underside, then its top."""
    a.shadow(*shadow, op=0.15)
    n = max(1, int(thick / 0.5))
    for k in range(n):
        a.on_top(0, 0, thick * k / n, lambda s: draw(s, True), rot)
    a.on_top(0, 0, thick, lambda s: draw(s, False), rot)


def fill_grad(s, col, light=1.14, dark=0.88):
    return s.grad([(0, shade(col, light)), (1, shade(col, dark))], 0, 0, 1, 1)


def crease(s, d, col, w=0.7):
    """A fold: a dark line with a soft highlight beside it."""
    s.path(d, 'none', shade(col, 0.78), w)
    s.path(d, 'none', '#ffffff', w * 0.9, 0.35, 'transform="translate(0.5 0.6)"')


# ================= T-SHIRTS AND A THOBE =================

TEE = ('M-5,-13 Q0,-10 5,-13 L11,-12 Q15,-10.5 17.5,-6 L13.5,-2.5 L10,-5 Q10.5,4 10.5,14 '
       'Q0,15.2 -10.5,14 Q-10.5,4 -10,-5 L-13.5,-2.5 L-17.5,-6 Q-15,-10.5 -11,-12 Z')
HOODIE = ('M-5.5,-12.5 Q0,-9.5 5.5,-12.5 L11,-11.5 Q15,-10 16,-5 L17.2,9 Q15.4,10.4 13,9.6 L11,-2 Q11,6 10.8,14 '
          'Q0,15.2 -10.8,14 Q-11,6 -11,-2 L-13,9.6 Q-15.4,10.4 -17.2,9 L-16,-5 Q-15,-10 -11,-11.5 Z')


def tee(a, col, rot, print_fn=None, shape=TEE, collar=True):
    def d(s, under):
        if under:
            s.path(shape, shade(col, 0.6), None)
            return
        s.path(shape, fill_grad(s, col), ink(col))
        if print_fn:
            s.clip_open(shape)
            print_fn(s)
            s.clip_close()
        if collar:
            s.path('M-5,-13 Q0,-14.6 5,-13 Q0,-10.4 -5,-13 Z', shade(col, 0.62), ink(col))
            s.path('M-5,-13 Q0,-9.6 5,-13', 'none', shade(col, 0.86), 1.3)
        s.path('M16.9,-6.6 L13.1,-3.1', 'none', shade(col, 0.8), 0.6)
        s.path('M-16.9,-6.6 L-13.1,-3.1', 'none', shade(col, 0.8), 0.6)
        s.path('M-10.2,12.6 Q0,13.8 10.2,12.6', 'none', shade(col, 0.8), 0.5, 1, 'stroke-dasharray="1.2 0.9"')
        crease(s, 'M-7,2 Q-2,0 4,3.4', col)
        crease(s, 'M1,8.5 Q5,7 8.6,9', col)
        crease(s, 'M-9,-3 Q-7,-1 -7.5,2', col, 0.6)
    lying(a, rot, d, (19, 8))


@item('shirt', 'shirt_jersey')
def _(a):
    def stripes(s):
        for x in (-9, -3, 3, 9):
            s.poly([(x - 1.4, -16), (x + 1.4, -16), (x + 1.4, 16), (x - 1.4, 16)], '#ffffff', None, op=0.9)
        s.poly([(-2.6, -4), (2.6, -4), (2.6, 4.5), (-2.6, 4.5)], '#ffd23f', ink('#ffd23f'), 0.5)
        s.poly([(-1.3, -2.6), (1.3, -2.6), (1.3, 3.2), (-1.3, 3.2)], '#1f9d55', None)
    tee(a, '#1f9d55', 18, stripes)


@item('shirt', 'shirt_rainbow')
def _(a):
    def rainbow(s):
        for k, c in enumerate(['#e94e4e', '#f6a13a', '#f6d33a', '#58c27d', '#3a8fd8']):
            r = 7.5 - k * 1.2
            s.path(f'M{-r:.1f},2 A{r:.1f},{r:.1f} 0 0 1 {r:.1f},2', 'none', c, 1.2)
        s.ellipse(-6.5, 2.3, 2.2, 1.2, '#ffffff', None)
        s.ellipse(6.5, 2.3, 2.2, 1.2, '#ffffff', None)
    tee(a, '#2b2d36', -24, rainbow)


@item('shirt', 'shirt_white')
def _(a):
    def heart(s):
        s.path('M5.5,-4 c-2.6,-2 -3.2,-4.2 -1.6,-4.8 c1,-0.4 1.6,0.2 1.6,0.9 c0,-0.7 0.6,-1.3 1.6,-0.9 c1.6,0.6 1,2.8 -1.6,4.8 Z', '#e94e6b', None)
        s.poly([(-16, 9), (16, 9), (16, 11), (-16, 11)], '#3a6fd8', None, op=0.85)
    tee(a, '#f6f3ec', -8, heart)


@item('shirt', 'shirt_hoodie')
def _(a):
    col = '#f08a3c'

    def extras(s):
        s.path('M-6,-1 L6,-1 L8,9 L-8,9 Z', shade(col, 0.9), ink(col), 0.5)
        s.path('M-6,-1 L-8,9', 'none', shade(col, 0.7), 0.5)
    tee(a, col, -60, extras, HOODIE, collar=False)

    # the hood lying behind the neck, and the drawstrings
    def hood(s, under):
        if under:
            return
        s.path('M-6.5,-12 Q-7,-18.5 0,-19 Q7,-18.5 6.5,-12 Q0,-9 -6.5,-12 Z', fill_grad(s, shade(col, 0.95)), ink(col))
        s.path('M-4.5,-12.5 Q0,-16.5 4.5,-12.5 Q0,-10.5 -4.5,-12.5 Z', shade(col, 0.6), ink(col), 0.5)
        for x in (-2, 2):
            s.path(f'M{x},-10.6 Q{x * 1.4:.1f},-6 {x * 0.8:.1f},-3', 'none', '#ffffff', 0.6)
            s.ellipse(x * 0.8, -2.8, 0.5, 0.7, '#d9d9d9', None)
    a.on_top(0, 0, 1.4, lambda s: hood(s, False), -60)


@item('shirt', 'shirt_thobe')
def _(a):
    thobe(a, 30)


def thobe(a, rot=0):
    col = '#fbfaf6'
    body = 'M-11,-15 L11,-15 Q12.4,0 11.6,16 Q0,17 -11.6,16 Q-12.4,0 -11,-15 Z'

    def d(s, under):
        if under:
            s.path(body, '#c9c3b5', None)
            return
        s.path(body, s.grad([(0, '#ffffff'), (1, '#e8e3d8')], 0, 0, 1, 1), '#9b927f')
        # the sleeves folded in along each side
        for sx in (-1, 1):
            s.path(f'M{sx * 6.5},-14.6 Q{sx * 7.4},0 {sx * 6.8},15.8', 'none', '#d7d0c2', 0.7)
        # standing collar and the buttoned front
        s.path('M-4,-15 Q0,-17.2 4,-15 L3.6,-12.6 Q0,-14.4 -3.6,-12.6 Z', '#f2eee6', '#9b927f', 0.5)
        s.line([(0, -13.8), (0, 1)], '#d7d0c2', 0.6)
        for y in (-10.5, -7, -3.5):
            s.ellipse(0.9, y, 0.7, 0.7, '#c9a13b', '#8a6a1a', 0.3)
        s.path('M3.5,-9 L7,-9', 'none', '#d7d0c2', 0.5)
        # folded in half
        s.path('M-11.8,3.2 Q0,4.4 11.8,3.2', 'none', '#c9c1b0', 0.8)
        s.path('M-11.6,3.9 Q0,5.1 11.6,3.9', 'none', '#ffffff', 0.7)
    lying(a, rot, d, (17, 9), 2.2)


# ================= SHEMAGH AND GHUTRA (folded) =================

def scarf(a, rot, base, pattern=None, border=None, fringe=None, w=26, h=18, agal=False):
    shape = f'M{-w / 2},{-h / 2} Q0,{-h / 2 - 0.8} {w / 2},{-h / 2} Q{w / 2 + 0.8},0 {w / 2},{h / 2} Q0,{h / 2 + 0.8} {-w / 2},{h / 2} Q{-w / 2 - 0.8},0 {-w / 2},{-h / 2} Z'

    def d(s, under):
        if under:
            s.path(shape, shade(base, 0.6), None)
            return
        s.path(shape, fill_grad(s, base, 1.06, 0.92), ink(base) if base != '#ffffff' else '#a79f92')
        s.clip_open(shape)
        if pattern:
            pattern(s, w, h)
        if border:
            for inset in (1.8, 3.2):
                s.poly([(-w / 2 + inset, -h / 2 + inset), (w / 2 - inset, -h / 2 + inset), (w / 2 - inset, h / 2 - inset), (-w / 2 + inset, h / 2 - inset)], 'none', border, 0.6, 0.9)
        # the folded-over top layer
        s.path(f'M{-w / 2},{-h / 2 + 5.5} Q0,{-h / 2 + 7} {w / 2},{-h / 2 + 5.5}', 'none', shade(base, 0.72), 0.8)
        s.path(f'M{-w / 2},{-h / 2 + 6.2} Q0,{-h / 2 + 7.7} {w / 2},{-h / 2 + 6.2}', 'none', '#ffffff', 0.8, 0.4)
        s.clip_close()
        if fringe:
            for k in range(int(w / 1.6)):
                x = -w / 2 + 0.8 + k * 1.6
                s.line([(x, h / 2 + 0.2), (x + 0.2, h / 2 + 2.2)], fringe, 0.55)
    lying(a, rot, d, (w * 0.62, h * 0.4), 1.6)
    if agal:
        def ring(s):
            for r_, c in ((9, '#1d1d22'), (6.8, '#1d1d22')):
                s.ellipse(0, -1, r_, r_ * 0.62, 'none', '#000000', 1.5)
                s.ellipse(0, -1, r_, r_ * 0.62, 'none', c, 1.0)
                s.ellipse(-r_ * 0.4, -1 - r_ * 0.5, r_ * 0.25, 0.3, '#ffffff', None, op=0.45)
            s.line([(5, 4.5), (8, 8.5)], '#1d1d22', 0.9)
            s.line([(6, 4.5), (9.5, 8)], '#1d1d22', 0.9)
        a.on_top(0, 0, 3.4, ring, rot)


def houndstooth(col, step=2.2):
    def pat(s, w, h):
        for i in range(int(w / step) + 2):
            for j in range(int(h / step) + 2):
                x, y = -w / 2 + i * step, -h / 2 + j * step
                if (i + j) % 2 == 0:
                    s.poly([(x, y), (x + step * 0.55, y), (x + step * 0.55, y + step * 0.55), (x, y + step * 0.55)], col, None)
                    s.poly([(x + step * 0.55, y + step * 0.2), (x + step * 0.85, y + step * 0.55), (x + step * 0.55, y + step * 0.55)], col, None)
    return pat


@item('shemagh', 'shemagh_red')
def _(a):
    scarf(a, 20, '#ffffff', houndstooth('#d9302f'), '#d9302f', '#d9302f')


@item('shemagh', 'shemagh_white')
def _(a):
    def weave(s, w, h):
        for k in range(-int(w), int(w), 2):
            s.line([(k, -h), (k + h, h)], '#e9e4da', 0.35)
    scarf(a, -35, '#ffffff', weave, '#e3ddd0', None)


@item('shemagh', 'shemagh_agal')
def _(a):
    def weave(s, w, h):
        for k in range(-int(w), int(w), 2):
            s.line([(k, -h), (k + h, h)], '#e9e4da', 0.35)
    scarf(a, 60, '#ffffff', weave, None, None, agal=True)


@item('shemagh', 'shemagh_black')
def _(a):
    scarf(a, -70, '#ffffff', houndstooth('#26262c'), '#26262c', '#26262c')


# ================= SHEILAS (folded head scarves) =================

def sheila(a, col, rot, edge=None, dots=None, sheen=True):
    w, h = 24, 17
    shape = (f'M{-w / 2},{-h / 2} Q0,{-h / 2 - 1.4} {w / 2},{-h / 2} Q{w / 2 + 2},{h * 0.1} {w / 2 - 1},{h / 2} '
             f'Q{w / 4},{h / 2 + 1.6} 0,{h / 2 - 0.4} Q{-w / 4},{h / 2 + 1.6} {-w / 2},{h / 2} Q{-w / 2 - 1.4},0 {-w / 2},{-h / 2} Z')

    def d(s, under):
        if under:
            s.path(shape, shade(col, 0.55), None)
            return
        s.path(shape, fill_grad(s, col, 1.18, 0.86), ink(col))
        s.clip_open(shape)
        # a corner folded back over the top, and soft gathers
        s.path(f'M{w / 2 - 9},{-h / 2} L{w / 2 + 1},{-h / 2} L{w / 2},{-h / 2 + 8} Z', shade(col, 1.12), ink(col), 0.5)
        for x in (-7, -2, 3):
            crease(s, f'M{x},{-h / 2 + 2} Q{x + 2},0 {x},{h / 2 - 2}', col, 0.6)
        if sheen:
            s.path(f'M{-w / 2 + 2},{-h / 2 + 3} Q-3,{-h / 2 + 1} 2,{-h / 2 + 4}', 'none', '#ffffff', 1.6, 0.25)
        if dots:
            for k in range(9):
                s.ellipse(-w / 2 + 2 + k * 2.6, h / 2 - 2.2 - (k % 2) * 0.6, 0.55, 0.55, dots, None)
        s.clip_close()
        if edge:
            s.path(shape, 'none', edge, 0.7, 0.9, 'stroke-dasharray="0.8 0.6"')
    lying(a, rot, d, (15, 7), 1.1)


@item('sheila', 'sheila_black')
def _(a):
    sheila(a, '#25252b', 15, '#c9a13b', '#c9a13b')


@item('sheila', 'sheila_rose')
def _(a):
    sheila(a, '#e7a3b3', -30, '#ffffff')


@item('sheila', 'sheila_sand')
def _(a):
    sheila(a, '#d6c19c', 60, None, '#ffffff')


@item('sheila', 'sheila_navy')
def _(a):
    sheila(a, '#2c3e6f', -70, '#8fb3ff', '#8fb3ff')


# ================= SNEAKERS (a three-quarter side view) =================

def sneaker(a, upper, sole='#ffffff', accent='#e94e4e', laces='#ffffff', high=False, flip=False, toe=None):
    def draw(s):
        s.shadow(15, 3.4, 0.5, 0.4, 0.18)
        heel_top = -22 if high else -15.6
        s.path('M-14,-0.4 Q-14.8,-3.2 -12,-3.4 L11,-3.6 Q15.8,-3.8 15.4,-1.4 Q15,0.8 11,0.8 L-11.6,0.8 Q-14,0.8 -14,-0.4 Z',
               s.grad([(0, '#ffffff'), (1, shade(sole, 0.86))], 0, 0, 0, 1), ink(sole) if sole != '#ffffff' else '#8f8676')
        s.path('M-13.8,-1.4 Q0,-1.8 15.1,-1.9', 'none', shade(sole, 0.8) if sole != '#ffffff' else '#cfc8ba', 0.6)
        up = (f'M-13,-3.2 Q-14.6,{heel_top + 3} -12.2,{heel_top} Q-10,{heel_top - 1.2} -7.6,{heel_top - 0.2} '
              f'Q-4.6,-13.8 -1,-14 L6,-11.4 Q13,-9.2 15,-3.6 Z')
        s.path(up, s.grad([(0, shade(upper, 1.14)), (1, shade(upper, 0.86))], 0, 0, 0.3, 1), ink(upper))
        s.clip_open(up)
        s.path('M7.4,-3.6 Q8.6,-10.4 12.8,-8.6 Q15.6,-6.6 15.2,-3.6 Z', toe or shade(upper, 1.1), ink(upper), 0.5)
        s.path(f'M-12.4,-6.4 Q-4,-4.4 5,-10.6', 'none', accent, 2.1)
        s.path(f'M-12.4,-6.4 Q-4,-4.4 5,-10.6', 'none', '#ffffff', 0.4, 0.5)
        s.path('M-13.4,-4.4 Q0,-4.8 14.8,-4.8', 'none', shade(upper, 0.7), 0.4, 1, 'stroke-dasharray="0.9 0.7"')
        s.clip_close()
        # the opening, padded collar and tongue
        s.ellipse(-9.8, heel_top + 0.1, 3.6, 1.3, '#3a2a22', ink(upper), 0.6)
        s.path(f'M-2.8,-13.9 Q-3.4,-17.8 0.6,-17 Q1.8,-15.4 1.2,-13.4 Z', shade(upper, 1.05), ink(upper), 0.5)
        if high:
            s.ellipse(-12.6, heel_top + 5, 1.6, 1.6, shade(upper, 0.8), ink(upper), 0.4)
            s.ellipse(-12.6, heel_top + 5, 0.6, 0.6, '#ffffff', None)
        # laces
        for k in range(4):
            x = -1.2 + k * 2.1
            y = -13.6 + k * 0.8
            s.line([(x - 0.9, y + 0.5), (x + 1.2, y - 0.7)], ink(laces) if laces == '#ffffff' else ink(laces), 1.3)
            s.line([(x - 0.9, y + 0.5), (x + 1.2, y - 0.7)], laces, 0.8)
        s.path(f'M-12.2,{heel_top + 2} Q-8,{heel_top + 3.6} -3,-13.2', 'none', '#ffffff', 0.7, 0.5)
    a.group(draw, 'matrix(-1 0 0 1 0 0)' if flip else 'matrix(1 0 0 1 0 0)')


@item('sneaker', 'sneaker_white')
def _(a):
    sneaker(a, '#f4f2ee', accent='#3a6fd8', laces='#ffffff')


@item('sneaker', 'sneaker_red')
def _(a):
    sneaker(a, '#e2463f', accent='#ffffff', flip=True, toe='#f4f2ee')


@item('sneaker', 'sneaker_black')
def _(a):
    sneaker(a, '#33343c', accent='#3fd08a', laces='#ffffff', high=True)


@item('sneaker', 'sneaker_blue')
def _(a):
    sneaker(a, '#3c84de', sole='#ffd23f', accent='#ffd23f', flip=True)


# ================= GAME CONTROLLERS (lying flat) =================

PAD = ('M-7,-5 Q0,-6.6 7,-5 Q10.6,-4.6 11.2,-1 L12.4,5 Q12.8,7.8 10.4,8.1 Q8.6,8.3 7.4,6.1 L5.4,3 Q0,2.2 -5.4,3 '
       'L-7.4,6.1 Q-8.6,8.3 -10.4,8.1 Q-12.8,7.8 -12.4,5 L-11.2,-1 Q-10.6,-4.6 -7,-5 Z')


def controller(a, col, rot, btns=('#58c27d', '#e94e6b', '#3a8fd8', '#ffd23f'), stick='#2a2b31', camo=None):
    def d(s, under):
        if under:
            s.path(PAD, shade(col, 0.55), None)
            return
        s.path(PAD, fill_grad(s, col, 1.16, 0.86), ink(col))
        if camo:
            s.clip_open(PAD)
            for (x, y, rx, ry, c) in camo:
                s.ellipse(x, y, rx, ry, c, None)
            s.clip_close()
        s.path('M-9,-4.4 Q0,-6.2 9,-4.4', 'none', '#ffffff', 0.7, 0.45)
        # d-pad
        dcol = '#2a2b31' if col != '#2a2b31' else '#4a4c55'
        s.path('M-8.4,-2.6 L-7.2,-2.6 L-7.2,-1.4 L-6,-1.4 L-6,-0.2 L-7.2,-0.2 L-7.2,1 L-8.4,1 L-8.4,-0.2 L-9.6,-0.2 L-9.6,-1.4 L-8.4,-1.4 Z', dcol, None)
        # face buttons
        for (x, y), c in zip([(7.8, -2.6), (9.2, -1.2), (6.4, -1.2), (7.8, 0.2)], btns):
            s.ellipse(x, y, 0.75, 0.75, c, ink(c), 0.35)
            s.ellipse(x - 0.2, y - 0.25, 0.25, 0.2, '#ffffff', None, op=0.7)
        # thumbsticks
        for x in (-3.6, 3.6):
            s.ellipse(x, 1.9, 1.9, 1.9, shade(col, 0.7), ink(col), 0.4)
            s.ellipse(x, 1.7, 1.4, 1.4, stick, None)
            s.ellipse(x - 0.4, 1.3, 0.5, 0.4, '#ffffff', None, op=0.35)
        s.path('M-1.6,-2.6 L-0.6,-2.6 M0.6,-2.6 L1.6,-2.6', 'none', shade(col, 0.6), 0.6)
        s.ellipse(0, -0.6, 0.9, 0.9, '#9ad7f0' if col != '#f4f2ee' else '#3a8fd8', None, op=0.9)
    lying(a, rot, d, (13, 6), 2.6)


@item('controller', 'pad_black')
def _(a):
    controller(a, '#2a2b31', 20)


@item('controller', 'pad_white')
def _(a):
    controller(a, '#f4f2ee', -35, stick='#3a3b44')


@item('controller', 'pad_red')
def _(a):
    controller(a, '#d8332e', 60, btns=('#ffffff', '#ffffff', '#ffffff', '#ffffff'))


@item('controller', 'pad_camo')
def _(a):
    camo = [(-8, -2, 3, 2, '#4f6b34'), (2, -4, 3.5, 1.6, '#3c5228'), (8, 3, 3, 2.4, '#8a7a4a'), (-4, 4, 2.6, 1.8, '#3c5228'), (5, 0, 2, 1.4, '#8a7a4a')]
    controller(a, '#6b8a46', -75, camo=camo)


# ================= GLASSES (folded, standing on their frames) =================

def glasses(a, frame, tint, shape='round', thick=1.1, temple=None, tint_op=0.55):
    temple = temple or frame
    a.shadow(12, 2.6, 0, 0.3, 0.16)
    # folded arms behind the lenses
    for d in ('M-11,-5.4 Q-2,-11.6 8,-10.6', 'M11,-5.4 Q2,-12.4 -8,-11.6'):
        a.path(d, 'none', ink(temple), thick + 0.7)
        a.path(d, 'none', temple, thick)
    lenses = []
    for cx in (-5.9, 5.9):
        if shape == 'round':
            dd = f'M{cx - 4.9},-5.2 A4.9,4.6 0 1 0 {cx + 4.9},-5.2 A4.9,4.6 0 1 0 {cx - 4.9},-5.2 Z'
        elif shape == 'square':
            dd = f'M{cx - 4.8},-9 Q{cx},-9.6 {cx + 4.8},-9 Q{cx + 5.2},-5 {cx + 4.4},-1.6 Q{cx},-0.8 {cx - 4.4},-1.6 Q{cx - 5.2},-5 {cx - 4.8},-9 Z'
        elif shape == 'cat':
            o = 1 if cx > 0 else -1
            dd = (f'M{cx - 4.6 * o},-8.6 Q{cx},-9.4 {cx + 5.4 * o},-10.6 Q{cx + 5 * o},-4 {cx + 2.4 * o},-1.8 '
                  f'Q{cx - 2.6 * o},-0.8 {cx - 4.6 * o},-4 Z')
        else:  # aviator
            o = 1 if cx > 0 else -1
            dd = (f'M{cx - 4.4 * o},-9.2 L{cx + 4.8 * o},-9.4 Q{cx + 5.6 * o},-5.6 {cx + 3 * o},-1.6 '
                  f'Q{cx},-0.4 {cx - 3.4 * o},-3 Q{cx - 5 * o},-6 {cx - 4.4 * o},-9.2 Z')
        lenses.append((cx, dd))
    for cx, dd in lenses:
        g = a.grad([(0, shade(tint, 1.3)), (1, tint)], 0, 0, 0.6, 1)
        a.path(dd, g, None, op=tint_op)
        a.path(dd, 'none', ink(frame), thick + 0.7)
        a.path(dd, 'none', frame, thick)
        a.path(f'M{cx - 2.6},-7.4 L{cx - 0.6},-8.6', 'none', '#ffffff', 0.8, 0.85)
        a.path(f'M{cx + 1.6},-3 L{cx + 2.6},-3.8', 'none', '#ffffff', 0.6, 0.6)
    a.path('M-1.6,-6.6 Q0,-8.4 1.6,-6.6', 'none', ink(frame), thick + 0.6)
    a.path('M-1.6,-6.6 Q0,-8.4 1.6,-6.6', 'none', frame, thick * 0.9)
    for x in (-10.9, 10.9):
        a.ellipse(x, -6, 0.6, 0.9, shade(frame, 1.2), None)


@item('glasses', 'glasses_round')
def _(a):
    glasses(a, '#2b2d36', '#cfeaf5', 'round', tint_op=0.45)


@item('glasses', 'glasses_sun')
def _(a):
    glasses(a, '#1d1d22', '#2b2d40', 'square', 1.5, tint_op=0.92)


@item('glasses', 'glasses_blue')
def _(a):
    glasses(a, '#3a7fe0', '#bfe3ff', 'cat', 1.3, tint_op=0.5)


@item('glasses', 'glasses_gold')
def _(a):
    glasses(a, '#d9a43a', '#7a4a20', 'aviator', 0.7, tint_op=0.75)


@item('glasses', 'glasses_case')
def _(a):
    col = '#2c4f8f'
    a.shadow(11, 4.5)
    a.rbox(-8, -3.2, 0, 16, 6.4, 5.6, col, r=3)
    p0, p1 = P(-7.6, 3.2, 3), P(7.6, 3.2, 3)
    a.line([p0, p1], shade(col, 0.6), 0.6)
    a.line([(p0[0], p0[1] + 0.6), (p1[0], p1[1] + 0.6)], '#ffffff', 0.5, 0.35)
    c = P(0, 3.2, 3)
    a.ellipse(c[0], c[1], 1.4, 0.8, '#d9a43a', ink('#d9a43a'), 0.4)


# ================= BOOKS =================

def book(a, cover, w=15, d=21, t=3, design=None):
    """A closed book lying flat: hard covers a little bigger than the pages, spine facing the viewer's left."""
    a.shadow(w * 0.95, d * 0.42)
    x, y = -w / 2, -d / 2
    a.box(x, y, 0, w, d, 0.45, cover, bevel=False)
    a.box(x + 0.2, y + 0.1, 0.45, w - 0.9, d - 0.8, t - 0.9, '#f7f0dc', top='#f7f0dc', left='#efe4c8', right='#f3ead2', bevel=False)
    for k in range(1, 4):
        z = 0.45 + k * (t - 0.9) / 4
        a.line3([(x + w - 0.7, y + 0.4, z), (x + w - 0.7, y + d - 0.7, z)], '#d4c6a2', 0.25)
    a.box(x, y, t - 0.45, w, d, 0.45, cover, top=shade(cover, 1.1))
    # the rounded spine along the side nearest the viewer
    a.face([(x, y + d, 0), (x + w, y + d, 0), (x + w, y + d, t), (x, y + d, t)],
           a.grad([(0, shade(cover, 1.05)), (1, shade(cover, 0.8))], 0, 0, 0, 1))
    for f in (0.22, 0.78):
        a.line3([(x + w * f, y + d + 0.02, 0.3), (x + w * f, y + d + 0.02, t - 0.3)], shade(cover, 0.7), 0.35)
    if design:
        a.on_top(x, y, t, design)


@item('book', 'book_red')
def _(a):
    def d(s):
        s.poly([(3, 4), (12, 4), (12, 9), (3, 9)], '#f2c94c', ink('#f2c94c'), 0.4)
        s.line([(4.5, 6), (10.5, 6)], '#8a2a22', 0.6)
        s.line([(4.5, 7.5), (8.5, 7.5)], '#8a2a22', 0.6)
        s.line([(1.2, 0.8), (1.2, 20.2)], '#f2c94c', 0.6)
    book(a, '#cf3a34', design=d)


@item('book', 'book_blue')
def _(a):
    def d(s):
        s.ellipse(9, 11, 4.4, 4.4, '#f6d33a', ink('#f6d33a'), 0.4)
        s.ellipse(9, 11, 6.4, 1.6, 'none', '#ffffff', 0.5, 0.9)
        for (x, y) in ((4, 4), (13, 6), (5, 17), (12.5, 17.5)):
            s.ellipse(x, y, 0.5, 0.5, '#ffffff', None)
    book(a, '#2f5bb8', 14, 20, 2.6, d)


@item('book', 'book_green')
def _(a):
    def d(s):
        cx, cy = 7.5, 10.5
        pts = []
        for k in range(16):
            r = 5 if k % 2 == 0 else 3.4
            t = math.radians(k * 22.5)
            pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
        s.poly(pts, 'none', '#e8c35a', 0.6)
        s.ellipse(cx, cy, 2, 2, '#e8c35a', None)
        s.poly([(1.5, 1.5), (13.5, 1.5), (13.5, 19.5), (1.5, 19.5)], 'none', '#e8c35a', 0.5)
    book(a, '#1f7a4c', 15, 21, 3.6, d)


@item('book', 'book_comic')
def _(a):
    def d(s):
        pts = []
        for k in range(18):
            r = 6 if k % 2 == 0 else 3.6
            t = math.radians(k * 20)
            pts.append((7.5 + r * math.cos(t), 11 + r * math.sin(t)))
        s.poly(pts, '#e94e4e', ink('#e94e4e'), 0.4)
        s.poly([(1, 1), (14, 1), (14, 4.5), (1, 4.5)], '#2f5bb8', None)
        s.ellipse(7.5, 11, 2, 2, '#ffffff', None)
    book(a, '#f6c33a', 15, 22, 1.4, d)


# ================= A VOLLEYBALL AND A BAG OF CHIPS =================

@item('ball', 'ball_volley')
def _(a):
    r = 10.5
    a.shadow(r * 0.95, r * 0.3, op=0.18)
    a.sphere(0, -r, r, '#fbf8ef')
    circle = f'M{-r},{-r} A{r},{r} 0 1 0 {r},{-r} A{r},{r} 0 1 0 {-r},{-r} Z'
    a.clip_open(circle)
    for ang, col in ((0, '#f6c33a'), (120, '#3a7fe0'), (240, '#fbf8ef')):
        t = math.radians(ang)
        cx, cy = math.cos(t) * r * 0.9, -r + math.sin(t) * r * 0.9
        a.path(f'M0,{-r} Q{cx * 0.4 + math.sin(t) * 6:.1f},{-r + (cy + r) * 0.4 - math.cos(t) * 6:.1f} {cx * 1.4:.1f},{-r + (cy + r) * 1.4:.1f}', 'none', ink('#3a7fe0'), 5.4)
        a.path(f'M0,{-r} Q{cx * 0.4 + math.sin(t) * 6:.1f},{-r + (cy + r) * 0.4 - math.cos(t) * 6:.1f} {cx * 1.4:.1f},{-r + (cy + r) * 1.4:.1f}', 'none', col, 4.4)
    gid = a.uid('rg')
    a.defs.append(f'<radialGradient id="{gid}" cx="0.35" cy="0.3" r="0.8"><stop offset="0" stop-color="#ffffff" stop-opacity="0.5"/>'
                  f'<stop offset="0.6" stop-color="#ffffff" stop-opacity="0"/><stop offset="1" stop-color="#3a2a1a" stop-opacity="0.3"/></radialGradient>')
    a.ellipse(0, -r, r, r, f'url(#{gid})', None)
    a.clip_close()
    a.ellipse(0, -r, r, r, 'none', ink('#3a7fe0'))


@item('snack', 'snack_chips')
def _(a):
    col = '#e8483a'
    a.shadow(11, 4.5)

    def bag(s):
        body = 'M-8,-13 Q0,-14.4 8,-13 Q10.4,-3 8.6,8 Q0,9.6 -8.6,8 Q-10.4,-3 -8,-13 Z'
        s.path(body, s.grad([(0, shade(col, 1.2)), (0.5, col), (1, shade(col, 0.8))], 0, 0, 1, 0.3), ink(col))
        for y0, y1 in ((-13, -14.6), (8, 9.8)):
            pts = []
            for k in range(13):
                x = -8.4 + k * 1.4
                pts.append((x, y1 if k % 2 else y0))
            s.line(pts, ink(col), 0.5)
            s.poly(pts + [(8.4, y0), (-8.4, y0)], shade(col, 0.85), None, op=0.8)
        s.ellipse(0, -2, 5, 5, '#ffd23f', ink('#ffd23f'), 0.5)
        s.path('M-3,-2.4 Q0,-5.4 3,-2 Q0,0.6 -3,-2.4 Z', '#f6b03a', ink('#f6b03a'), 0.4)
        s.poly([(-8.8, 3), (8.8, 3), (8.6, 5.4), (-8.6, 5.4)], '#ffd23f', None, op=0.9)
        s.path('M-6,-11 Q-7.4,-3 -6.2,5', 'none', '#ffffff', 1.4, 0.35)
    a.group(bag, 'matrix(0.94 0.34 -0.34 0.94 0 -2)')


# ================= CAPS (three-quarter view, peak to one side) =================

def cap(a, col, brim=None, logo=None, flip=False, button=None):
    brim = brim or col

    def draw(s):
        s.shadow(14, 3.6, 1.5, 0.6, 0.18)
        # the peak, sticking out toward the viewer's right
        pk = 'M3,-2.6 Q11,-6.4 17.4,-2.8 Q17.6,1.4 10,2.2 Q4,2 2,-0.4 Z'
        s.path(pk, s.grad([(0, shade(brim, 1.15)), (1, shade(brim, 0.82))], 0, 0, 1, 1), ink(brim))
        s.path('M4,-0.6 Q10,1.2 16.6,-1.6', 'none', shade(brim, 0.72), 0.5)
        s.path('M6,-3.4 Q11,-5.2 15.4,-3.4', 'none', '#ffffff', 0.7, 0.45)
        # the crown
        crown = 'M-12.4,-0.6 Q-13.4,-14 -2.4,-16.2 Q9.4,-17 10.6,-3.6 Q8.6,0.8 -1.6,1 Q-10,1.2 -12.4,-0.6 Z'
        gid = s.uid('rg')
        s.defs.append(f'<radialGradient id="{gid}" cx="0.35" cy="0.25" r="0.9"><stop offset="0" stop-color="{shade(col, 1.3)}"/>'
                      f'<stop offset="0.55" stop-color="{col}"/><stop offset="1" stop-color="{shade(col, 0.72)}"/></radialGradient>')
        s.path(crown, f'url(#{gid})', ink(col))
        s.clip_open(crown)
        for d in ('M-1.8,-16 Q-7.6,-9 -6.6,1', 'M-1.8,-16 Q3.6,-9 4.6,0.6', 'M-1.8,-16 Q-12,-10 -12.6,-2'):
            s.path(d, 'none', shade(col, 0.72), 0.55)
        s.path('M-12.6,-1.6 Q-1,0.6 10.6,-3.8', 'none', shade(col, 0.66), 1.2)
        if logo:
            logo(s)
        s.path('M-9.6,-9.4 Q-7,-14.2 -2,-15', 'none', '#ffffff', 1.1, 0.4)
        s.clip_close()
        for (x, y) in ((-8.4, -9.6), (2.6, -11)):
            s.ellipse(x, y, 0.55, 0.4, shade(col, 0.55), None)
        b = button or col
        s.ellipse(-1.8, -16.2, 1.5, 0.8, shade(b, 0.95), ink(b), 0.5)
    a.group(draw, 'matrix(-1 0 0 1 0 0)' if flip else 'matrix(1 0 0 1 0 0)')


@item('cap', 'cap_red')
def _(a):
    def logo(s):
        s.ellipse(-1.4, -7.6, 3.2, 3.2, '#ffffff', ink('#ffffff'), 0.4)
        s.path('M-3,-7.6 L-1.4,-9.4 L0.2,-7.6 L-1.4,-5.8 Z', '#d8332e', None)
    cap(a, '#d8332e', logo=logo)


@item('cap', 'cap_navy')
def _(a):
    def logo(s):
        s.path('M-3.4,-10 L0.6,-10 L-1.6,-4.6', 'none', '#f6c33a', 1.3)
    cap(a, '#22336e', brim='#f4f2ee', logo=logo, flip=True)


@item('cap', 'cap_black')
def _(a):
    def logo(s):
        s.path('M-4,-6 L-1.4,-9.6 L1.2,-6', 'none', '#3fd08a', 1.2)
    cap(a, '#2a2b31', logo=logo)


@item('cap', 'cap_green')
def _(a):
    def logo(s):
        for k in range(5):
            t = math.radians(k * 72 - 90)
            s.ellipse(-1.6 + math.cos(t) * 2.2, -8 + math.sin(t) * 2.2, 0.7, 0.7, '#ffd23f', None)
    cap(a, '#2f9a5e', brim='#ffd23f', logo=logo, flip=True, button='#ffd23f')


# a phone lying face down: its case, camera bump and a sticker
@item('phone', 'phone_flip')
def _(a):
    col = '#9ad7f0'

    def d(s, under):
        body = 'M-4,-8.4 Q-4,-9 -3.2,-9 L3.2,-9 Q4,-9 4,-8.2 L4,8.2 Q4,9 3.2,9 L-3.2,9 Q-4,9 -4,8.2 Z'
        if under:
            s.path(body, shade(col, 0.6), None)
            return
        s.path(body, fill_grad(s, col), ink(col))
        s.path('M-3.4,-8.4 L-0.4,-8.4 Q0,-8.4 0,-8 L0,-4.4 Q0,-4 -0.4,-4 L-3,-4 Q-3.4,-4 -3.4,-4.4 Z', '#2a2b31', None)
        for (x, y) in ((-2.4, -7.4), (-1.1, -7.4), (-2.4, -5.2)):
            s.ellipse(x, y, 0.55, 0.55, '#5a6a8a', '#11131a', 0.3)
        s.ellipse(0, 2.6, 2.4, 2.4, '#ffd23f', ink('#ffd23f'), 0.4)
        s.path('M-1,2.2 Q0,1.4 1,2.2', 'none', '#3a2a22', 0.4)
        s.ellipse(-0.8, 3.2, 0.3, 0.3, '#3a2a22', None)
        s.ellipse(0.8, 3.2, 0.3, 0.3, '#3a2a22', None)
        s.path('M-3.6,-2 L-3.6,7', 'none', '#ffffff', 0.6, 0.5)
    lying(a, -30, d, (9, 4.5), 1.0)
