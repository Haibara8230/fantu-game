"""Draws the beasts of 炼气 that had no figure of their own (assets/art/battle/<id>.png): four poses each (idle,
attack, hit, guard) in a 2x2 sheet of 1536x1024, facing left like the painted ones. Flat colour, one ink outline
round each group of shapes, a hard shadow on the underside and a thin light on top. 影狼 and 松纹蟒 are
the painted wolf and snake in other colours. Run from the project root: python tools/art/make_beasts.py [id ...]"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageEnhance

W, H = 1536, 1024          # one pose, drawn at twice its size
INK = (28, 24, 32)
OUT = "assets/art/battle/"

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def mix(a, b, t): return tuple(int(x + (y - x) * t) for x, y in zip(a, b))

def curve(pts, closed=True, n=14):
    """Catmull-Rom through the points."""
    out, m = [], len(pts)
    for i in range(m if closed else m - 1):
        p = [pts[(i + k) % m] if closed else pts[min(max(i + k, 0), m - 1)] for k in (-1, 0, 1, 2)]
        for s in range(n):
            t = s / n
            out.append(tuple(.5 * (2 * p[1][a] + (p[2][a] - p[0][a]) * t + (2 * p[0][a] - 5 * p[1][a] + 4 * p[2][a] - p[3][a]) * t * t
                                   + (3 * p[1][a] - p[0][a] - 3 * p[2][a] + p[3][a]) * t ** 3) for a in (0, 1)))
    if not closed: out.append(pts[-1])
    return out

def tube(pts, widths):
    """A limb or a body: the outline round a bent line, `widths` being half its thickness at each point."""
    line = curve(pts, False, 12)
    n = len(line) - 1
    left, right = [], []
    for i, p in enumerate(line):
        a, b = line[max(i - 1, 0)], line[min(i + 1, n)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        d = math.hypot(dx, dy) or 1
        u = i / n * (len(widths) - 1)
        k = min(int(u), len(widths) - 2)
        w = widths[k] + (widths[k + 1] - widths[k]) * (u - k)
        left.append((p[0] - dy / d * w, p[1] + dx / d * w)); right.append((p[0] + dy / d * w, p[1] - dx / d * w))
    def cap(c, w, frm):
        return [(c[0] + math.cos(frm + math.pi * s / 8) * w, c[1] + math.sin(frm + math.pi * s / 8) * w) for s in range(1, 8)]
    e = math.atan2(left[-1][1] - line[-1][1], left[-1][0] - line[-1][0])
    s = math.atan2(right[0][1] - line[0][1], right[0][0] - line[0][0])
    return left + [p for p in cap(line[-1], widths[-1], e - math.pi)][::-1] + right[::-1] + [p for p in cap(line[0], widths[0], s - math.pi)][::-1]

def oval(cx, cy, rx, ry, a=0):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return [(cx + math.cos(t * math.pi / 24) * rx * c - math.sin(t * math.pi / 24) * ry * s, cy + math.cos(t * math.pi / 24) * rx * s + math.sin(t * math.pi / 24) * ry * c) for t in range(48)]

def spikes(line, size, seed=1, lean=.6):
    """Bristles standing off a line (left to right), each leaning on towards its end."""
    r, out = random.Random(seed), []
    pts = curve(line, False, 10)
    for i in range(0, len(pts) - 5, 4):
        a, b = pts[i], pts[i + 5]
        d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
        nx, ny = (b[1] - a[1]) / d, -(b[0] - a[0]) / d
        k = size * r.uniform(.7, 1.2)
        out.append([a, (b[0] + nx * k + (b[0] - a[0]) * lean, b[1] + ny * k + (b[1] - a[1]) * lean), b, ((a[0] + b[0]) / 2 - nx * 30, (a[1] + b[1]) / 2 - ny * 30)])
    return out

class Sheet:
    def __init__(self, turn=0, scale=1, shift=(0, 0), at=(768, 900)):
        self.im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.c, self.s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        self.k = scale if isinstance(scale, tuple) else (scale, scale)
        self.shift, self.at = shift, at
    def t(self, p):
        x, y = (p[0] - self.at[0]) * self.k[0], (p[1] - self.at[1]) * self.k[1]
        return (x * self.c - y * self.s + self.at[0] + self.shift[0], x * self.s + y * self.c + self.at[1] + self.shift[1])
    def mask(self, polys):
        m = Image.new("L", (W, H), 0); d = ImageDraw.Draw(m)
        for poly in polys: d.polygon([self.t(p) for p in poly], fill=255)
        return m
    def group(self, polys, fill, w=9, dark=.34, light=.2, drop=26, marks=(), ink=INK):
        """Shapes of one colour that read as one body. `marks`: [(polys, colour)] laid on it, kept inside."""
        m = self.mask(polys)
        box = m.getbbox()
        if not box: return m
        box = (max(box[0] - 40, 0), max(box[1] - 40, 0), min(box[2] + 40, W), min(box[3] + 40, H))
        c = m.crop(box)
        layer = Image.new("RGBA", c.size, fill + (255,))
        for polys2, colour in marks:
            layer.paste(colour + (255,), (0, 0), self.mask(polys2).crop(box))
        flat = layer.convert("RGB")
        under = ImageChops.subtract(c, ImageChops.offset(c, -drop // 3, -drop)).filter(ImageFilter.GaussianBlur(3))
        over = ImageChops.subtract(c, ImageChops.offset(c, drop // 4, drop // 2)).filter(ImageFilter.GaussianBlur(3))
        cool = ImageChops.multiply(flat, Image.new("RGB", c.size, (118, 106, 138)))
        flat = Image.composite(Image.blend(flat, cool, min(1, dark * 2)), flat, under)
        flat = Image.composite(Image.blend(flat, Image.new("RGB", c.size, (255, 244, 214)), light), flat, over)
        if w:
            rim = c.filter(ImageFilter.MaxFilter(w if w % 2 else w + 1))
            self.im.paste(ink + (255,), box[:2], rim)
        self.im.paste(flat, box[:2], c)
        return m
    def fur(self, mask, colours, size=34, count=700, seed=1, slope=.35, sag=0):
        """Short tapering strokes laid with the lie of the coat, kept inside `mask`."""
        r, box = random.Random(seed), mask.getbbox()
        layer = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(layer)
        for i in range(count):
            x, y = r.uniform(box[0], box[2]), r.uniform(box[1], box[3])
            if not mask.getpixel((min(int(x), W - 1), min(int(y), H - 1))): continue
            a = slope + r.uniform(-.3, .3) + sag * (y - box[1]) / (box[3] - box[1]); k = size * r.uniform(.6, 1.3)
            ex, ey = x + math.cos(a) * k, y + math.sin(a) * k; nx, ny = -math.sin(a) * 3.4, math.cos(a) * 3.4
            d.polygon([(x + nx, y + ny), ((x + ex) / 2 + nx, (y + ey) / 2 + ny + 3), (ex, ey), (x - nx, y - ny)], fill=colours[i % len(colours)])
        layer.putalpha(ImageChops.multiply(layer.getchannel("A"), mask))
        self.im.alpha_composite(layer)
    def line(self, pts, w=6, colour=INK, closed=False, taper=True):
        d = ImageDraw.Draw(self.im)
        longest = max(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:]))
        line = curve(pts, closed, max(16, int(longest / 2))); n = len(line)
        for i, p in enumerate(line):
            k = w / 2 * (math.sin(math.pi * (.12 + .76 * i / n)) if taper else 1)
            x, y = self.t(p); d.ellipse([x - k, y - k, x + k, y + k], fill=colour + (255,))
    def fill(self, poly, colour, alpha=255):
        layer = Image.new("RGBA", (W, H), colour + (0,)); ImageDraw.Draw(layer).polygon([self.t(p) for p in poly], fill=colour + (alpha,))
        self.im.alpha_composite(layer)
    def glow(self, x, y, r, colour, strength=150):
        layer = Image.new("L", (W, H), 0); cx, cy = self.t((x, y))
        ImageDraw.Draw(layer).ellipse([cx - r, cy - r, cx + r, cy + r], fill=strength)
        glow = Image.new("RGBA", (W, H), colour + (0,)); glow.putalpha(layer.filter(ImageFilter.GaussianBlur(r * .45)))
        self.im.alpha_composite(glow)
    def flame(self, x, y, size, seed=0, colours=("#e2562e", "#f39a3d", "#fbe08a"), lean=.35):
        r = random.Random(seed)
        for k, colour in zip((1, .66, .34), colours):
            s = size * k; j = r.uniform(-.1, .1) * s
            p = [(x - .34 * s, y), (x - .4 * s, y - .35 * s), (x - .1 * s + j, y - .62 * s), (x + lean * s, y - 1.25 * s), (x + .12 * s, y - .7 * s), (x + .42 * s, y - .5 * s), (x + .34 * s, y)]
            self.group([curve(p)], rgb(colour), w=7 if k == 1 else 0, dark=0, light=0, ink=(110, 34, 28))
    def eye(self, x, y, r, colour, shut=False, a=-12):
        if shut:
            self.line([(x - r, y), (x, y + r * .4), (x + r, y - r * .2)], 8); return
        self.glow(x, y, r * 2.4, colour, 120)
        self.group([oval(x, y, r, r * .62, a)], colour, w=5, dark=0, light=0)
        self.group([oval(x - r * .15, y, r * .22, r * .5, a)], INK, w=0, dark=0, light=0)

def claws(s, x, y, n=3, size=20, step=20, colour="#e9dfc8"):
    for i in range(n):
        s.group([[(x + i * step, y - 12), (x + i * step - size, y + 10), (x + i * step + 13, y + 6)]], rgb(colour), w=4, dark=.2, light=0)

# --- 赤斑豹 ---------------------------------------------------------------------------------------------------
def leopard(pose):
    s = {"idle": Sheet(), "attack": Sheet(-5, 1, (-20, -14)), "hit": Sheet(9, .96, (4, 0)), "guard": Sheet(0, (1.02, .93))}[pose]
    base, far, belly, spot = rgb("#dc9a55"), rgb("#a3683d"), rgb("#f1dcb4"), rgb("#a8322a")
    r = random.Random(5)
    if pose == "attack":
        body = [(500, 470), (690, 500), (900, 530), (1120, 520)]
        near_f, far_f = [(540, 520), (400, 600), (270, 590), (215, 560)], [(570, 520), (460, 660), (350, 700), (290, 690)]
        near_h, far_h = [(1110, 560), (1180, 700), (1290, 800), (1360, 900), (1320, 935)], [(1090, 560), (1120, 740), (1210, 850), (1190, 940)]
        tail = [(1180, 470), (1320, 470), (1420, 400), (1470, 300)]; head = (380, 400)
    elif pose == "guard":
        body = [(520, 640), (690, 600), (900, 580), (1100, 560)]
        near_f, far_f = [(560, 680), (520, 800), (420, 900), (350, 940)], [(620, 680), (600, 800), (520, 900), (460, 935)]
        near_h, far_h = [(1080, 620), (1170, 760), (1090, 850), (1130, 930), (1060, 946)], [(1010, 640), (1080, 770), (1010, 860), (1040, 935), (970, 946)]
        tail = [(1180, 540), (1310, 560), (1400, 480), (1360, 380), (1420, 320)]; head = (385, 610)
    else:
        body = [(500, 530), (670, 545), (880, 555), (1090, 520)]
        near_f, far_f = [(530, 580), (510, 750), (480, 910), (420, 942)], [(610, 580), (620, 750), (600, 905), (545, 938)]
        near_h, far_h = [(1080, 580), (1160, 720), (1090, 830), (1130, 925), (1060, 945)], [(990, 590), (1050, 740), (990, 840), (1020, 925), (955, 940)]
        tail = [(1170, 490), (1300, 460), (1380, 340), (1320, 230), (1380, 150)]; head = (370, 430)
    s.group([tube(far_f, [58, 36, 29, 24])], far); s.group([tube(far_h, [88, 54, 33, 28, 24][:len(far_h)])], far)
    s.group([tube(tail, [36, 27, 25, 28, 20][:len(tail)])], base, marks=[([oval(*curve(tail, False, 12)[int(u * (len(tail) - 1) * 12)], 34, 13, 60)], spot) for u in (.4, .6, .8)])
    s.flame(tail[-1][0], tail[-1][1] + 26, 82, 3)
    hx, hy = head
    neck = tube([(body[0][0] + 60, body[0][1] - 10), (hx + 60, hy + 14)], [98, 80])
    ears = [[(hx + 6, hy - 46), (hx + 22, hy - 118), (hx + 66, hy - 50)], [(hx + 62, hy - 44), (hx + 96, hy - 106), (hx + 118, hy - 24)]]
    s.group([curve(ears[1])], far)
    marks = [([tube([(p[0], p[1] + 88) for p in body], [44, 40, 30, 36])], belly)]
    line, placed = curve(body, False, 12), []
    for _ in range(900):
        p = r.choice(line); x, y = p[0] + r.uniform(-60, 90), p[1] + r.uniform(-92, 58)
        if all(math.hypot(x - q[0], (y - q[1]) * 1.25) > 50 for q in placed): placed.append((x, y))
    for x, y in placed:
        a, k = r.uniform(-50, 50), r.uniform(.8, 1.25) * (1 if y < 620 else .8)
        marks += [([oval(x, y, 21 * k, 15 * k, a)], spot), ([oval(x + 5, y + 3, 11 * k, 7 * k, a)], rgb("#c9713e"))]
    for leg in (near_f, near_h):
        for q in curve(leg, False, 6)[5:-4:3]: marks.append(([oval(q[0] + 4, q[1], 13, 9, 30)], spot))
    coat = s.group([tube(body, [116, 106, 92, 112]), neck, tube(near_f, [70, 42, 32, 28]), tube(near_h, [112, 64, 37, 31, 27][:len(near_h)])]
        + spikes([(body[0][0] + 10, body[0][1] + 96), (body[1][0], body[1][1] + 104), (body[2][0], body[2][1] + 86)][::-1], 16, 6, -.2), base, marks=marks)
    s.fur(coat, [(120, 58, 34, 120), (255, 226, 168, 110), (150, 74, 40, 110)], 30, 1500, 2, .22, .5)
    # A mane of embers down the neck.
    s.group(spikes([(hx + 60, hy - 58), (body[0][0] + 60, body[0][1] - 104), (body[1][0], body[1][1] - 108)], 52, 4), rgb("#c2452f"), dark=.2)
    open_mouth = pose in ("attack", "hit")
    skull = [oval(hx + 14, hy, 84, 72), oval(hx - 48, hy + 22, 54, 36, 8)]
    if open_mouth:
        s.group([curve([(hx - 30, hy + 40), (hx - 104, hy + 84), (hx - 70, hy + 108), (hx + 34, hy + 66)])], base)
        s.group([curve([(hx - 24, hy + 34), (hx - 88, hy + 40), (hx - 84, hy + 82), (hx + 20, hy + 56)])], rgb("#7c2229"), w=4, dark=0, light=0)
    s.group(skull + [curve(ears[0])], base, marks=[([oval(hx - 62, hy + 40, 48, 24)], belly), ([oval(hx + 46, hy - 30, 15, 10, 30)], spot), ([oval(hx + 66, hy + 14, 14, 11, 0)], spot), ([oval(hx + 6, hy - 48, 12, 9, 0)], spot)])
    s.group([curve([(hx + 22, hy - 58), (hx + 30, hy - 98), (hx + 54, hy - 56)])], rgb("#7f3b32"), w=0, dark=0, light=0)
    if open_mouth:
        for x, y, k in ((hx - 88, hy + 46, 1), (hx - 52, hy + 52, 1)): s.group([[(x - 9, y), (x, y + 32), (x + 10, y)]], rgb("#f7efdc"), w=4, dark=0, light=0)
    else: s.line([(hx - 98, hy + 30), (hx - 62, hy + 44), (hx - 14, hy + 38)], 7)
    s.group([oval(hx - 98, hy + 6, 15, 11)], INK, w=0, dark=0)
    s.eye(hx - 14, hy - 12, 17, rgb("#ffd75e"), pose == "hit")
    for leg in (near_f, near_h, far_f, far_h): claws(s, leg[-1][0] - 28, leg[-1][1] + 10, 3, 14, 17)
    return s.im

# --- 野猪妖 ---------------------------------------------------------------------------------------------------
def boar(pose):
    s = {"idle": Sheet(), "attack": Sheet(4, 1, (-70, 0)), "hit": Sheet(8, 1, (40, 6)), "guard": Sheet(0, (1.02, .95))}[pose]
    base, far, moss, horn = rgb("#6d574c"), rgb("#463833"), rgb("#7c8a4c"), rgb("#efe3c4")
    low = {"attack": 70, "guard": 60}.get(pose, 0)
    body = [(520, 580 + low // 2), (700, 520), (920, 550), (1120, 610)]
    legs = {"attack": ([(600, 680), (500, 800), (400, 880), (350, 905)], [(690, 690), (640, 830), (560, 925), (520, 940)], [(1090, 700), (1180, 810), (1270, 900), (1240, 940)], [(1010, 700), (1070, 830), (1140, 930), (1110, 945)])}.get(pose,
        ([(590, 690), (580, 820), (560, 920), (535, 940)], [(690, 700), (700, 820), (690, 915), (665, 935)], [(1090, 700), (1130, 810), (1090, 915), (1065, 940)], [(990, 700), (1020, 820), (990, 915), (965, 935)]))
    for leg in (legs[1], legs[3]): s.group([tube(leg, [74, 46, 32, 30])], far)
    s.group([tube([(1200, 560), (1270, 540), (1290, 480), (1250, 450)], [16, 12, 10, 9])], base); s.group([curve([(1236, 470), (1220, 404), (1262, 380), (1284, 446)])], far)
    hx, hy = 400, 590 + low
    r = random.Random(8)
    marks = [([curve([(620 + r.uniform(-10, 10), 420), (740, 392), (860, 420), (980, 452), (930, 490), (800, 470), (690, 474)])], moss)]
    coat = s.group([tube(body, [150, 196, 184, 146]), tube([(560, 580 + low // 2), (hx + 40, hy)], [150, 104]), tube(legs[0], [84, 52, 36, 33]), tube(legs[2], [104, 58, 36, 33])], base, drop=34, marks=marks)
    s.fur(coat, [(46, 34, 32, 150), (150, 122, 100, 130), (62, 46, 42, 150)], 44, 2000, 3, .5, .6)
    s.group(spikes([(hx + 60, hy - 90), (600, 410 + low // 3), (760, 328), (960, 366), (1130, 462)], 84, 6), far, dark=.2)
    s.group(spikes([(hx + 80, hy - 82), (620, 424 + low // 3), (770, 350)], 46, 9), rgb("#a8492f"), w=5, dark=.2)
    s.group([curve([(hx + 66, hy - 80), (hx + 92, hy - 170), (hx + 146, hy - 96), (hx + 116, hy - 60)])], base)
    s.group([curve([(hx + 84, hy - 88), (hx + 98, hy - 138), (hx + 126, hy - 90)])], rgb("#9b6a5f"), w=0, dark=0, light=0)
    snout = [(hx + 60, hy - 90), (hx - 20, hy - 72), (hx - 110, hy - 6), (hx - 146, hy + 34), (hx - 132, hy + 84), (hx - 50, hy + 92), (hx + 50, hy + 96)]
    if pose in ("attack", "hit"): s.group([curve([(hx - 90, hy + 70), (hx - 96, hy + 124), (hx - 10, hy + 136), (hx + 50, hy + 80)])], rgb("#7c2a2a"), dark=0, light=0)
    s.fur(s.group([curve(snout)], base), [(46, 34, 32, 120), (150, 122, 100, 110)], 26, 420, 4, .3)
    s.group([curve([(hx - 150, hy + 28), (hx - 168, hy + 56), (hx - 150, hy + 90), (hx - 122, hy + 66), (hx - 126, hy + 34)])], rgb("#a5766a"))
    for y in (46, 66): s.group([oval(hx - 150, hy + y, 6, 8)], INK, w=0)
    for dx, k in ((-52, 1.0), (-96, .74)):
        s.group([curve([(hx + dx - 18, hy + 74), (hx + dx - 60 * k, hy + 22), (hx + dx - 44 * k, hy - 66 * k), (hx + dx - 20 * k, hy + 10), (hx + dx + 22, hy + 62)])], horn, w=7, dark=.3)
    s.eye(hx - 14, hy - 14, 17, rgb("#ff7a4a"), pose == "hit")
    s.line([(hx - 50, hy - 42), (hx - 14, hy - 44), (hx + 22, hy - 22)], 13)
    for leg in legs: s.group([[(leg[-1][0] - 44, leg[-1][1] + 14), (leg[-1][0] - 30, leg[-1][1] - 18), (leg[-1][0] + 28, leg[-1][1] - 18), (leg[-1][0] + 32, leg[-1][1] + 14)]], rgb("#2f2828"), w=5)
    if pose == "attack":
        for i in range(4): s.group([oval(1320 + i * 42, 920 - i * 14, 46 - i * 7, 26 - i * 4)], rgb("#c6b69a"), w=5, dark=.2)
    return s.im

# --- 阴蝠 ----------------------------------------------------------------------------------------------------
def bat(pose):
    s = {"idle": Sheet(), "attack": Sheet(-12, .92, (30, 0)), "hit": Sheet(20, .96, (50, 30)), "guard": Sheet(0, 1, (0, 40))}[pose]
    skin, fur, far, bone = rgb("#6b5688"), rgb("#3b3558"), rgb("#4c3f68"), rgb("#8e78a8")
    cx, cy = 760, 540
    def wing(tips, root, colour, side):
        # Fingers fan out from the wrist; the skin sags between their tips.
        wrist = tips[0]; edge = [root, wrist]
        for a, b in zip(tips[1:], tips[2:] + [None]):
            edge.append(a)
            if b: edge.append(((a[0] + b[0]) / 2 + (wrist[0] - (a[0] + b[0]) / 2) * .22, (a[1] + b[1]) / 2 + (wrist[1] - (a[1] + b[1]) / 2) * .22))
        edge.append((root[0] + side * 10, root[1] + 130))
        s.group([edge], colour, drop=40)
        for tip in tips[1:]: s.group([tube([wrist, ((wrist[0] + tip[0]) / 2, (wrist[1] + tip[1]) / 2 - 12), tip], [13, 9, 4])], bone, w=5, dark=.2)
        s.group([tube([root, ((root[0] + wrist[0]) / 2, (root[1] + wrist[1]) / 2 + 24), wrist], [24, 18, 15])], fur, w=7)
        s.group([[(wrist[0] - 9, wrist[1] + 4), (wrist[0] - side * 22, wrist[1] - 46), (wrist[0] + 12, wrist[1])]], rgb("#e9dfc8"), w=4)
    if pose == "guard":
        wing([(1010, 330), (1090, 520), (1040, 700), (930, 800)], (840, 470), far, 1)
    elif pose == "hit":
        wing([(1120, 420), (1330, 560), (1220, 720), (1060, 740)], (830, 490), far, 1); wing([(420, 430), (200, 590), (330, 730), (500, 740)], (690, 490), skin, -1)
    elif pose == "attack":
        wing([(1080, 210), (1400, 160), (1420, 380), (1240, 540), (1040, 620)], (830, 480), far, 1); wing([(560, 170), (760, 60), (330, 150), (420, 330), (560, 460)][:1] + [(210, 90), (190, 330), (360, 470), (540, 560)], (700, 470), skin, -1)
    else:
        wing([(1130, 240), (1460, 250), (1430, 480), (1240, 620), (1030, 680)], (830, 480), far, 1); wing([(400, 240), (76, 250), (110, 480), (300, 620), (510, 680)], (690, 480), skin, -1)
    for x in (720, 800): s.group([tube([(x, 700), (x - 4, 770), (x + 6, 812)], [16, 11, 9])], fur, w=7); claws(s, x - 14, 822, 3, 12, 15)
    body = [curve([(cx - 96, cy - 60), (cx - 110, cy + 60), (cx - 60, cy + 190), (cx, cy + 226), (cx + 62, cy + 186), (cx + 108, cy + 60), (cx + 92, cy - 60)])]
    s.fur(s.group(body + spikes([(cx - 100, cy + 150), (cx - 118, cy + 40), (cx - 96, cy - 60)], 26, 3), fur, marks=[([oval(cx - 6, cy + 70, 58, 104)], rgb("#7d7397"))]), [(24, 20, 40, 140), (128, 116, 168, 120)], 26, 500, 2, 1.4)
    for i in range(4): s.line([(cx - 40, cy + 20 + i * 38), (cx - 6, cy + 36 + i * 38), (cx + 30, cy + 20 + i * 38)], 7, rgb("#5a5078"))
    hx, hy = cx - 6, cy - 118
    for side in (-1, 1):
        s.group([curve([(hx + side * 30, hy - 40), (hx + side * 58, hy - 210), (hx + side * 118, hy - 118), (hx + side * 96, hy - 10)])], fur)
        s.group([curve([(hx + side * 46, hy - 46), (hx + side * 66, hy - 162), (hx + side * 96, hy - 104), (hx + side * 80, hy - 24)])], rgb("#a77d98"), w=0, dark=.2)
    s.group([curve([(hx - 100, hy - 20), (hx - 66, hy - 82), (hx, hy - 92), (hx + 68, hy - 82), (hx + 100, hy - 18), (hx + 66, hy + 62), (hx, hy + 92), (hx - 66, hy + 62)])] + spikes([(hx - 94, hy + 50), (hx - 104, hy)], 22, 2), fur)
    s.group([curve([(hx - 18, hy + 2), (hx - 26, hy + 28), (hx, hy + 40), (hx + 26, hy + 28), (hx + 18, hy + 2), (hx, hy - 16)])], rgb("#a77d98"), w=5, dark=.2)
    s.eye(hx - 46, hy - 14, 20, rgb("#7ff0e0"), pose == "hit", 16); s.eye(hx + 46, hy - 14, 20, rgb("#7ff0e0"), pose == "hit", -16)
    if pose in ("attack", "hit"):
        s.group([oval(hx, hy + 62, 38, 28)], rgb("#7c2229"), w=5, dark=0, light=0)
    else: s.line([(hx - 32, hy + 54), (hx, hy + 62), (hx + 32, hy + 54)], 7)
    for dx in (-20, 20): s.group([[(hx + dx - 8, hy + 48), (hx + dx, hy + 80), (hx + dx + 8, hy + 48)]], rgb("#f7efdc"), w=4, dark=0, light=0)
    if pose == "attack":
        for i in range(3): s.line([(hx - 150 - i * 64, hy - 20 - i * 26), (hx - 190 - i * 76, hy + 84), (hx - 140 - i * 60, hy + 190 + i * 26)], 15 - i * 3, rgb("#8fe6da"))
    if pose == "guard":
        wing([(470, 330), (400, 540), (470, 730), (610, 850), (760, 880)], (700, 470), skin, -1)
    return s.im

# --- 穴蛛 ----------------------------------------------------------------------------------------------------
def spider(pose):
    s = {"idle": Sheet(), "attack": Sheet(7, 1, (-50, -10)), "hit": Sheet(-9, 1, (50, 10)), "guard": Sheet(0, (1.03, .9))}[pose]
    shell, far, pale, joint = rgb("#5b4a5e"), rgb("#3d3242"), rgb("#d9cbb2"), rgb("#a8664a")
    hx, hy = 560, 640
    def leg(points, colour, w=22):
        s.group([tube(points[:2], [w, w * .8])], colour); s.group([tube(points[1:3], [w * .82, w * .6])], colour); s.group([tube(points[2:], [w * .6, 5])], colour)
        for p in points[1:3]: s.group([oval(p[0], p[1], w * .8, w * .66)], joint, w=6, dark=.2)
    up = {"attack": 1, "guard": 2}.get(pose, 0)
    for foot, knee in (((330, 900), (360, 480)), ((560, 930), (520, 460)), ((960, 930), (850, 440)), ((1230, 910), (1080, 430))):
        leg([(hx + 60, hy - 10), ((hx + knee[0]) / 2 + 30, (hy + knee[1]) / 2 - 20), knee, foot], far, 19)
    ax, ay = 960, 540 if pose != "guard" else 560
    back = s.group([oval(ax, ay, 268, 214, -10)], shell, drop=44, marks=[
        ([curve([(ax - 130, ay - 60), (ax - 60, ay - 130), (ax + 30, ay - 120), (ax + 70, ay - 50), (ax + 20, ay + 10), (ax + 10, ay + 60), (ax - 60, ay + 64), (ax - 70, ay + 10)])], pale),
        ([oval(ax - 68, ay - 42, 28, 24)], shell), ([oval(ax + 22, ay - 48, 26, 23)], shell), ([[(ax - 34, ay - 8), (ax - 22, ay - 30), (ax - 10, ay - 8)]], shell)]
        + [([oval(ax + 130 + i * 26, ay - 60 + i * 62, 34, 12, 60)], joint) for i in range(3)])
    s.fur(back, [(38, 28, 44, 120), (152, 130, 150, 90)], 28, 900, 5, .5, .8)
    for x in (-52, -26, 0): s.line([(ax + x - 6, ay + 26), (ax + x - 4, ay + 58)], 7, shell)
    r = random.Random(4)
    for i in range(30):
        a = r.uniform(math.pi * 1.02, math.pi * 1.95); x, y = ax + math.cos(a) * 262, ay + math.sin(a) * 206
        s.line([(x, y), (x + math.cos(a) * 34 + 8, y + math.sin(a) * 34)], 7)
    s.group([oval(hx + 30, hy, 150, 112, 6)], shell, drop=30)
    lifted = pose in ("attack", "guard")
    near = [((210, 560 if lifted else 910), (280, 300 if lifted else 470)), ((420, 940), (420, 520)), ((800, 950), (760, 560)), ((1330, 930), (1200, 560))]
    if pose == "attack": near[0] = ((90, 520), (230, 290)); near[1] = ((210, 820), (330, 470))
    for foot, knee in near:
        leg([(hx + 30 + (knee[0] - hx) * .12, hy + 30), ((hx + knee[0]) / 2, (hy + knee[1]) / 2), knee, foot], shell, 25)
    fx, fy = hx - 90, hy + 10
    s.group([curve([(fx + 70, fy - 86), (fx, fy - 74), (fx - 48, fy - 10), (fx - 30, fy + 60), (fx + 60, fy + 82)])], shell)
    gape = 30 if pose in ("attack", "hit") else 8
    for side, dx in ((-1, -34), (1, 26)):
        s.group([curve([(fx + dx - 22, fy + 46), (fx + dx + side * gape - 14, fy + 104), (fx + dx + side * gape * .4, fy + 164), (fx + dx + side * gape + 20, fy + 104), (fx + dx + 26, fy + 46)])], joint, w=7)
    for x, y, k in ((-18, -22, 17), (24, -36, 20), (62, -20, 14), (-6, 12, 11), (34, 8, 12)): s.eye(fx + x, fy + y, k, rgb("#c8f06a"), pose == "hit" and k > 13)
    if pose == "attack":
        for i in range(5): s.line([(fx - 30, fy + 110), (fx - 190, fy + 60 + i * 34), (fx - 380, fy - 40 + i * 84)], 6, rgb("#f1ede2"))
        for k in (.45, .75): s.line([(fx - 30 - 350 * k, fy + 110 - 150 * k), (fx - 60 - 350 * k, fy + 110 + 20 * k), (fx - 30 - 350 * k, fy + 110 + 190 * k)], 5, rgb("#f1ede2"))
    return s.im

# --- 火蚁群 ---------------------------------------------------------------------------------------------------
def ant(s, x, y, k, pose, seed, far=False):
    shell = rgb("#7d2a22") if far else rgb("#b8402a"); joint = rgb("#4c1d1c"); lift = {"attack": -34, "guard": 22}.get(pose, 0)
    P = lambda a, b: (x + a * k, y + b * k)
    step = random.Random(seed).uniform(-16, 16)
    for root, foot, knee in (((-30, 10), (-150 + step, 150), (-130, -20)), ((10, 14), (-10 + step, 158), (-30, 30)), ((50, 10), (150 + step, 150), (130, -16))):
        s.group([tube([P(*root), P(*knee), P(*foot)], [11 * k, 9 * k, 5 * k])], joint, w=5)
    s.group([curve([P(70, -30), P(130, -104), P(240, -112), P(308, -40), P(262, 34), P(150, 40), P(84, 14)])], shell, w=8, drop=int(26 * k) + 2, marks=[([tube([P(150, -120), P(136, -40), P(150, 50)], [11 * k, 11 * k, 11 * k])], rgb("#f0873c")), ([tube([P(222, -124), P(214, -40), P(226, 46)], [11 * k, 11 * k, 11 * k])], rgb("#f0873c"))])
    s.group([oval(*P(6, -20), 82 * k, 52 * k, -8)], shell, w=8, drop=int(20 * k) + 2)
    for root, foot, knee in (((-40, 14), (-190 + step, 156 + lift), (-170, -40 + lift)), ((0, 20), (40 - step, 166), (16, 46)), ((44, 16), (214 - step, 158), (180, 0))):
        s.group([tube([P(*root), P(*knee), P(*foot)], [13 * k, 10 * k, 6 * k])], shell, w=6)
    hx, hy = -130, -56 + lift
    s.group([curve([P(hx + 66, hy - 30), P(hx + 10, hy - 62), P(hx - 56, hy - 36), P(hx - 70, hy + 18), P(hx - 22, hy + 50), P(hx + 54, hy + 34)])], shell, w=8, drop=int(20 * k) + 2)
    gape = 26 if pose in ("attack", "hit") else 8
    for side in (-1, 1): s.group([curve([P(hx - 46, hy + 10 + side * 12), P(hx - 104, hy + 14 + side * (gape + 12)), P(hx - 138, hy + 18 + side * 6), P(hx - 96, hy + 14 + side * gape * .5)])], joint, w=5)
    for dx in (-20, 14): s.line([P(hx + dx, hy - 50), P(hx + dx - 36, hy - 130), P(hx + dx - 104, hy - 142)], 11 * k, joint)
    s.eye(*P(hx - 14, hy - 12), 15 * k + 2, rgb("#ffe07a"), pose == "hit")

def ants(pose):
    s = {"idle": Sheet(), "attack": Sheet(-4, 1, (-40, 0)), "hit": Sheet(6, 1, (40, 4)), "guard": Sheet(0, (1, .96))}[pose]
    for x, y, k, n in ((1180, 560, .5, 1), (420, 600, .46, 2), (860, 520, .44, 3)):
        ant(s, x, y, k, "idle", n, True); s.flame(x + 90 * k, y - 100 * k, 74 * k, n)
    ant(s, 760, 760, 1.14, pose, 5)
    for i, (x, size) in enumerate(((880, 92), (960, 130), (1040, 104))): s.flame(x, 646 + (i % 2) * 10, size * (1.25 if pose == "attack" else 1), i + 6)
    for x, y, k, n in ((1230, 850, .56, 7), (330, 880, .5, 8)): ant(s, x, y, k, pose, n)
    r = random.Random(3)
    for i in range(16): s.glow(r.uniform(300, 1300), r.uniform(330, 860), r.uniform(6, 12), rgb("#ffb24a"), 230)
    if pose == "attack": s.flame(420, 800, 150, 21, lean=-.9)
    return s.im

# --- 守门石傀 / 残阵傀儡 --------------------------------------------------------------------------------------
def rock(cx, cy, rx, ry, seed, n=9):
    r = random.Random(seed)
    return [(cx + math.cos(i / n * math.tau) * rx * r.uniform(.86, 1.08), cy + math.sin(i / n * math.tau) * ry * r.uniform(.86, 1.08)) for i in range(n)]

def cracks(s, x, y, seed, colour, n=3, reach=60):
    r = random.Random(seed)
    for i in range(n):
        a = r.uniform(0, math.tau); p = [(x, y)]
        for k in range(3): a += r.uniform(-.7, .7); p.append((p[-1][0] + math.cos(a) * reach / 3, p[-1][1] + math.sin(a) * reach / 3))
        ImageDraw.Draw(s.im).line([s.t(q) for q in p], fill=colour + (255,), width=5)

def golem(pose):
    s = {"idle": Sheet(), "attack": Sheet(-7, 1, (-50, 0)), "hit": Sheet(9, 1, (46, 0)), "guard": Sheet(0, (1.02, .95))}[pose]
    stone, far, moss, rune = rgb("#98a09a"), rgb("#6a736f"), rgb("#7f9b56"), rgb("#6fe0cf")
    arms = {"idle": ([(560, 470), (440, 620), (420, 780)], [(970, 470), (1080, 620), (1100, 780)]), "attack": ([(560, 450), (380, 420), (210, 470)], [(970, 460), (1110, 360), (1080, 210)]),
        "hit": ([(560, 470), (420, 380), (380, 240)], [(970, 470), (1110, 560), (1180, 700)]), "guard": ([(560, 480), (430, 600), (560, 700)], [(970, 480), (980, 650), (800, 730)])}[pose]
    a = arms[1]
    s.group([rock(*a[1], 76, 92, 3)], far); s.group([rock(*a[2], 104, 94, 4)], far); s.group([rock(a[0][0], a[0][1], 100, 90, 5)], far)
    for x, n in ((900, 7), (640, 8)):
        colour = far if x > 800 else stone
        s.group([rock(x, 740, 92, 90, n)], colour); s.group([rock(x + (14 if x > 800 else -22), 880, 122, 72, n + 9)], colour, marks=[([rock(x - 60, 832, 70, 22, n)], moss)])
    s.group([rock(768, 520, 250, 210, 11, 11)], stone, drop=44, marks=[([curve([(560, 330), (700, 300), (860, 318), (960, 350), (880, 380), (820, 366), (770, 420), (720, 370), (640, 392)])], moss)])
    s.group([rock(768, 700, 170, 74, 12)], far)
    s.glow(740, 520, 120, rune, 130)
    s.line(oval(740, 520, 72, 72)[::4], 13, rune, True, False)
    for i in range(3):
        t = i * math.tau / 3 - math.pi / 2; s.line([(740, 520), (740 + math.cos(t) * 36, 520 + math.sin(t) * 40), (740 + math.cos(t) * 70, 520 + math.sin(t) * 70)], 11, rune, False, False)
    cracks(s, 900, 470, 5, far, 4, 100); cracks(s, 600, 600, 6, far, 3, 80)
    hx, hy = 700, 262 + (40 if pose == "guard" else 0)
    s.group([curve([(hx + 40, hy - 100), (hx + 66, hy - 168), (hx + 96, hy - 96)])], moss)
    s.group([[(hx - 118, hy - 40), (hx - 84, hy - 104), (hx + 60, hy - 116), (hx + 128, hy - 60), (hx + 122, hy + 62), (hx + 40, hy + 104), (hx - 84, hy + 96), (hx - 126, hy + 30)]], stone, marks=[([curve([(hx - 90, hy - 110), (hx + 50, hy - 124), (hx + 130, hy - 70), (hx + 60, hy - 62), (hx + 10, hy - 84), (hx - 40, hy - 60)])], moss)])
    s.group([[(hx - 122, hy - 26), (hx + 20, hy - 34), (hx + 26, hy + 14), (hx - 118, hy + 24)]], rgb("#33393a"), w=0, dark=0, light=0)
    for x in (hx - 84, hx - 22):
        if pose == "hit": s.line([(x - 16, hy), (x + 16, hy - 6)], 9, rune)
        else: s.glow(x, hy - 4, 40, rune, 170); s.group([oval(x, hy - 4, 17, 14)], rgb("#d6fff4"), w=0, dark=0, light=0)
    s.line([(hx - 96, hy + 60), (hx - 40, hy + 56), (hx + 10, hy + 66)], 9)
    a = arms[0]
    s.group([rock(a[0][0], a[0][1], 112, 100, 15)], stone, marks=[([rock(a[0][0] - 10, a[0][1] - 80, 90, 34, 2)], moss)]); s.group([rock(*a[1], 84, 98, 16)], stone); s.group([rock(*a[2], 124, 108, 17)], stone)
    cracks(s, a[2][0], a[2][1], 8, far, 3, 80)
    for i in range(3): s.line([(a[2][0] - 100, a[2][1] - 44 + i * 40), (a[2][0] - 62, a[2][1] - 40 + i * 40)], 8)
    if pose in ("attack", "hit"):
        r = random.Random(2)
        for i in range(8): s.group([rock(r.uniform(120, 420) if pose == "attack" else r.uniform(480, 1100), r.uniform(330, 640) if pose == "attack" else r.uniform(120, 420), r.uniform(12, 26), r.uniform(10, 22), i, 6)], stone, w=6, drop=8)
    return s.im

def puppet(pose):
    s = {"idle": Sheet(), "attack": Sheet(-9, .92, (50, 0)), "hit": Sheet(12, .92, (0, 0)), "guard": Sheet(0, (1, .97))}[pose]
    bronze, far, wood, light, cloth = rgb("#a98a4e"), rgb("#6b5735"), rgb("#7b5140"), rgb("#b69cf0"), rgb("#8c3a35")
    # The broken ring it was made to keep, still turning behind it.
    cx, cy = 780, 430
    s.glow(cx, cy, 300, light, 46)
    d = ImageDraw.Draw(s.im)
    for radius, gaps, w in ((350, ((20, 150), (170, 262), (290, 352)), 12), (300, ((-20, 96), (130, 210), (232, 318)), 6)):
        for a0, a1 in gaps:
            x, y = s.t((cx, cy)); d.arc([x - radius, y - radius, x + radius, y + radius], a0, a1, fill=light + (235,), width=w)
    for i in range(8):
        if i in (2, 5): continue
        t = i * math.tau / 8 + .2; x, y = cx + math.cos(t) * 325, cy + math.sin(t) * 325
        for k in range(3): s.line([(x - 20, y - 16 + k * 16), (x + 20, y - 16 + k * 16)], 8, rgb("#e6dcff"), False, False)
    arms = {"idle": ([(610, 400), (500, 540), (470, 690)], [(940, 400), (1040, 540), (1050, 690)]), "attack": ([(610, 390), (430, 380), (240, 420)], [(940, 400), (1080, 480), (1170, 600)]),
        "hit": ([(610, 400), (470, 330), (400, 210)], [(940, 400), (1090, 350), (1190, 250)]), "guard": ([(610, 410), (480, 520), (600, 610)], [(940, 410), (1000, 560), (800, 620)])}[pose]
    def limb(p, colour, w):
        for a, b in ((p[0], p[1]), (p[1], p[2])): s.group([tube([a, b], [w, w * .74])], colour, w=8)
        for q in p[:2]: s.group([oval(q[0], q[1], w * 1.1, w * 1.1)], bronze, w=8, dark=.4); s.group([oval(q[0], q[1], w * .34, w * .34)], INK, w=0, dark=0, light=0)
    def blade(p, q):
        a = math.atan2(p[1] - q[1], p[0] - q[0]); n = (-math.sin(a), math.cos(a)); f = (math.cos(a), math.sin(a))
        s.group([[(p[0] + n[0] * 26, p[1] + n[1] * 26), (p[0] + f[0] * 150 + n[0] * 20, p[1] + f[1] * 150 + n[1] * 20), (p[0] + f[0] * 226 - n[0] * 14, p[1] + f[1] * 226 - n[1] * 14), (p[0] - n[0] * 28, p[1] - n[1] * 28)]], rgb("#c9d0cf"), drop=12)
    blade(arms[1][2], arms[1][1]); limb(arms[1], far, 40)
    limb([(850, 640), (890, 770), (880, 910)], far, 48); s.group([[(820, 940), (836, 896), (930, 896), (944, 940)]], far)
    limb([(700, 640), (670, 770), (650, 910)], wood, 52); s.group([[(570, 940), (606, 892), (704, 892), (716, 940)]], bronze)
    s.group([[(640, 610), (920, 610), (960, 742), (880, 716), (830, 766), (770, 716), (700, 770), (668, 716), (612, 740)]], cloth, drop=20)
    s.group([curve([(620, 340), (760, 310), (930, 340), (950, 460), (890, 610), (770, 640), (660, 610), (604, 460)])], bronze, drop=44, marks=[([tube([(600, 560), (780, 590), (960, 550)], [17, 17, 17])], far), ([tube([(600, 390), (780, 410), (960, 384)], [11, 11, 11])], far)])
    s.glow(760, 480, 84, light, 190); s.group([oval(760, 480, 50, 50)], rgb("#e6dcff"), w=9, dark=.2); s.group([[(760, 446), (786, 480), (760, 514), (734, 480)]], rgb("#8663d6"), w=0, dark=0, light=0)
    cracks(s, 860, 440, 4, INK, 3, 120)
    hx, hy = 740, 218 + (36 if pose == "guard" else 0)
    s.group([tube([(hx + 40, hy + 100), (hx + 36, hy + 60)], [32, 30])], far)
    s.group([curve([(hx - 84, hy - 20), (hx - 50, hy - 96), (hx + 40, hy - 108), (hx + 106, hy - 50), (hx + 96, hy + 40), (hx + 30, hy + 92), (hx - 48, hy + 82)])], wood)
    s.group([curve([(hx - 92, hy - 34), (hx - 20, hy - 74), (hx + 30, hy - 60), (hx + 34, hy + 40), (hx - 16, hy + 90), (hx - 66, hy + 66)])], rgb("#e4d6b4"), drop=18)
    for x in (hx - 58, hx + 2):
        if pose == "hit": s.line([(x - 16, hy - 8), (x + 16, hy)], 9)
        else: s.group([curve([(x - 20, hy - 6), (x, hy - 20), (x + 20, hy - 4), (x, hy + 6)])], INK, w=0, dark=0, light=0); s.glow(x, hy - 7, 26, light, 220); s.group([oval(x, hy - 7, 7, 7)], rgb("#efe6ff"), w=0, dark=0, light=0)
    s.line([(hx - 56, hy + 46), (hx - 28, hy + 52), (hx + 2, hy + 44)], 7); s.line([(hx + 10, hy - 56), (hx - 8, hy - 20), (hx + 8, hy + 14), (hx - 4, hy + 40)], 6)
    s.group([[(hx + 20, hy - 104), (hx + 50, hy - 190), (hx + 74, hy - 96)]], bronze)
    # Slips of paper that held it still.
    for x, y, a in ((880, 520, 8), (660, 690, -6)):
        c, q = math.cos(math.radians(a)), math.sin(math.radians(a))
        R = lambda u, v: (x + u * c - v * q, y + u * q + v * c)
        s.group([[R(-26, -62), R(26, -62), R(26, 60), R(8, 74), R(-26, 54)]], rgb("#e9cf72"), w=6, drop=10); s.line([R(0, -44), R(-10, -14), R(10, 14), R(0, 44)], 9, rgb("#b5382c"))
    blade(arms[0][2], arms[0][1]); limb(arms[0], wood, 45)
    if pose == "attack": s.line([(60, 250), (30, 420), (90, 600)], 20, rgb("#e6dcff"))
    return s.im

# --- 守观老傀 -----------------------------------------------------------------------------------------------------
def keeper(pose):
    """The old puppet of the ruined temple in its faded robe, a broom in its hands."""
    s = {"idle": Sheet(), "attack": Sheet(-8, .94, (60, 0)), "hit": Sheet(11, .92, (10, 0)), "guard": Sheet(0, (1.02, .95))}[pose]
    robe, robe_d, wood, wood_d, trim = rgb("#7f93a0"), rgb("#566773"), rgb("#a87b52"), rgb("#76533a"), rgb("#d9cfae")
    # The broom: from the butt to the twigs.
    butt, tip = {"idle": ((560, 150), (470, 900)), "attack": ((900, 420), (190, 830)), "hit": ((420, 420), (560, 40)), "guard": ((330, 640), (1130, 380))}[pose]
    hands = {"idle": ((548, 420), (528, 590)), "attack": ((640, 560), (470, 668)), "hit": ((500, 300), (930, 360)), "guard": ((520, 578), (880, 462))}[pose]
    a = math.atan2(tip[1] - butt[1], tip[0] - butt[0]); f, n = (math.cos(a), math.sin(a)), (-math.sin(a), math.cos(a))
    def broom():
        q = lambda along, across: (tip[0] - f[0] * along + n[0] * across, tip[1] - f[1] * along + n[1] * across)
        s.group([tube([butt, q(120, 0)], [12, 13])], wood_d)
        s.group([[q(190, -20), q(190, 20), q(90, 62), q(-20, 92), q(4, 50), q(-34, 22), q(0, -8), q(-34, -36), q(2, -58), q(-16, -90), q(90, -58)]], rgb("#c9a45c"), drop=16)
        for k in (-40, -14, 14, 40): s.line([q(176, k * .3), q(90, k * .8), q(6, k * 1.5)], 6, rgb("#8d6b34"))
        s.group([[q(196, -26), q(196, 26), q(168, 30), q(168, -30)]], rgb("#9c3d34"), w=7, drop=6)
    def sleeve(shoulder, hand, colour):
        mid = ((shoulder[0] + hand[0]) / 2 + 26, (shoulder[1] + hand[1]) / 2 + 40)
        s.group([tube([shoulder, mid, hand], [48, 58, 40]), [(mid[0] - 50, mid[1]), (hand[0] - 34, hand[1] + 14), (hand[0] + 10, hand[1] + 122), (mid[0] + 60, mid[1] + 96)]], colour, marks=[([[(hand[0] - 40, hand[1] - 40), (hand[0] - 14, hand[1] - 40), (hand[0] + 34, hand[1] + 130), (hand[0] - 4, hand[1] + 130)]], trim)])
    def hand_at(p):
        s.group([oval(p[0], p[1], 27, 25)], wood, w=8, drop=10)
        for k in (-9, 3, 14): s.line([(p[0] - 20, p[1] + k), (p[0] - 4, p[1] + k + 2)], 5, wood_d)
    far = pose in ("attack", "guard", "hit")
    if far: sleeve((910, 420), hands[1] if pose != "attack" else hands[0], robe_d)
    # Feet, robe, sash.
    for x, c in ((850, wood_d), (690, wood)): s.group([[(x - 76, 944), (x - 40, 896), (x + 56, 896), (x + 60, 944)]], c)
    s.group([curve([(650, 380), (780, 340), (910, 380), (950, 560), (1000, 760), (1010, 916), (890, 902), (780, 922), (670, 900), (560, 918), (586, 740), (624, 560)])], robe, drop=44,
        marks=[([[(724, 340), (770, 350), (700, 620), (654, 600)]], trim), ([[(560, 868), (1010, 868), (1010, 892), (560, 892)]], robe_d), ([[(610, 700), (690, 690), (700, 780), (622, 792)]], rgb("#94826a")), ([[(860, 780), (930, 770), (944, 846), (872, 852)]], rgb("#6d7f63"))])
    for p in ((622, 700), (690, 694), (700, 776), (628, 786), (868, 786), (926, 776), (938, 842), (876, 848)): s.line([(p[0] - 8, p[1] - 7), (p[0] + 8, p[1] + 7)], 5, trim)
    s.line([(700, 640), (690, 760), (672, 890)], 7, robe_d); s.line([(860, 640), (892, 740), (900, 780)], 7, robe_d)
    s.group([[(618, 584), (946, 576), (954, 630), (612, 640)]], rgb("#6a4a3a"), drop=14); s.group([tube([(700, 630), (676, 720), (692, 800)], [12, 11, 10])], rgb("#6a4a3a"), w=7)
    # A head turned from one block, its grain and its split; two lamps for eyes; a hairpin of jade.
    hx, hy = 772, 236 + (30 if pose == "guard" else 0)
    s.group([tube([(hx + 14, hy + 130), (hx + 10, hy + 80)], [34, 32])], wood_d)
    s.group([oval(hx + 26, hy - 122, 46, 40)], rgb("#4b3a34")); s.line([(hx - 40, hy - 130), (hx + 26, hy - 124), (hx + 98, hy - 116)], 15, rgb("#7fc7a4"), taper=False)
    s.group([curve([(hx - 104, hy - 10), (hx - 78, hy - 84), (hx + 6, hy - 112), (hx + 92, hy - 72), (hx + 104, hy + 14), (hx + 56, hy + 92), (hx - 30, hy + 98), (hx - 88, hy + 56)])], wood, marks=[([curve([(hx - 120, hy - 60), (hx - 40, hy - 96), (hx + 60, hy - 96), (hx + 120, hy - 40), (hx + 120, hy - 140), (hx - 120, hy - 140)])], rgb("#5a4238"))])
    for k in (0, 1, 2): s.line([(hx + 40 + k * 16, hy - 40 + k * 14), (hx + 58 + k * 12, hy + 14), (hx + 40 + k * 10, hy + 62 - k * 10)], 5, wood_d)
    s.line([(hx + 4, hy - 74), (hx + 18, hy - 30), (hx + 2, hy + 6)], 6)
    lamp = rgb("#ffd27a")
    for x in (hx - 62, hx + 8):
        if pose == "hit": s.line([(x - 17, hy - 4), (x, hy + 4), (x + 17, hy - 4)], 9)
        else: s.glow(x, hy - 2, 44, lamp, 170); s.group([oval(x, hy - 2, 19, 13 if pose != "attack" else 9)], lamp, w=7, dark=0, light=0)
        s.line([(x - 24, hy - 34), (x, hy - 42), (x + 24, hy - 32)], 15, rgb("#efeadd"), taper=True)
    s.group([curve([(hx - 60, hy + 40), (hx - 10, hy + 38), (hx + 26, hy + 48), (hx + 6, hy + 120), (hx - 24, hy + 182), (hx - 46, hy + 118)])], rgb("#efeadd"), drop=14); s.line([(hx - 40, hy + 52), (hx - 18, hy + 56), (hx + 6, hy + 52)], 7)
    broom()
    if far: hand_at(hands[1] if pose != "attack" else hands[0])
    sleeve((680, 424), hands[0] if pose != "attack" else hands[1], robe); hand_at(hands[0] if pose != "attack" else hands[1])
    if pose == "attack":
        for k in (0, 1, 2): s.line([(110 + k * 60, 640 + k * 40), (60 + k * 56, 780 + k * 24), (130 + k * 60, 900)], 16, rgb("#f1ead6"))
        for i, (x, y) in enumerate(((150, 720), (250, 640), (330, 720), (90, 850))): s.group([curve([(x - 20, y), (x, y - 13), (x + 22, y + 2), (x, y + 12)])], rgb(("#c98a3f", "#8f9f55")[i % 2]), w=5, drop=5)
    return s.im

# --- 洞府残魂 -----------------------------------------------------------------------------------------------------
def lingering(pose):
    """The cave's old master: robe and court cap still in order, everything below the sash gone to mist."""
    s = {"idle": Sheet(), "attack": Sheet(-10, .94, (40, 0)), "hit": Sheet(13, .92, (20, 0)), "guard": Sheet(0, (1.02, .96))}[pose]
    robe, robe_d, skin, trim, cap = rgb("#4f6f8c"), rgb("#33495f"), rgb("#b9d3d0"), rgb("#a9c7c4"), rgb("#26303f")
    fire = rgb("#7fe3d2")
    s.glow(770, 520, 380, fire, 40)
    hands = {"idle": ((540, 560), (990, 640)), "attack": ((330, 400), (560, 560)), "hit": ((470, 300), (1080, 330)), "guard": ((600, 500), (760, 560))}[pose]
    def sleeve(shoulder, hand, colour, sway):
        mid = ((shoulder[0] + hand[0]) / 2 + sway, (shoulder[1] + hand[1]) / 2 + 34)
        x, y = hand
        s.group([tube([shoulder, mid, hand], [52, 62, 46]), curve([(mid[0] - 56, mid[1] + 6), (x - 34, y), (x + 36, y + 8), (x + 46, y + 120), (x + 14, y + 190), (x - 6, y + 142), (x - 34, y + 210), (mid[0] + 30, mid[1] + 130)])], colour, marks=[([curve([(x - 52, y - 40), (x - 18, y - 36), (x + 10, y + 110), (x - 30, y + 214), (x - 66, y + 120)])], trim)])
    def hand_at(q, claw):
        s.group([oval(q[0], q[1], 25, 22)], skin, w=7, drop=8)
        for k in (-1, 0, 1):
            tip = (q[0] - 46 if claw else q[0] - 24, q[1] + k * (22 if claw else 11) + (0 if claw else 24))
            s.group([tube([(q[0] - 8, q[1] + k * 11), tip], [9, 5])], skin, w=6, drop=5)
    def flame(x, y, k):
        s.glow(x, y, 120 * k, fire, 150)
        s.group([curve([(x, y - 118 * k), (x + 30 * k, y - 46 * k), (x + 46 * k, y + 6 * k), (x, y + 44 * k), (x - 46 * k, y + 6 * k), (x - 20 * k, y - 34 * k)])], fire, w=7, drop=10)
        s.group([curve([(x + 4, y - 52 * k), (x + 20 * k, y), (x, y + 28 * k), (x - 20 * k, y + 2)])], rgb("#eafff6"), w=0, dark=0, light=0)
    sleeve((900, 420), hands[1], robe_d, 34)
    if pose != "guard": hand_at(hands[1], False)
    # The robe, its skirts already mist.
    s.group([curve([(640, 390), (770, 340), (900, 390), (936, 560), (960, 730), (1010, 880), (930, 852), (890, 960), (820, 868), (760, 984), (700, 866), (620, 950), (610, 850), (540, 880), (600, 720), (616, 550)])], robe, drop=46,
        marks=[([[(712, 340), (764, 356), (700, 640), (650, 620)]], trim), ([[(780, 356), (828, 344), (740, 640), (694, 640)]], rgb("#e2ecdf"))])
    s.group([[(612, 600), (942, 590), (948, 642), (608, 654)]], rgb("#6f5a37"), drop=12); s.group([oval(706, 624, 27, 27)], rgb("#d8efe0"), w=7, drop=8)
    for q in (((690, 690), (672, 780), (690, 880)), ((820, 690), (838, 780), (822, 870)), ((890, 690), (912, 780), (930, 840))): s.line(list(q), 7, robe_d)
    hx, hy = 762, 238 + (26 if pose == "guard" else 0)
    # Hair adrift behind, then the long hollow face.
    for k, sway in ((0, 0), (1, 34), (2, 66)): s.group([tube([(hx + 60, hy - 40 + k * 26), (hx + 150 + sway, hy + 10 + k * 40), (hx + 200 + sway, hy - 20 + k * 66)], [24, 17, 4])], rgb("#7d8f9b"), w=7)
    s.group([tube([(hx + 12, hy + 128), (hx + 10, hy + 76)], [30, 28])], rgb("#8fb0b0"))
    s.group([curve([(hx - 88, hy - 34), (hx - 40, hy - 94), (hx + 48, hy - 94), (hx + 88, hy - 30), (hx + 72, hy + 46), (hx + 18, hy + 112), (hx - 28, hy + 110), (hx - 72, hy + 44)])], skin, drop=26)
    s.group([curve([(hx - 100, hy - 46), (hx - 72, hy - 104), (hx + 60, hy - 108), (hx + 100, hy - 44), (hx + 40, hy - 66), (hx - 44, hy - 68)])], cap, drop=10)
    s.group([[(hx - 44, hy - 98), (hx - 34, hy - 196), (hx + 46, hy - 200), (hx + 56, hy - 100)]], cap, drop=12); s.line([(hx - 92, hy - 138), (hx + 6, hy - 142), (hx + 112, hy - 150)], 13, rgb("#d6b56a"), taper=False)
    for x in (hx - 52, hx + 10):
        if pose == "hit": s.line([(x - 20, hy - 14), (x + 2, hy + 2), (x + 22, hy - 16)], 9)
        else: s.group([curve([(x - 26, hy - 8), (x, hy - 26), (x + 26, hy - 4), (x + 2, hy + 18)])], INK, w=0, dark=0, light=0); s.glow(x, hy - 2, 30, fire, 150); s.group([oval(x, hy - 2, 9, 9)], rgb("#eafff6"), w=0, dark=0, light=0)
    s.line([(hx - 84, hy - 34), (hx - 54, hy - 46), (hx - 30, hy - 34)], 11, rgb("#dfe9e6")); s.line([(hx - 6, hy - 36), (hx + 22, hy - 48), (hx + 46, hy - 32)], 11, rgb("#dfe9e6"))
    s.line([(hx - 68, hy + 26), (hx - 52, hy + 50), (hx - 58, hy + 66)], 5, rgb("#7fa0a2")); s.line([(hx + 44, hy + 22), (hx + 34, hy + 50), (hx + 40, hy + 66)], 5, rgb("#7fa0a2"))
    if pose in ("attack", "hit"): s.group([oval(hx - 14, hy + 66, 22, 28 if pose == "attack" else 15)], INK, w=0, dark=0, light=0)
    else: s.line([(hx - 38, hy + 64), (hx - 12, hy + 60), (hx + 14, hy + 68)], 7)
    # The crack that will let the dark out, and the thin beard.
    s.line([(hx + 40, hy - 74), (hx + 58, hy - 30), (hx + 44, hy + 2), (hx + 62, hy + 40)], 6); s.line([(hx + 58, hy - 30), (hx + 76, hy - 18)], 5)
    for k in (-1, 0, 1): s.line([(hx - 8 + k * 14, hy + 104), (hx - 12 + k * 20, hy + 160), (hx - 2 + k * 14, hy + 220 - abs(k) * 36)], 9, rgb("#dfe9e6"))
    if pose == "guard":
        sleeve((668, 424), (520, 600), robe, 10)
        # His own tablet, held before him; the name on it worn flat.
        s.group([[(540, 392), (560, 350), (680, 350), (700, 392), (700, 700), (540, 700)]], rgb("#5c3b30"), drop=20); s.group([[(572, 404), (668, 404), (668, 660), (572, 660)]], rgb("#c9a765"), w=7, drop=10)
        for y in (446, 506, 566, 620): s.line([(602, y), (622, y + 8), (642, y - 2)], 7, rgb("#8d6f3c"))
        s.group([[(516, 700), (724, 700), (738, 744), (502, 744)]], rgb("#5c3b30"), drop=10)
        hand_at((712, 560), False); hand_at((546, 610), False)
    else: sleeve((668, 424), hands[0], robe, 10); hand_at(hands[0], True)
    if pose == "idle": flame(hands[0][0] - 56, hands[0][1] - 66, .8)
    if pose == "attack":
        flame(190, 400, 1.15)
        for k in (0, 1, 2): s.line([(300, 300 + k * 100), (190, 270 + k * 120), (60, 300 + k * 110)], 13, fire)
    for x, y, r in ((560, 930, 15), (1040, 800, 12), (1080, 700, 8), (640, 1000, 10), (940, 990, 13)): s.glow(x, y, r * 4, fire, 150); s.group([oval(x, y, r, r)], rgb("#d5fff2"), w=0, dark=0, light=0)
    # Solid at the head, thinning to nothing at the hem.
    im, h = s.im, s.im.height
    fade = Image.new("L", (1, h)); fade.putdata([int(238 if y < h * .6 else 238 - 206 * min(1, (y / h - .6) / .34)) for y in range(h)])
    im.putalpha(ImageChops.multiply(im.getchannel("A"), fade.resize(im.size)))
    return im

