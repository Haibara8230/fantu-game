"""Draws the 序章's pictures (data/prologue.json): the bridge before the closing gate, the child in the gap,
the water rising, the gate shut, and the duel's stage on the bridge. Flat colours, ink outlines, one warm
light in the gate. Run from the project root: python tools/art/make_dream_art.py
Nothing here is random but the seeded waves and stones, so a run always gives the same pictures."""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter

S = 2
W, H = 1920, 1080
OUT = "assets/art/story/"
INK = (14, 20, 28)
SKY = [(18, 30, 46), (22, 39, 56), (27, 49, 66), (34, 61, 78), (43, 75, 90)]
WALL, WALL_LIT, WALL_DARK = (58, 74, 84), (82, 98, 104), (40, 53, 64)
ROOF, ROOF_LIT = (31, 58, 66), (52, 92, 96)
DOOR, DOOR_LIT, DOOR_DARK = (92, 46, 38), (134, 68, 48), (62, 32, 32)
GOLD, LIGHT, LIGHT_DEEP = (201, 158, 84), (255, 226, 158), (240, 176, 92)
STONE, STONE_LIT, STONE_DARK = (92, 104, 108), (124, 134, 132), (64, 76, 84)
WATER, WATER_LIT, WATER_DARK = (24, 62, 80), (74, 132, 146), (15, 40, 56)
CROWD = [(74, 48, 44), (92, 60, 48), (60, 42, 46)]


