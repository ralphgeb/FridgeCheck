"""A small toolkit for drawing Lamlim's art as isometric vector pictures (SVG), rendered to PNG.

Coordinates: x runs to the lower right, y to the lower left, z up. One unit is one point on screen.
Every shape gets a thin outline in a darker shade of its own colour, like hand-inked game art.
"""
import math, colorsys

C = math.cos(math.radians(30))


def P(x, y, z=0.0):
    return ((x - y) * C, (x + y) * 0.5 - z)


# ---------- colour ----------

def rgb(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hexc(r, g, b):
    return '#%02x%02x%02x' % tuple(max(0, min(255, int(round(v)))) for v in (r, g, b))


def shade(h, f):
    """f < 1 darkens (keeping colour rich), f > 1 lightens toward white."""
    r, g, b = [v / 255 for v in rgb(h)]
    hh, l, s = colorsys.rgb_to_hls(r, g, b)
    if f < 1:
        l = l * f
        s = min(1, s * (1 + (1 - f) * 0.35))
        hh = (hh - (1 - f) * 0.02) % 1        # shadows drift slightly toward warm/red
    else:
        l = l + (1 - l) * (f - 1)
    r, g, b = colorsys.hls_to_rgb(hh, l, s)
    return hexc(r * 255, g * 255, b * 255)


def ink(h):
    """The outline colour for a fill: much darker, a little warm."""
    r, g, b = rgb(shade(h, 0.42))
    br, bg_, bb = rgb('#3a2418')
    return hexc(r * 0.55 + br * 0.45, g * 0.55 + bg_ * 0.45, b * 0.55 + bb * 0.45)


# ---------- the drawing ----------

class Art:
    def __init__(self):
        self.out = []
        self.defs = []
        self.n = 0
        self.lw = 1.3
        self.auto = False          # give every flat colour a soft light-to-shade gradient (items)
        self._gc = {}

    def soft_fill(self, fill):
        if not self.auto or not isinstance(fill, str) or not fill.startswith('#') or len(fill) != 7:
            return fill
        if fill not in self._gc:
            self._gc[fill] = self.grad([(0, shade(fill, 1.13)), (0.55, fill), (1, shade(fill, 0.86))], 0.15, 0, 0.85, 1)
        return self._gc[fill]

    def uid(self, p='g'):
        self.n += 1
        return f'{p}{self.n}'

    def raw(self, s):
        self.out.append(s)

    def path(self, d, fill='none', stroke=None, sw=None, op=1, extra=''):
        fill = self.soft_fill(fill)
        st = f' stroke="{stroke}" stroke-width="{sw or self.lw}" stroke-linejoin="round" stroke-linecap="round"' if stroke else ''
        o = f' opacity="{op}"' if op != 1 else ''
        self.out.append(f'<path d="{d}" fill="{fill}"{st}{o} {extra}/>')

    def poly(self, pts, fill, stroke='auto', sw=None, op=1):
        d = 'M' + ' L'.join(f'{x:.2f},{y:.2f}' for x, y in pts) + ' Z'
        if stroke == 'auto':
            stroke = ink(fill) if fill not in ('none',) and not fill.startswith('url') else None
        self.path(d, fill, stroke, sw, op)

    def face(self, pts3, fill, stroke='auto', sw=None, op=1):
        self.poly([P(*p) for p in pts3], fill, stroke, sw, op)

    def line(self, pts, color, sw=None, op=1, dash=None):
        d = 'M' + ' L'.join(f'{x:.2f},{y:.2f}' for x, y in pts)
        extra = f'stroke-dasharray="{dash}"' if dash else ''
        self.path(d, 'none', color, sw, op, extra)

    def line3(self, pts3, color, sw=None, op=1, dash=None):
        self.line([P(*p) for p in pts3], color, sw, op, dash)

    def ellipse(self, cx, cy, rx, ry, fill, stroke='auto', sw=None, op=1, rot=0):
        if stroke == 'auto':
            stroke = ink(fill) if not fill.startswith('url') and fill != 'none' else None
        st = f' stroke="{stroke}" stroke-width="{sw or self.lw}"' if stroke else ''
        o = f' opacity="{op}"' if op != 1 else ''
        t = f' transform="rotate({rot} {cx:.2f} {cy:.2f})"' if rot else ''
        fill = self.soft_fill(fill) if rx > 1.2 else fill
        self.out.append(f'<ellipse cx="{cx:.2f}" cy="{cy:.2f}" rx="{rx:.2f}" ry="{ry:.2f}" fill="{fill}"{st}{o}{t}/>')

    def grad(self, stops, x1=0, y1=0, x2=1, y2=0):
        gid = self.uid('lg')
        s = ''.join(f'<stop offset="{o}" stop-color="{c}"/>' for o, c in stops)
        self.defs.append(f'<linearGradient id="{gid}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">{s}</linearGradient>')
        return f'url(#{gid})'

    def clip_open(self, d):
        """Start a group that only shows inside path d (close it with clip_close)."""
        cid = self.uid('cp')
        self.defs.append(f'<clipPath id="{cid}"><path d="{d}"/></clipPath>')
        self.out.append(f'<g clip-path="url(#{cid})">')

    def clip_close(self):
        self.out.append('</g>')

    # --- planes: draw flat 2D pictures onto a face of the 3D world ---
    def on_left(self, x0, y0, z0, fn):
        """A plane facing lower-left (constant y). u runs along +x, v runs downward (-z). Origin at (x0,y0,z0)."""
        ox, oy = P(x0, y0, z0)
        self._plane(f'matrix({C:.5f} 0.5 0 1 {ox:.2f} {oy:.2f})', fn)

    def on_right(self, x0, y0, z0, fn):
        """A plane facing lower-right (constant x). u runs along -y, v downward."""
        ox, oy = P(x0, y0, z0)
        self._plane(f'matrix({C:.5f} -0.5 0 1 {ox:.2f} {oy:.2f})', fn)

    def on_top(self, x0, y0, z0, fn, rot=0):
        """The horizontal plane at height z0. u along +x, v along +y (both in world units)."""
        ox, oy = P(x0, y0, z0)
        a = math.radians(rot)
        ux = (C * math.cos(a) - C * math.sin(a), 0.5 * math.cos(a) + 0.5 * math.sin(a))
        vx = (-C * math.cos(a) - C * math.sin(a), 0.5 * math.cos(a) - 0.5 * math.sin(a))
        # u axis = R(rot) applied to x-axis, projected
        ux = P(math.cos(a), math.sin(a), 0)
        vx = P(-math.sin(a), math.cos(a), 0)
        self._plane(f'matrix({ux[0]:.5f} {ux[1]:.5f} {vx[0]:.5f} {vx[1]:.5f} {ox:.2f} {oy:.2f})', fn)

    def _plane(self, tr, fn):
        sub = Art()
        sub.n = self.n + 1000
        sub.lw = self.lw
        sub.auto = self.auto
        fn(sub)
        self.n = sub.n
        self.defs += sub.defs
        self.out.append(f'<g transform="{tr}">' + ''.join(sub.out) + '</g>')

    def group(self, fn, tr):
        sub = Art(); sub.n = self.n + 1000; sub.lw = self.lw; sub.auto = self.auto
        fn(sub)
        self.n = sub.n; self.defs += sub.defs
        self.out.append(f'<g transform="{tr}">' + ''.join(sub.out) + '</g>')

    # ---------- solids ----------
    def box(self, x, y, z, w, d, h, col, top=None, left=None, right=None, sw=None, bevel=True):
        """An axis-aligned box from (x,y,z) with size w (x) d (y) h (z).
        Faces get a soft top-to-bottom shading and the edges facing the light a thin bright rim, like painted game art."""
        top = top or shade(col, 1.12)
        left = left or col
        right = right or shade(col, 0.8)
        lf = self.grad([(0, shade(left, 1.08)), (1, shade(left, 0.94))], 0, 0, 0, 1) if h > 4 else left
        rf = self.grad([(0, shade(right, 1.06)), (1, shade(right, 0.92))], 0, 0, 0, 1) if h > 4 else right
        self.face([(x, y + d, z), (x + w, y + d, z), (x + w, y + d, z + h), (x, y + d, z + h)], lf, ink(col), sw)
        self.face([(x + w, y, z), (x + w, y + d, z), (x + w, y + d, z + h), (x + w, y, z + h)], rf, ink(col), sw)
        self.face([(x, y, z + h), (x + w, y, z + h), (x + w, y + d, z + h), (x, y + d, z + h)], top, ink(col), sw)
        if bevel and min(w, d) > 2.5:
            e = min(1.4, min(w, d) * 0.12)
            hl = shade(top, 1.6)
            lw = (sw or self.lw) * 1.3
            self.line3([(x + e, y + d - e, z + h), (x + w - e, y + d - e, z + h), (x + w - e, y + e, z + h)], hl, lw, 0.85)
            if h > 3:
                e2 = min(1.2, w * 0.1)
                self.line3([(x + w - e2, y + d, z + h - e2), (x + w - e2, y + d, z + min(h * 0.55, h - e2))], hl, lw * 0.8, 0.45)
                self.line3([(x + e2, y + d, z + h - e2 * 0.8), (x + w - e2, y + d, z + h - e2 * 0.8)], hl, lw * 0.8, 0.35)

    def rbox(self, x, y, z, w, d, h, col, r=3, top=None, sw=None, steps=5):
        """A box with rounded vertical edges (looks soft and plastic)."""
        top = top or shade(col, 1.12)
        pts = rounded_rect(x, y, w, d, r, steps)
        # side: lower outline of top shape extruded
        side_pts = [p for p in pts]
        tops = [P(px, py, z + h) for px, py in pts]
        bots = [P(px, py, z) for px, py in pts]
        # silhouette: take the convex outline of tops+bots
        hull = convex_hull(tops + bots)
        g = self.grad([(0, shade(col, 1.0)), (0.55, col), (1, shade(col, 0.72))])
        self.poly(hull, g, ink(col), sw)
        self.poly(tops, top, ink(col), sw)

    def cyl(self, x, y, z, r, h, col, top=None, sw=None, ry_scale=1.0):
        """A vertical cylinder standing at (x,y,z)."""
        top = top or shade(col, 1.12)
        cx, cy = P(x, y, z)
        rx, ry = r * math.sqrt(2) * C, r * math.sqrt(2) * 0.5 * ry_scale
        g = self.grad([(0, shade(col, 1.08)), (0.35, col), (1, shade(col, 0.7))])
        d = (f'M{cx - rx:.2f},{cy - h:.2f} L{cx - rx:.2f},{cy:.2f} A{rx:.2f},{ry:.2f} 0 0 0 {cx + rx:.2f},{cy:.2f} '
             f'L{cx + rx:.2f},{cy - h:.2f} Z')
        self.path(d, g, ink(col), sw)
        if h > 2.5 and rx > 2:
            # a soft glint down the lit side
            u0, u1 = cx - rx * 0.62, cx - rx * 0.42
            self.path(f'M{u0:.2f},{cy - h + ry * 0.9:.2f} L{u1:.2f},{cy - h + ry * 0.98:.2f} L{u1:.2f},{cy + ry * 0.6:.2f} L{u0:.2f},{cy + ry * 0.45:.2f} Z',
                      '#ffffff', None, op=0.28)
        self.ellipse(cx, cy - h, rx, ry, top, ink(col), sw)
        return cx, cy - h, rx, ry

    def cone_cyl(self, x, y, z, r1, r2, h, col, top=None, sw=None):
        """A cylinder that narrows from radius r1 at the bottom to r2 at the top (cups, pots)."""
        top = top or shade(col, 1.12)
        cx, cy = P(x, y, z)
        k = math.sqrt(2)
        rx1, ry1, rx2, ry2 = r1 * k * C, r1 * k * .5, r2 * k * C, r2 * k * .5
        g = self.grad([(0, shade(col, 1.08)), (0.35, col), (1, shade(col, 0.7))])
        d = (f'M{cx - rx2:.2f},{cy - h:.2f} L{cx - rx1:.2f},{cy:.2f} A{rx1:.2f},{ry1:.2f} 0 0 0 {cx + rx1:.2f},{cy:.2f} '
             f'L{cx + rx2:.2f},{cy - h:.2f} Z')
        self.path(d, g, ink(col), sw)
        self.ellipse(cx, cy - h, rx2, ry2, top, ink(col), sw)
        return cx, cy - h, rx2, ry2

    def disc(self, x, y, z, r, col, stroke='auto', sw=None, op=1):
        cx, cy = P(x, y, z)
        self.ellipse(cx, cy, r * math.sqrt(2) * C, r * math.sqrt(2) * .5, col, stroke, sw, op)

    def sphere(self, cx, cy, r, col, sw=None):
        gid = self.uid('rg')
        self.defs.append(f'<radialGradient id="{gid}" cx="0.38" cy="0.35" r="0.75">'
                         f'<stop offset="0" stop-color="{shade(col, 1.25)}"/><stop offset="0.55" stop-color="{col}"/>'
                         f'<stop offset="1" stop-color="{shade(col, 0.7)}"/></radialGradient>')
        self.ellipse(cx, cy, r, r, f'url(#{gid})', ink(col), sw)

    def shadow(self, rx, ry, cx=0, cy=0, op=0.16):
        self.ellipse(cx, cy, rx, ry, '#2a1a10', None, op=op)

    def svg(self, size=240, scale=3, view=None):
        vx, vy, vw, vh = view or (-size / 2, -size * 0.75, size, size)
        return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{vw * scale:.0f}" height="{vh * scale:.0f}" '
                f'viewBox="{vx} {vy} {vw} {vh}"><defs>{"".join(self.defs)}</defs>{"".join(self.out)}</svg>')


def rounded_rect(x, y, w, d, r, steps=5):
    pts = []
    corners = [(x + w - r, y + r, -90), (x + w - r, y + d - r, 0), (x + r, y + d - r, 90), (x + r, y + r, 180)]
    for cx, cy, a0 in corners:
        for i in range(steps + 1):
            a = math.radians(a0 + 90 * i / steps)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def convex_hull(points):
    pts = sorted(set((round(x, 3), round(y, 3)) for x, y in points))
    if len(pts) <= 2:
        return pts

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lower, upper = [], []
    for p in pts:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(pts):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def circle_pts(cx, cy, r, n=24, a0=0, a1=360):
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]