# --- the painted ones, in other colours --------------------------------------------------------------------------
def recolour(path, crop, keep, ramp):
    im = Image.open(path).convert("RGBA").crop(crop)
    grey = ImageEnhance.Contrast(im.convert("RGB").convert("L")).enhance(1.15)
    table = [[], [], []]
    for v in range(256):
        t = v / 255 * (len(ramp) - 1); k = min(int(t), len(ramp) - 2); c = mix(rgb(ramp[k]), rgb(ramp[k + 1]), t - k)
        for i in range(3): table[i].append(c[i])
    toned = Image.merge("RGB", [grey.point(t) for t in table])
    out = Image.blend(im.convert("RGB"), toned, keep).convert("RGBA"); out.putalpha(im.getchannel("A"))
    return out

def shadow_wolf():
    atlas = "assets/art/beasts_atlas_v1.png"; ramp = ["#120d1c", "#2c2140", "#53407a", "#8f7cc4", "#d9cdf6"]
    stand, leap = (recolour(atlas, box, .92, ramp) for box in ((0, 0, 768, 464), (768, 0, 1536, 464)))
    sheet = Image.new("RGBA", (1536, 1024))
    def place(im, x, y, turn=0, squash=1.0, trail=0):
        im = im.resize((im.width, int(im.height * squash)))
        if turn: im = im.rotate(turn, Image.BICUBIC)
        for k in range(trail, 0, -1):
            ghost = im.copy(); ghost.putalpha(im.getchannel("A").point(lambda v: int(v * .2 / k)))
            sheet.alpha_composite(ghost, (x + 36 * k, y)) if x + 36 * k + im.width <= 1536 + 200 and x + 36 * k < 1536 else None
        sheet.alpha_composite(im, (x, y))
    hurt = stand.rotate(-9, Image.BICUBIC, expand=True); hurt.thumbnail((740, 470))
    place(stand, 0, 40); place(leap, 768, 40, 0, 1, 1); place(hurt, 14, 540); place(stand, 768, 600, 0, .88)
    return sheet

def pine_snake():
    return recolour("assets/art/battle/qinglin_snake.png", (0, 0, 1536, 1024), .8, ["#1c1512", "#4a3320", "#80603a", "#b9945c", "#f0e0b4"])

BEASTS = {"chiban_bao": leopard, "ye_zhu": boar, "yin_fu": bat, "xue_zhu": spider, "huo_yi": ants, "shi_kui": golem, "canzhen_kui": puppet, "shouguan_kui": keeper, "dongfu_canhun": lingering}
if __name__ == "__main__":
    for name in sys.argv[1:] or list(BEASTS) + ["ying_lang", "songwen_mang"]:
        if name in BEASTS:
            sheet = Image.new("RGBA", (1536, 1024))
            for i, pose in enumerate(("idle", "attack", "hit", "guard")):
                sheet.paste(BEASTS[name](pose).resize((768, 512), Image.LANCZOS), ((i % 2) * 768, (i // 2) * 512))
        else: sheet = shadow_wolf() if name == "ying_lang" else pine_snake()
        sheet.save(OUT + name + ".png", optimize=True); print(name)
