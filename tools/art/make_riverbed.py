"""The bed of the river at 白鹭渡 (scenes.json river_mark): a cut left by a sword in a slab of green stone,
from which the water still keeps away. The boat's hull and its pole come down from above. All of it is
drawn here; what matters keeps to the upper half, over the scroll. Run from the project root:
python tools/art/make_riverbed.py"""
import math, random
from PIL import Image, ImageDraw, ImageFilter

W, H, S = 1920, 1080, 2
OUT = "assets/art/scenes/ferry_riverbed.png"
INK = (16, 40, 52, 255)
rnd = random.Random(30)
# The bed is drawn this much higher than its numbers say: the scroll with three choices covers from 464 down.
LIFT = 0

def px(points):
    return [(x * S, (y - LIFT) * S) for x, y in points]

def curve(points, steps=16):
    """A smooth closed outline through the points (Catmull-Rom)."""
    out, n = [], len(points)
    for i in range(n):
        a, b, c, d = points[i - 1], points[i], points[(i + 1) % n], points[(i + 2) % n]
        for k in range(steps):
            t = k / steps
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out

def shape(d, points, fill, width=3):
    line = px(curve(points))
    d.polygon(line, fill=fill)
    d.line(line + line[:2], fill=INK, width=width * S, joint="curve")

def stone(im, x, y, w, h, body, light):
    """A river stone: a flat body, one light plane on its top, an ink edge."""
    wobble = [rnd.uniform(.88, 1.08) for _ in range(9)]
    ring = [(x + math.cos(math.tau * i / 9) * w * .5 * wobble[i], y + math.sin(math.tau * i / 9) * h * .5 * wobble[i]) for i in range(9)]
    d = ImageDraw.Draw(im)
    shape(d, ring, body)
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).polygon(px(curve(ring)), fill=255)
    top = Image.new("L", im.size, 0)
    ImageDraw.Draw(top).ellipse([(x - w * .5) * S, (y - LIFT - h * .78) * S, (x + w * .42) * S, (y - LIFT + h * .02) * S], fill=255)
    lit = Image.new("RGBA", im.size, light)
    both = Image.composite(top, Image.new("L", im.size, 0), mask)
    im.paste(lit, (0, 0), both)
    d.line(px(curve(ring)) + px(curve(ring))[:2], fill=INK, width=3 * S, joint="curve")