class Page:
    def __init__(self, seed):
        self.im = Image.new("RGB", (W * S, H * S), SKY[0])
        self.d = ImageDraw.Draw(self.im)
        self.r = random.Random(seed)
        self.dy = 0
        self.k = 1.0

    def poly(self, pts, fill, line=INK, width=4):
        pts = [((960 + (x - 960) * self.k) * S, (y * self.k + self.dy) * S) for x, y in pts]
        self.d.polygon(pts, fill=fill)
        if line:
            self.d.line(pts + pts[:2], fill=line, width=width * S, joint="curve")

    def line(self, pts, fill=INK, width=3):
        self.d.line([((960 + (x - 960) * self.k) * S, (y * self.k + self.dy) * S) for x, y in pts], fill=fill, width=int(width * S), joint="curve")

    def oval(self, x, y, rx, ry, fill, line=INK, width=4):
        x, y, rx, ry = 960 + (x - 960) * self.k, y * self.k + self.dy, rx * self.k, ry * self.k
        self.d.ellipse([(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S], fill=fill, outline=line, width=width * S if line else 0)

    def glow(self, x, y, radius, color, strength):
        """A soft light over what is drawn."""
        x, y, radius = 960 + (x - 960) * self.k, y * self.k + self.dy, radius * self.k
        small = Image.new("L", (W // 4, H // 4), 0)
        ImageDraw.Draw(small).ellipse([(x - radius * .55) / 4, (y - radius * .55) / 4, (x + radius * .55) / 4, (y + radius * .55) / 4], fill=int(255 * strength))
        mask = small.filter(ImageFilter.GaussianBlur(radius / 4 * .32)).resize(self.im.size, Image.BICUBIC)
        self.im.paste(Image.new("RGB", self.im.size, color), (0, 0), mask)
        self.d = ImageDraw.Draw(self.im)

    def save(self, path, box=None, size=(W, H)):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        im = self.im if box is None else self.im.crop([v * S for v in box])
        im.resize(size, Image.LANCZOS).save(path, optimize=True)
        print(path, size)


def sky(p, horizon):
    for i, color in enumerate(SKY):
        top = horizon * i / len(SKY)
        pts = [(x, top + 14 * math.sin(x * .004 + i * 1.7)) for x in range(-20, W + 41, 20)]
        p.poly(pts + [(W + 20, horizon + 20), (-20, horizon + 20)], color, None)
    # The river overhead, running the wrong way.
    upper = [(x, 250 - x * .11 + 26 * math.sin(x * .005)) for x in range(-20, W + 41, 20)]
    lower = [(x, y + 92 + 22 * math.sin(x * .007 + 1)) for x, y in upper]
    p.poly(upper + lower[::-1], (52, 98, 116), INK, 3)
    for k in range(5):
        a = 14 + k * 17
        start = p.r.randint(0, 500)
        while start < W:
            run = p.r.randint(120, 330)
            p.line([(x, 250 - x * .11 + 26 * math.sin(x * .005) + a + 5 * math.sin(x * .03)) for x in range(start, start + run, 12)], (122, 178, 184), 2.5)
            start += run + p.r.randint(90, 300)


def roof(p, x0, x1, y, rise):
    mid = (x0 + x1) / 2
    over = (x1 - x0) * .14
    left = [(x0 - over, y - 10), (x0 + over * .4, y - rise * .32), (mid - (x1 - x0) * .2, y - rise)]
    right = [(2 * mid - x, yy) for x, yy in left[::-1]]
    p.poly(left + right + [(x1 + over * .5, y + 12), (x0 - over * .5, y + 12)], ROOF)
    for i in range(1, 9):
        t = i / 9
        p.line([(mid - (x1 - x0) * .2 + (x1 - x0) * .4 * t, y - rise + 4), (x0 - over * .3 + (x1 - x0 + over * .6) * t, y + 8)], ROOF_LIT, 2)
    p.line([(x0 - over * .5, y + 12), (x1 + over * .5, y + 12)], GOLD, 4)
    p.poly([(mid - (x1 - x0) * .22, y - rise - 12), (mid + (x1 - x0) * .22, y - rise - 12), (mid + (x1 - x0) * .2, y - rise + 3), (mid - (x1 - x0) * .2, y - rise + 3)], ROOF_LIT)


def wall(p, base):
    for side in (-1, 1):
        far = 960 + side * 1000
        near = 960 + side * 300
        p.poly([(near, base - 420), (far, base - 330), (far, base + 6), (near, base + 6)], WALL)
        for row in range(1, 8):
            t = row / 8
            p.line([(near, base - 420 * (1 - t)), (far, base - 330 * (1 - t))], WALL_DARK, 2.5)
            for col in range(9):
                x = near + side * (40 + col * 80 + (row % 2) * 40)
                if abs(x - 960) < 1000:
                    p.line([(x, base - 420 * (1 - t) + abs(x - near) * .128 * (1 - t)), (x, base - 420 * (1 - t) + 48)], WALL_DARK, 2)
        for i in range(9):
            x = near + side * (20 + i * 82)
            y = base - 420 + abs(x - near) * .128
            p.poly([(x, y - 34), (x + side * 46, y - 28), (x + side * 46, y + 8), (x, y + 4)], WALL_LIT)
    # The gatehouse.
    p.poly([(560, base - 520), (1360, base - 520), (1390, base + 8), (530, base + 8)], WALL_LIT)
    p.poly([(530, base - 560), (1390, base - 560), (1390, base - 508), (530, base - 508)], STONE_DARK)
    p.poly([(640, base - 690), (1280, base - 690), (1280, base - 560), (640, base - 560)], DOOR_DARK)
    for i in range(7):
        x = 672 + i * 90
        p.poly([(x, base - 668), (x + 52, base - 668), (x + 52, base - 584), (x, base - 584)], LIGHT_DEEP if i in (2, 4) else (46, 38, 44), INK, 3)
    roof(p, 610, 1310, base - 690, 130)


def crest(p, x, y, r):
    p.oval(x, y, r, r, STONE_DARK)
    p.oval(x, y, r * .74, r * .74, GOLD, INK, 3)
    for k in range(3):
        a = k * math.tau / 3 - math.pi / 2
        p.line([(x + math.cos(a + t * .22) * r * (.1 + t * .11), y + math.sin(a + t * .22) * r * (.1 + t * .11)) for t in range(6)], STONE_DARK, 4)


def gate(p, base, gap):
    """The gateway 460 wide; its two leaves leave `gap` between them, lit from within."""
    arch = [(730, base + 6)] + [(960 - 230 * math.cos(a * math.pi / 16), base - 260 - 150 * math.sin(a * math.pi / 16)) for a in range(17)] + [(1190, base + 6)]
    p.poly(arch, LIGHT_DEEP, INK, 6)
    if gap > 0:
        lintel = [(960 + gap * (i / 12 - .5), base - 260 - 150 * math.sqrt(1 - (gap * (i / 12 - .5) / 230) ** 2)) for i in range(13)]
        p.poly(lintel + [(960 + gap / 2, base + 6), (960 - gap / 2, base + 6)], LIGHT, None)
        p.line(lintel, INK, 5)
        # Those inside, row behind row, looking out.
        for row in range(3):
            y = base - 118 + row * 34
            x = 960 - gap / 2 + 6 + (row % 2) * 13
            while x < 960 + gap / 2:
                h = p.r.randint(-9, 9)
                p.poly([(x - 21, base + 4), (x - 18, y + 34 + h), (x + 18, y + 34 + h), (x + 21, base + 4)], CROWD[row], INK, 2)
                p.oval(x, y + 18 + h, 12, 14, CROWD[row], INK, 2)
                x += 30
    for side in (-1, 1):
        inner = 960 + side * gap / 2
        outer = 960 + side * 230
        if abs(outer - inner) < 6:
            continue
        steps = 14
        top = []
        for i in range(steps + 1):
            x = inner + (outer - inner) * i / steps
            u = min(1, abs(x - 960) / 230)
            top.append((x, base - 260 - 150 * math.sqrt(max(0, 1 - u * u))))
        p.poly(top + [(outer, base + 6), (inner, base + 6)], DOOR, INK, 5)
        p.line([(inner, top[0][1] + 6), (inner, base + 2)], LIGHT_DEEP if gap > 0 else INK, 5)
        cols = max(1, int(abs(outer - inner) / 44))
        for c in range(cols):
            for r in range(6):
                x = inner + side * (24 + c * 44)
                y = base - 40 - r * 50
                if abs(x - 960) < 212:
                    p.oval(x, y, 8, 8, GOLD, INK, 2)
        if abs(outer - inner) > 90:
            p.oval(inner + side * 34, base - 150, 20, 24, GOLD, INK, 4)
            p.oval(inner + side * 34, base - 146, 11, 14, DOOR_DARK, INK, 2)
    crest(p, 960, base - 462, 42)
    if gap > 0:
        p.glow(960, base - 170, 260 + gap, (255, 214, 140), .34)


def water(p, top):
    p.poly([(-20, top), (W + 20, top), (W + 20, H + 20), (-20, H + 20)], WATER, INK, 4)
    y = top + 14
    while y < H:
        depth = (y - top) / (H - top)
        x = p.r.randint(-200, 0)
        while x < W:
            run = int(p.r.randint(70, 180) * (.6 + depth * 1.5))
            wave = [(x + t * run / 12, y + (5 + 13 * depth) * math.sin(t / 12 * math.pi)) for t in range(13)]
            p.line(wave, WATER_LIT if p.r.random() < .4 else WATER_DARK, 2 + 3 * depth)
            x += run + p.r.randint(30, 170)
        y += 15 + 30 * depth


def lamp(p, x, y, k, lit=True):
    p.poly([(x - 15 * k, y), (x + 15 * k, y), (x + 19 * k, y - 26 * k), (x + 13 * k, y - 48 * k), (x - 13 * k, y - 48 * k), (x - 19 * k, y - 26 * k)], LIGHT if lit else STONE_DARK, INK, 3)
    p.poly([(x - 23 * k, y - 47 * k), (x + 23 * k, y - 47 * k), (x, y - 68 * k)], ROOF, INK, 3)
    if lit:
        p.glow(x, y - 24 * k, 110 * k, (255, 208, 130), .42)


def bridge(p, base, near, far=235, lit=6):
    """The deck from the gate's sill to the bottom edge, `near` half-wide there."""
    def across(y):
        return far + (near - far) * ((y - base) / (H - base)) ** 1.25
    ys = [base + (H + 10 - base) * i / 24 for i in range(25)]
    left = [(960 - across(y), y) for y in ys]
    right = [(960 + across(y), y) for y in ys]
    p.poly(left + right[::-1], STONE, INK, 6)
    rows = [base + (H - base) * (i / 9) ** 1.7 for i in range(1, 10)]
    last = base
    for i, y in enumerate(rows):
        half = across(y)
        p.line([(960 - half, y), (960 + half, y)], STONE_DARK, 2 + i * .5)
        for c in range(-4, 5):
            t = (c + (i % 2) * .5) / 4.5
            if abs(t) < 1:
                p.line([(960 + t * across(last), last), (960 + t * half, y)], STONE_DARK, 1.5 + i * .4)
        for _ in range(2):
            t = p.r.uniform(-.85, .7)
            yy = (last + y) / 2
            p.line([(960 + t * across(yy), yy), (960 + (t + .09) * across(yy), yy)], STONE_LIT, 2 + i * .3)
        last = y
    for side in (-1, 1):
        rail = [(960 + side * across(y), y) for y in ys]
        tall = [(x, y - 26 - 150 * ((y - base) / (H - base)) ** 1.2) for x, y in rail]
        p.poly(rail + tall[::-1], STONE_DARK, INK, 4)
        p.line(tall, STONE_LIT, 7)
        for i in range(6):
            t = (i / 5.4) ** 1.6
            y = base + 8 + (H - base) * t
            k = .45 + t * 1.5
            x = 960 + side * across(y)
            high = y - 40 * k - 105 * t
            p.poly([(x - 13 * k, y + 4), (x - 11 * k, high), (x + 11 * k, high), (x + 13 * k, y + 4)], STONE_LIT, INK, 4)
            lamp(p, x, high, k * .8, i < lit)


def flood(p, top, base):
    """The water over the deck: a sheet from the bottom edge up to `top`."""
    edge = [(x, top + 16 * math.sin(x * .013) + 9 * math.sin(x * .041)) for x in range(-20, W + 41, 14)]
    over = Image.new("RGB", p.im.size, WATER)
    mask = Image.new("L", p.im.size, 0)
    ImageDraw.Draw(mask).polygon([(x * S, y * S) for x, y in edge + [(W + 20, H + 20), (-20, H + 20)]], fill=205)
    p.im.paste(over, (0, 0), mask)
    p.d = ImageDraw.Draw(p.im)
    p.line(edge, (190, 226, 226), 6)
    p.line([(x, y + 9) for x, y in edge], WATER_LIT, 4)
    for _ in range(46):
        y = p.r.uniform(top + 34, H)
        k = (y - top) / (H - top)
        x = p.r.uniform(-60, W)
        run = 60 + 190 * k
        p.line([(x + t * run / 10, y + (4 + 9 * k) * math.sin(t / 10 * math.pi)) for t in range(11)], WATER_LIT, 2 + 2 * k)


def shade(p, x, foot, tall):
    """The one that stands up out of the water: a person's outline, water all through."""
    k = tall / 400
    def at(pts):
        return [(x + a * k, foot - b * k) for a, b in pts]
    body = [(-92, -6), (-78, 120), (-60, 226), (-70, 292), (-40, 322), (-20, 330), (20, 330), (42, 320), (72, 288), (60, 222), (82, 118), (96, -6)]
    p.poly(at(body), (34, 84, 104), INK, 6)
    p.oval(x, foot - 362 * k, 30 * k, 38 * k, (40, 94, 114), INK, 5)
    p.poly(at([(-14, 396), (14, 396), (18, 428), (0, 442), (-18, 428)]), (34, 84, 104), INK, 5)
    p.poly(at([(66, 292), (118, 196), (104, 182), (52, 262)]), (40, 94, 114), INK, 5)
    p.poly(at([(100, 196), (118, 184), (206, 14), (194, 6)]), (150, 200, 206), INK, 4)
    for a, b, run in [(-58, 60, 96), (-40, 120, 74), (-46, 180, 88), (-30, 238, 62), (-48, 290, 80), (-16, 362, 34)]:
        p.line([(x + (a + t * run / 8) * k, foot - (b + 7 * math.sin(t / 8 * math.tau)) * k) for t in range(9)], (120, 180, 190), 3.5)
    for a in (-120, -60, 0, 60, 120):
        p.oval(x + a * k, foot + 5, 40 * k, 9 * k, None, (190, 226, 226), 3)


def front(gap, seed=5, high=None, figure=False, near=880, lit=6, far=235):
    p = Page(seed)
    base = 640
    sky(p, base)
    wall(p, base)
    gate(p, base, gap)
    water(p, base + 4)
    bridge(p, base, near, far, lit)
    if gap > 0:
        p.glow(960, base + 70, 200 + gap, (255, 214, 140), .22)
    if figure:
        shade(p, 960, 800, 300)
    if high is not None:
        flood(p, high, base)
    return p


def child():
    """Close on the gap: a door leaf on either hand, those behind in the light, the child and the lamp."""
    p = Page(9)
    p.poly([(-10, -10), (W + 10, -10), (W + 10, H + 700), (-10, H + 700)], LIGHT_DEEP, None)
    p.poly([(560, -10), (1360, -10), (1360, H + 700), (560, H + 700)], LIGHT, None)
    # The people keep clear of the words along the bottom: a size down and higher up.
    p.k, p.dy = .74, -200
    for row, (y, k) in enumerate([(300, 1.0), (390, 1.25), (500, 1.5)]):
        x = 420 + row * 40
        while x < 1520:
            if row < 2 or abs(x - 960) > 190:
                h = p.r.randint(-24, 24)
                tone = [(196, 138, 92), (158, 104, 78), (112, 74, 66)][row]
                p.poly([(x - 86 * k, H + 700), (x - 74 * k, y + 120 * k + h), (x - 24 * k, y + 78 * k + h), (x + 24 * k, y + 78 * k + h), (x + 74 * k, y + 120 * k + h), (x + 86 * k, H + 700)], tone, INK, 4)
                p.oval(x, y + 22 * k + h, 40 * k, 50 * k, tone, INK, 4)
                dark = tuple(int(v * .62) for v in tone)
                p.oval(x + p.r.randint(-8, 8), y - 36 * k + h, 17 * k, 15 * k, dark, INK, 4)
                cap = [(x - 40 * k * math.cos(a * math.pi / 10), y + 18 * k + h - 48 * k * math.sin(a * math.pi / 10)) for a in range(11)]
                p.poly(cap + [(x + 22 * k, y + 6 * k + h), (x, y - 4 * k + h), (x - 22 * k, y + 6 * k + h)], dark, INK, 3)
            x += 118 * k
    p.k, p.dy = 1.0, 0
    for side in (-1, 1):
        inner = 960 + side * 372
        outer = 960 + side * 980
        p.poly([(inner, -10), (outer, -10), (outer, H + 700), (inner, H + 700)], DOOR, INK, 8)
        p.poly([(inner, -10), (inner + side * 26, -10), (inner + side * 26, H + 700), (inner, H + 700)], DOOR_LIT, INK, 5)
        for r in range(8):
            for c in range(4):
                p.oval(inner + side * (104 + c * 138), 80 + r * 190, 30, 30, GOLD, INK, 5)
                p.oval(inner + side * (104 + c * 138) - 8, 72 + r * 190, 9, 8, LIGHT, None)
    p.k, p.dy = .74, -200
    cx = 960
    skin, skin_dark, hair = (250, 214, 178), (222, 168, 130), (38, 30, 36)
    robe, robe_dark = (92, 128, 120), (62, 94, 92)
    p.poly([(cx - 178, H + 700), (cx - 152, 860), (cx - 104, 786), (cx - 40, 764), (cx + 40, 764), (cx + 104, 786), (cx + 152, 860), (cx + 178, H + 700)], robe, INK, 6)
    p.poly([(cx + 40, 764), (cx + 104, 786), (cx + 152, 860), (cx + 178, H + 700), (cx + 96, H + 700), (cx + 80, 850)], robe_dark, None)
    p.poly([(cx - 34, 760), (cx + 34, 760), (cx, 846)], skin_dark, INK, 4)
    p.line([(cx - 44, 762), (cx + 14, 868), (cx + 30, H + 700)], (228, 214, 186), 13)
    p.line([(cx + 44, 762), (cx - 4, 846)], (228, 214, 186), 13)
    # Hair behind, face, fringe, two tufts.
    for side in (-1, 1):
        p.oval(cx + side * 104, 498, 44, 42, hair, INK, 5)
        p.line([(cx + side * 78, 530), (cx + side * 98, 536)], (176, 62, 48), 13)
    p.oval(cx, 620, 134, 144, hair, INK, 6)
    face = [(cx - 106, 606), (cx - 100, 678), (cx - 66, 738), (cx, 768), (cx + 66, 738), (cx + 100, 678), (cx + 106, 606), (cx + 74, 536), (cx - 74, 536)]
    p.poly(face, skin, INK, 5)
    p.poly([(cx + 40, 758), (cx + 66, 738), (cx + 100, 678), (cx + 106, 606), (cx + 88, 566), (cx + 78, 670)], skin_dark, None)
    p.poly([(cx - 122, 632), (cx - 126, 560), (cx - 66, 494), (cx, 480), (cx + 66, 494), (cx + 126, 560), (cx + 122, 632), (cx + 92, 584), (cx + 58, 598), (cx + 28, 574), (cx - 8, 604), (cx - 44, 576), (cx - 80, 604)], hair, INK, 4)
    for side in (-1, 1):
        x = cx + side * 48
        p.oval(x, 662, 15, 20, (44, 32, 34), None)
        p.oval(x - 5, 654, 5.5, 7, (255, 250, 236), None)
        p.line([(x - 21, 643), (x - 6, 636), (x + 12, 637), (x + 21, 645)], INK, 6)
        p.line([(x - 20, 612 - side * 1), (x + 18, 612 + side * 1)], hair, 5)
        p.oval(cx + side * 74, 700, 17, 9, (244, 180, 150), None)
    p.line([(cx - 5, 694), (cx + 3, 701)], skin_dark, 4)
    p.line([(cx - 15, 727), (cx, 723), (cx + 15, 727)], (142, 72, 62), 5)
    # The lamp held up in both hands.
    p.poly([(cx - 74, 1010), (cx + 74, 1010), (cx + 88, 930), (cx + 66, 862), (cx - 66, 862), (cx - 88, 930)], (255, 238, 184), INK, 6)
    for k in (-40, 0, 40):
        p.line([(cx + k, 864), (cx + k * 1.28, 930), (cx + k, 1008)], (214, 152, 78), 4)
    p.poly([(cx - 78, 840), (cx + 78, 840), (cx + 70, 866), (cx - 70, 866)], DOOR_LIT, INK, 5)
    p.poly([(cx - 78, 1006), (cx + 78, 1006), (cx + 66, 1034), (cx - 66, 1034)], DOOR_LIT, INK, 5)
    for side in (-1, 1):
        p.poly([(cx + side * 150, H + 700), (cx + side * 128, 1000), (cx + side * 84, 960), (cx + side * 66, 984), (cx + side * 92, H + 700)], robe, INK, 5)
        p.oval(cx + side * 78, 968, 24, 21, skin, INK, 5)
    p.glow(cx, 935, 430, (255, 222, 150), .3)
    p.k, p.dy = 1.0, 0
    # Night on the near side of the leaves.
    for side in (-1, 1):
        p.glow(960 + side * 1000, 560, 900, (18, 30, 46), .74)
    return p


if __name__ == "__main__":
    front(250).save(OUT + "dream_gate.png")
    child().save(OUT + "dream_child.png")
    front(84, high=792, figure=True, lit=4).save(OUT + "dream_flood.png")
    front(0, high=960, lit=1).save(OUT + "dream_shut.png")
    front(84, seed=12, near=1650, far=760, lit=6).save("assets/art/battle/dream_bridge.png", (0, 130, W, 953), (1916, 821))