def main():
    global LIFT
    # Water: light above, dark below.
    small = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / H
        a, b, c = (126, 190, 192), (52, 122, 138), (20, 58, 78)
        k = t / .45 if t < .45 else (t - .45) / .55
        u, v = (a, b) if t < .45 else (b, c)
        small.putpixel((0, y), tuple(int(u[i] + (v[i] - u[i]) * min(1, k)) for i in range(3)))
    im = small.resize((W * S, H * S)).convert("RGBA")
    # Shafts of light.
    rays = Image.new("RGBA", im.size, (222, 246, 232, 0))
    d = ImageDraw.Draw(rays)
    for x, w, lean, a in [(120, 90, 190, 46), (360, 50, 210, 34), (1010, 130, 250, 44), (1290, 60, 260, 34), (1560, 110, 280, 40)]:
        d.polygon(px([(x, 0), (x + w, 0), (x + w * 1.9 + lean, 640), (x + lean, 640)]), fill=(222, 246, 232, a))
    im.alpha_composite(rays.filter(ImageFilter.GaussianBlur(9 * S)))
    # Far bed, two flat hills of it.
    d = ImageDraw.Draw(im)
    LIFT = 150
    for base, col, seed in [(420, (44, 104, 120, 255), 1), (492, (34, 86, 102, 255), 4)]:
        edge = [(x, base + 26 * math.sin(x / 210 + seed) + 12 * math.sin(x / 67 + seed * 2)) for x in range(-20, W + 40, 20)]
        d.polygon(px(edge + [(W + 40, H + LIFT), (-20, H + LIFT)]), fill=col)
    LIFT = 0
    # The surface seen from beneath, and the hull with its pole.
    for i in range(26):
        x, y = rnd.uniform(0, W), rnd.uniform(4, 60)
        w = rnd.uniform(50, 170)
        d.arc([x * S, y * S, (x + w) * S, (y + 14) * S], 200, 340, fill=(226, 246, 238, 150), width=2 * S)
    hull = [(420, -40), (452, 34), (560, 78), (740, 92), (920, 76), (1020, 32), (1050, -40)]
    shape(d, hull, (74, 58, 50, 255), 4)
    for k in (.36, .68):
        d.line(px([(446 + 40 * k, 30 * k + 4), (560, 78 * k), (740, 92 * k), (920, 76 * k), (1024 - 34 * k, 28 * k + 4)]), fill=(40, 32, 32, 255), width=2 * S, joint="curve")
    d.line(px([(1012, -10), (1118, 454)]), fill=INK, width=15 * S)
    d.line(px([(1012, -10), (1118, 454)]), fill=(150, 142, 92, 255), width=9 * S)
    for k in range(1, 9):
        x, y = 1012 + 106 * k / 9, -10 + 464 * k / 9
        d.line(px([(x - 6, y + 1), (x + 6, y - 1)]), fill=INK, width=3 * S)
    LIFT = 150
    # Stones about the slab.
    for x, y, w, h in [(60, 560, 230, 130), (1240, 588, 200, 104), (1420, 560, 260, 150), (1660, 590, 230, 130), (1860, 556, 240, 160), (230, 628, 200, 90), (1090, 650, 190, 84)]:
        stone(im, x, y, w, h, (58, 96, 104, 255), (84, 128, 130, 255))
    # The slab, tilted toward the eye.
    d = ImageDraw.Draw(im)
    near = [(262, 522), (318, 566), (352, 584), (430, 618), (560, 606), (700, 616), (846, 590), (916, 584), (1002, 520), (1072, 474)]
    far = [(1046, 430), (1010, 414), (948, 350), (884, 336), (742, 356), (610, 350), (470, 376), (402, 384), (350, 436), (300, 474)]
    top = near + far
    foot = [(1078, 548), (1040, 604), (930, 676), (846, 694), (700, 706), (548, 700), (424, 722), (330, 668), (272, 616)]
    side = near + foot
    shape(d, side, (40, 78, 86, 255), 4)
    shape(d, top, (96, 148, 142, 255), 4)
    light = [(322, 486), (372, 440), (420, 398), (610, 366), (742, 372), (880, 352), (936, 366), (978, 404), (820, 408), (640, 436), (470, 452)]
    d.polygon(px(curve(light)), fill=(120, 172, 160, 255))
    # Faces of the broken side.
    for edge in ([(430, 620), (420, 664), (428, 716)], [(700, 618), (712, 660), (700, 702)], [(916, 586), (904, 630), (926, 674)]):
        d.line(px(edge), fill=INK, width=3 * S, joint="curve")
    for face in ([(434, 628), (690, 624), (700, 654), (560, 640), (430, 662)], [(924, 590), (1066, 486), (1068, 516), (920, 622)]):
        d.polygon(px(face), fill=(56, 100, 104, 255))
    for a, b, c in [((350, 520), (420, 506), (452, 528)), ((760, 560), (830, 548), (852, 560)), ((880, 380), (930, 392), (946, 412))]:
        d.line(px([a, b, c]), fill=(52, 98, 100, 255), width=2 * S, joint="curve")
    # The cut: from one edge to the other, straight, still cold.
    cold = Image.new("RGBA", im.size, (196, 240, 255, 0))
    g = ImageDraw.Draw(cold)
    g.line(px([(330, 588), (700, 474), (1012, 380)]), fill=(196, 240, 255, 230), width=34 * S)
    im.alpha_composite(cold.filter(ImageFilter.GaussianBlur(20 * S)))
    d = ImageDraw.Draw(im)
    cut = [(312, 594), (520, 522), (780, 440), (1024, 372), (790, 456), (530, 542)]
    d.polygon(px(cut), fill=(236, 252, 255, 255)); d.line(px(cut + cut[:1]), fill=(24, 66, 92, 255), width=3 * S, joint="curve")
    d.line(px([(360, 577), (690, 474), (980, 386)]), fill=(120, 196, 232, 255), width=2 * S)
    # Water that parts before it: lines that bend away on both sides, and frost that will not wash off.
    flow = Image.new("RGBA", im.size, (0, 0, 0, 0))
    f = ImageDraw.Draw(flow)
    for k, a in ((1, 190), (2, 150), (3, 110), (4, 74)):
        up, down = [], []
        for x in range(120, 1300, 14):
            t = (x - 668) / 360
            mid = 484 - (x - 668) * .31
            away = (34 + 26 * k) * math.exp(-t * t)
            up.append((x, mid - 6 - 18 * k - away)); down.append((x, mid + 6 + 18 * k + away * .82))
        for line in (up, down):
            f.line(px(line), fill=(224, 248, 250, a), width=(3 if k < 3 else 2) * S, joint="curve")
    im.alpha_composite(flow)
    d = ImageDraw.Draw(im)
    for _ in range(46):
        t = rnd.random(); x = 330 + 680 * t; y = 588 - 208 * t + rnd.choice((-1, 1)) * rnd.uniform(14, 40); r = rnd.uniform(2, 5)
        for q in range(3):
            c, s = math.cos(math.pi * q / 3) * r, math.sin(math.pi * q / 3) * r
            d.line(px([(x - c, y - s), (x + c, y + s)]), fill=(240, 252, 255, 230), width=S)
    # Weeds, all leaning one way, and fish that go round.
    for x, y, tall in [(40, 640, 210), (92, 650, 260), (150, 650, 170), (1330, 640, 190), (1500, 640, 250), (1556, 640, 180), (1800, 640, 240), (1880, 640, 190)]:
        for q in (-1, 0, 1):
            tip = (x + 46 + q * 26, y - tall * (1 - .14 * abs(q)))
            blade = [(x + q * 9 - 8, y), (x + q * 14 + 8, y - tall * .5), tip, (x + q * 14 + 24, y - tall * .46), (x + q * 9 + 9, y)]
            d.polygon(px(curve(blade, 8)), fill=(42, 112, 92, 255)); line = px(curve(blade, 8)); d.line(line + line[:1], fill=INK, width=2 * S, joint="curve")
    for x, y, r, turn in [(190, 250, 34, -.35), (268, 214, 26, -.5), (150, 330, 28, -.1), (1230, 214, 30, .4), (1310, 262, 24, .5)]:
        way = -1 if x < 600 else 1
        def at(u, v):
            u *= way; c, s = math.cos(turn), math.sin(turn)
            return (x + u * c - v * s, y + u * s + v * c)
        body = [at(r * 1.5, 0), at(r * .7, -r * .42), at(-r * .4, -r * .4), at(-r * 1.2, 0), at(-r * .4, r * .4), at(r * .7, r * .42)]
        tail = [at(-r * 1.0, 0), at(-r * 1.9, -r * .55), at(-r * 1.6, 0), at(-r * 1.9, r * .55)]
        d.polygon(px(tail), fill=(150, 186, 178, 255)); d.line(px(tail + tail[:1]), fill=INK, width=2 * S, joint="curve")
        shape(d, body, (196, 220, 206, 255), 2)
        eye = at(r * .95, -r * .1); d.ellipse([(eye[0] - 3) * S, (eye[1] - LIFT - 3) * S, (eye[0] + 3) * S, (eye[1] - LIFT + 3) * S], fill=INK)
    for _ in range(18):
        x, y, r = rnd.uniform(1090, 1140), rnd.uniform(90, 410), rnd.uniform(3, 8)
        d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], outline=(228, 248, 246, 220), width=2 * S)
    im.convert("RGB").resize((W, H), Image.LANCZOS).save(OUT, optimize=True)

main()
