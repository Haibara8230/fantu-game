"""Draws what stands in the small scenes of where one lives (data/homes.json, assets/art/props/home_*.png): the bell,
the well with a window in it, the crane with the purse, the cat. Same manner and helpers as make_props.py.
Run from the project root: python tools/art/make_home_props.py [id ...]"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFilter
from make_beasts import Sheet, tube, curve, oval, rgb, INK
from make_props import OUT, WOOD, WOOD_D, WOOD_L, STONE, MOSS, GRASS, tuft, stone, table, lamp, words, words_across, pouch, coin

PAPER, PAPER_L, INKED = rgb("#ead9b0"), rgb("#f6ecd0"), rgb("#40342e")
WHITE = (255, 255, 255)

def turned(s, angle, at, draw):
    """Something drawn upright and laid over at an angle, its writing with it."""
    t = Sheet(); draw(t); s.im.alpha_composite(t.im.rotate(-angle, center=at, resample=Image.BICUBIC))

def leaf(s, x, y, k, a, colour):
    c, q = math.cos(a), math.sin(a); f = lambda u, v: (x + (u * c - v * q) * k, y + (u * q + v * c) * k)
    s.group([curve([f(-26, 0), f(-6, -12), (f(26, 0)), f(-6, 12)])], colour, w=5, drop=5)

def home_bell(s):
    # The bell in its frame, the log on two ropes that rings it.
    for x in (330, 1080): s.group([tube([(x, 240), (x + (-24 if x < 700 else 24), 950)], [30, 28])], rgb("#8a4a3c"))
    s.group([[(170, 250), (260, 170), (1150, 170), (1240, 250), (1180, 262), (230, 262)]], rgb("#4f6f6a"), drop=30, marks=[([[(170, 236), (1240, 236), (1240, 262), (170, 262)]], rgb("#3c5652"))])
    s.group([[(260, 262), (1150, 262), (1150, 300), (260, 300)]], rgb("#8a4a3c"), drop=14)
    s.group([curve([(640, 330), (650, 292), (720, 292), (730, 330)])], rgb("#6f7a52"), w=8)
    s.group([curve([(560, 380), (600, 330), (686, 318), (772, 330), (812, 380), (836, 560), (866, 720), (880, 752), (492, 752), (506, 720), (536, 560)], n=9)], rgb("#7f8a5c"), drop=50,
        marks=[([[(480, y), (900, y), (900, y + 12), (480, y + 12)]], rgb("#5d6743")) for y in (430, 560, 690)] + [([oval(560 + c * 63, 486 + r * 44, 11, 11)], rgb("#a7b07c")) for c in range(5) for r in range(2)])
    s.group([oval(686, 752, 194, 26)], rgb("#4a5238"), w=8, dark=0)
    s.group([oval(686, 632, 40, 40)], rgb("#a7b07c"), w=6, drop=8)
    for x in (930, 1050): s.line([(x, 298), (x - 4, 460), (x, 610)], 8, rgb("#cdb58a"), taper=False)
    s.group([tube([(884, 636), (1330, 626)], [32, 30])], WOOD_L, drop=16); s.group([oval(884, 636, 15, 32)], rgb("#e3c08c"), w=7, drop=0)
    for k in (1, 2): s.line([(470 - k * 44, 560 - k * 10), (452 - k * 50, 640), (470 - k * 44, 720 + k * 10)], 7, rgb("#dfe3d0"))

def home_steps(s):
    # The stair from below, a broom against it, and on the swept side more leaves than on the other.
    for i in range(8):
        y = 940 - i * 82; k = 560 - i * 38
        s.group([[(740 - k, y), (740 + k, y), (740 + k - 14, y - 62), (740 - k + 14, y - 62)]], rgb("#8f9690"), w=8, drop=10); s.group([[(740 - k + 14, y - 62), (740 + k - 14, y - 62), (740 + k - 34, y - 82), (740 - k + 34, y - 82)]], rgb("#c3c8bd"), w=7, dark=0, light=0)
    r = random.Random(4); hues = ("#d98b3a", "#c65b32", "#e0b04a", "#a9783a")
    for i in range(46):
        n = r.randrange(8); y = 940 - n * 82 - 70; k = 520 - n * 38; right = i % 5 != 0
        leaf(s, 740 + (r.uniform(40, k) if right else -r.uniform(40, k)), y - r.uniform(-4, 8), r.uniform(.8, 1.2), r.uniform(0, 3.1), rgb(hues[i % 4]))
    s.group([tube([(330, 300), (440, 780)], [11, 11])], WOOD_L)
    s.group([curve([(424, 740), (470, 730), (540, 920), (500, 946), (420, 952), (386, 936)])], rgb("#c2a05a"), marks=[([tube([(446, 750), (410 + i * 34, 950)], [3, 4])], rgb("#8f7038")) for i in range(4)]); s.line([(420, 776), (450, 782), (482, 768)], 10, rgb("#8a3b30"), taper=False)

def home_ladle(s):
    # The ladle in the air, two pieces of meat on their way back into the pot, a bowl held up below.
    s.group([curve([(620, 700), (640, 920), (700, 960), (1160, 960), (1220, 920), (1240, 700)], n=8)], rgb("#565d62"), drop=50); s.group([oval(930, 700, 312, 62)], rgb("#6b7378"), drop=12); s.group([oval(930, 700, 272, 46)], rgb("#8c5a34"), w=7, dark=0, light=0)
    for x, y, c in ((800, 694, "#b8553c"), (900, 716, "#7f9a4e"), (1030, 690, "#b8553c"), (1100, 708, "#e0c48a"), (960, 682, "#7f9a4e")): s.group([oval(x, y, 34, 15)], rgb(c), w=5, drop=5)
    for x in (820, 960, 1090): s.line([(x, 620), (x - 24, 570), (x + 14, 530), (x - 8, 480)], 10, rgb("#e6ebe6"))
    s.group([tube([(700, 330), (980, 210), (1330, 120)], [13, 12, 13])], WOOD_L); s.group([curve([(500, 330), (520, 420), (600, 452), (690, 420), (716, 330)])], rgb("#8b9498")); s.group([oval(608, 332, 110, 26)], rgb("#8c5a34"), w=7, dark=0)
    s.group([oval(580, 322, 36, 20)], rgb("#b8553c"), w=6, drop=6)
    for x, y, a in ((770, 470, .4), (726, 560, -.5)): s.group([curve([(x - 40, y), (x - 20, y - 26), (x + 30, y - 20), (x + 42, y + 8), (x, y + 24)])], rgb("#b8553c"), w=7, drop=8, marks=[([[(x - 40, y - 4), (x + 44, y - 8), (x + 44, y + 2), (x - 40, y + 6)]], rgb("#f0d3b8"))])
    s.group([curve([(210, 700), (236, 806), (300, 850), (420, 850), (486, 806), (512, 700)])], rgb("#dfe3d6"), marks=[([[(200, 734), (520, 734), (520, 750), (200, 750)]], rgb("#4f7fa0"))]); s.group([oval(361, 700, 151, 34)], rgb("#a97e4c"), w=8, dark=0)
    s.group([oval(330, 696, 40, 12)], rgb("#7f9a4e"), w=5, drop=4)
    for d in (-1, 1): s.group([curve([(361 + d * 150, 730), (361 + d * 196, 790), (361 + d * 180, 900), (361 + d * 110, 940), (361 + d * 90, 860), (361 + d * 128, 800)])], rgb("#f0c8a2")); s.group([[(361 + d * 80, 900), (361 + d * 200, 880), (361 + d * 214, 960), (361 + d * 90, 960)]], rgb("#5f8a80"))

def planks(s, x0, x1, y0, y1, colour="#a97c52", n=7):
    w = (x1 - x0) / n
    for i in range(n): s.group([[(x0 + i * w, y0), (x0 + (i + 1) * w, y0), (x0 + (i + 1) * w, y1), (x0 + i * w, y1)]], rgb((colour, "#9d7149")[i % 2]) if colour == "#a97c52" else rgb(colour), w=7, drop=10, marks=[([tube([(x0 + (i + .3) * w, y0), (x0 + (i + .42) * w, (y0 + y1) / 2), (x0 + (i + .3) * w, y1)], [3, 3, 3])], rgb("#8a6040"))])

def home_snore(s):
    # The wooden wall trembling, and the water in the bowl in rings.
    planks(s, 380, 1160, 120, 700)
    for i, (x, y, k) in enumerate(((960, 520, 70), (1040, 380, 100), (950, 220, 130))): t = Sheet(); words(t, "呼", x, y, k, rgb("#4a3428")); s.im.alpha_composite(t.im.rotate(-10 + i * 8, center=(x, y), resample=Image.BICUBIC))
    for d in (-1, 1):
        for k in (1, 2): s.line([(770 + d * (420 + k * 40), 250), (770 + d * (440 + k * 40), 330), (770 + d * (410 + k * 40), 410), (770 + d * (436 + k * 40), 490)], 9, rgb("#e6ebe6"))
    table(s, 300, 1240, 740, 960)
    s.group([curve([(500, 640), (526, 736), (590, 760), (700, 760), (764, 736), (790, 640)])], rgb("#cfd8cf"), marks=[([[(490, 672), (800, 672), (800, 686), (490, 686)]], rgb("#5b7f95"))]); s.group([oval(645, 640, 145, 34)], rgb("#8fc3cf"), w=8, dark=0, light=0)
    for k in (108, 72, 36): s.line(oval(645, 640, k, k * .24), 5, rgb("#e4f3f4"), True, False)
    for x, y in ((560, 580), (650, 556), (730, 584)): s.group([curve([(x, y - 22), (x + 11, y + 2), (x, y + 14), (x - 11, y + 2)])], rgb("#bfe2e8"), w=5, drop=4)

def sheet_of(s, x, y, w, h, angle, draw=None):
    def one(t):
        t.group([[(x, y), (x + w, y + 6), (x + w - 6, y + h), (x + 4, y + h - 6)]], PAPER_L, drop=14, marks=[([[(x, y), (x + w, y), (x + w, y + 16), (x, y + 16)]], PAPER)])
        if draw: draw(t)
    turned(s, angle, (x + w / 2, y + h / 2), one)

def brush(s, x, y, a):
    c, q = math.cos(a), math.sin(a); f = lambda u: (x + c * u, y + q * u)
    s.group([tube([f(40), f(300)], [9, 10])], rgb("#c9a26c"), w=7); s.group([tube([f(-26), f(0), f(44)], [2, 13, 11])], INK, w=5)

def home_letter(s):
    table(s, 240, 1260, 700, 960)
    def flying(t):
        words(t, "娘我会", 860, 320, 64, INKED); words(t, "飞", 660, 420, 210, INKED); words(t, "了", 520, 420, 64, INKED)
    sheet_of(s, 430, 230, 520, 420, -4, flying)
    s.group([[(1010, 650), (1040, 590), (1190, 590), (1210, 650)]], rgb("#4b5056")); s.group([oval(1112, 616, 52, 14)], INK, w=5, dark=0)
    brush(s, 760, 610, -.62)
    for x, y in ((390, 660), (408, 640), (980, 676)): s.group([oval(x, y, 9, 6)], INK, w=0, dark=0, light=0)
    lamp(s, 320, 680, .72)

def home_letter_fly_back(s):
    table(s, 240, 1260, 700, 960)
    sheet_of(s, 480, 230, 440, 430, -5, lambda t: (words(t, "天上风大", 850, 310, 60, INKED), words(t, "早些下来", 750, 310, 60, INKED), words(t, "吃饭", 650, 310, 60, INKED), t.group([oval(560, 580, 32, 22)], rgb("#e4d0a4"), w=0, dark=0, light=0)))
    s.group([curve([(1010, 596), (1020, 660), (1050, 682), (1120, 682), (1150, 660), (1160, 596)])], rgb("#d8dccf"), marks=[([[(1000, 618), (1170, 618), (1170, 630), (1000, 630)]], rgb("#4f7fa0"))]); s.group([curve([(1010, 598), (1040, 556), (1086, 540), (1130, 556), (1160, 598), (1086, 612)])], rgb("#f4f1e6"), w=8, drop=10)
    lamp(s, 340, 680, .72)

def home_letter_true_back(s):
    table(s, 240, 1260, 700, 960)
    sheet_of(s, 380, 250, 400, 400, -7, lambda t: (words(t, "会走路", 690, 330, 60, INKED), words(t, "就能回家", 600, 330, 60, INKED), t.group([oval(470, 560, 30, 20)], rgb("#e4d0a4"), w=0, dark=0, light=0)))
    # The insoles that came with it, thickly stitched.
    for x, a in ((900, -12), (1060, 9)):
        def sole(t, x=x):
            t.group([curve([(x - 44, 640), (x - 56, 540), (x - 40, 440), (x - 58, 350), (x, 296), (x + 58, 350), (x + 42, 440), (x + 54, 540), (x + 40, 640), (x, 662)])], rgb("#d9cbb0"), drop=14, marks=[([curve([(x - 26, 620), (x - 34, 540), (x - 22, 440), (x - 36, 360), (x, 322), (x + 36, 360), (x + 24, 440), (x + 34, 540), (x + 24, 620), (x, 636)])], rgb("#7b98a8"))])
            for i in range(6): t.line([(x - 18, 372 + i * 44), (x, 366 + i * 44), (x + 18, 372 + i * 44)], 5, rgb("#f1e9d6"))
        turned(s, a, (x, 480), sole)
    lamp(s, 300, 680, .72)

def crane(s, x, y, k):
    f = lambda p: (x + p[0] * k, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]
    for d in (0, 70): s.group([tube(g((d - 10, -300), (d + 16, -160), (d - 4, -10)), [11 * k, 8 * k, 8 * k])], rgb("#4b4a4d"), w=7); s.line(g((d - 60, 0), (d - 4, -12), (d + 44, 0)), 11 * k)
    s.group([curve(g((-200, -300), (-330, -260), (-370, -180), (-250, -220), (-140, -240)))], rgb("#33363b"))
    s.group([curve(g((-240, -330), (-180, -430), (0, -470), (130, -430), (150, -350), (60, -280), (-120, -270)))], rgb("#f3f2ea"), drop=34, marks=[([curve(g((-240, -330), (-150, -400), (20, -400), (60, -340), (-60, -310), (-200, -290)))], rgb("#dfe2dc"))])
    s.group([tube(g((90, -400), (180, -500), (150, -620), (210, -720)), [44 * k, 26 * k, 21 * k, 25 * k])], rgb("#f3f2ea"), marks=[([tube(g((150, -520), (146, -620), (190, -690)), [16 * k, 14 * k, 10 * k])], rgb("#33363b"))])
    s.group([oval(*f((222, -744)), 46 * k, 40 * k)], rgb("#f3f2ea")); s.group([curve(g((186, -764), (216, -796), (254, -776), (240, -756)))], rgb("#c8402f"), w=6, drop=6)
    s.group([g((256, -760), (400, -716), (256, -722))], rgb("#8f8a5f"), w=7); s.group([oval(*f((236, -746)), 8 * k, 9 * k)], INK, w=0)

def home_crane(s):
    crane(s, 620, 940, 1.04); pouch(s, 1040, 384, .62, rgb("#a9663e"))
    s.line([(1026, 190), (1036, 250), (1040, 290)], 8, rgb("#c0392f"), taper=False)
    coin(s, 1120, 940, 1.1); coin(s, 1210, 950, .9)
    for i, x in enumerate((330, 900, 1010)): tuft(s, x, 956, 66, i)

def book(s, lines):
    table(s, 220, 1280, 720, 960)
    s.group([[(300, 690), (380, 330), (740, 352), (740, 712)]], PAPER_L, drop=22, marks=[([[(704, 340), (750, 340), (750, 720), (720, 720)]], PAPER)]); s.group([[(740, 712), (740, 352), (1100, 330), (1180, 690)]], PAPER_L, drop=22, marks=[([[(730, 340), (770, 340), (760, 720), (730, 720)]], PAPER)])
    for i in range(5): s.line([(1050 - i * 48, 390), (1058 - i * 44, 520), (1070 - i * 42, 640)], 6, rgb("#9c8c70"), taper=False)
    for text, x, y, size, colour, a in lines: t = Sheet(); words(t, text, x, y, size, rgb(colour), 1.02); s.im.alpha_composite(t.im.rotate(-a, center=(x, y + 80), resample=Image.BICUBIC))

def home_margin(s):
    book(s, (("此处不通", 660, 410, 54, "#40342e", 2), ("通了", 580, 420, 58, "#a33b32", -5), ("又不通了", 490, 430, 52, "#40342e", 6), ("我也是", 414, 470, 40, "#4f6b8a", 9)))
    lamp(s, 1200, 696, .7)

def home_well(s):
    # The well from above its rim: the moon in it, and beside the moon a lit window that is not in the sky.
    s.glow(740, 600, 360, rgb("#ffd890"), 70)
    s.group([curve([(250, 640), (270, 900), (420, 970), (740, 990), (1060, 970), (1210, 900), (1230, 640)], n=8)], rgb("#7e8784"), drop=60, marks=[([[(240, 770 + (i % 2) * 6), (1240, 770), (1240, 780), (240, 780)]], rgb("#5f6866")) for i in range(1)] + [([[(x, 660), (x + 10, 660), (x + 10, 780), (x, 780)]], rgb("#5f6866")) for x in (430, 700, 980)] + [([[(x, 780), (x + 10, 780), (x + 10, 990), (x, 990)]], rgb("#5f6866")) for x in (340, 560, 860, 1100)])
    s.group([oval(740, 610, 500, 190)], rgb("#a5ada8"), drop=18); s.group([oval(740, 612, 410, 146)], rgb("#16293a"), w=10, dark=0, light=0)
    s.glow(600, 610, 90, rgb("#dfe9ee"), 130); s.group([oval(600, 612, 70, 44)], rgb("#f1f3e4"), w=0, dark=0, light=0)
    s.glow(880, 604, 130, rgb("#ffb65e"), 190); s.group([[(812, 552), (948, 552), (964, 660), (798, 660)]], rgb("#ffcf7a"), w=8, dark=0, light=0, ink=rgb("#5a3a2a"))
    for a, b in (((880, 552), (881, 660)), ((806, 604), (956, 604))): s.line([a, b], 8, rgb("#5a3a2a"), taper=False)
    s.group([curve([(832, 658), (836, 610), (850, 590), (866, 610), (870, 658)])], rgb("#8a5a34"), w=0, dark=0, light=0)
    for k in (330, 250): s.line(oval(740, 616, k, k * .34)[2:14], 4, rgb("#4f7386"))
    s.group([tube([(300, 640), (300, 200)], [22, 20])], WOOD_D); s.group([tube([(1180, 640), (1180, 200)], [22, 20])], WOOD_D); s.group([tube([(250, 230), (1230, 230)], [26, 26])], WOOD, drop=16)
    s.group([[(690, 206), (790, 206), (790, 258), (690, 258)]], rgb("#cdb58a"), w=7); s.line([(740, 258), (738, 340), (741, 420)], 9, rgb("#cdb58a"), taper=False)
    s.group([[(680, 420), (800, 420), (784, 520), (696, 520)]], WOOD_L, marks=[([[(670, 450), (810, 450), (810, 462), (670, 462)]], rgb("#5c6266"))])

def sword(s, x, y, a, blade, hilt, tag):
    def one(t):
        t.group([[(x - 20, y - 520), (x + 20, y - 520), (x + 22, y - 30), (x, y + 10), (x - 22, y - 30)]], blade, marks=[([[(x - 3, y - 520), (x + 3, y - 520), (x + 3, y), (x - 3, y)]], rgb("#8d989c"))])
        t.group([[(x - 66, y - 548), (x + 66, y - 548), (x + 54, y - 516), (x - 54, y - 516)]], hilt); t.group([tube([(x, y - 548), (x, y - 690)], [17, 16])], WOOD_D); t.group([oval(x, y - 704, 24, 22)], hilt, w=7, drop=8)
        t.line([(x + 14, y - 700), (x + 74, y - 640), (x + 80, y - 560)], 7, rgb("#c0392f"), taper=False)
        n = len(tag); t.group([[(x + 48, y - 566), (x + 112, y - 566), (x + 112, y - 540 + n * 46), (x + 48, y - 540 + n * 46)]], PAPER, w=7, drop=8); words(t, tag, x + 80, y - 526, 40, INKED, 1.1)
    turned(s, a, (x, y), one)

def home_sword_names(s):
    for x, a, b, h, tag in ((330, -9, "#cdd6d6", "#b48a45", "断岳"), (610, -2, "#d6dfe4", "#5f8a80", "惊鸿"), (890, 5, "#b9c2c0", "#7a5d45", "三年没回家"), (1170, 11, "#d2dada", "#8b8f92", "剑")): sword(s, x, 930, a, rgb(b), rgb(h), tag)
    s.group([curve([(180, 960), (260, 900), (560, 890), (900, 900), (1240, 890), (1350, 960)], n=8)], rgb("#7f8f5e"), drop=24)
    for i, x in enumerate((230, 480, 760, 1040, 1310)): tuft(s, x, 950, 70, i)

def home_newcomer(s):
    # A bundle larger than its owner, a pot tied on top, two legs below.
    for x in (690, 790): s.group([tube([(x, 800), (x + 6, 920)], [24, 20])], rgb("#5f6b7a")); s.group([oval(x + 18, 936, 42, 20)], rgb("#3d3432"), w=8)
    s.group([curve([(420, 720), (380, 520), (470, 330), (740, 270), (1010, 330), (1110, 520), (1060, 720), (900, 810), (580, 810)], n=9)], rgb("#6d86a8"), drop=60, marks=[([oval(x, y, 26, 26)], rgb("#dfe5ea")) for x, y in ((520, 480), (660, 380), (840, 370), (980, 490), (560, 650), (920, 660), (740, 520), (740, 700))])
    s.group([curve([(650, 300), (560, 210), (640, 190), (730, 270), (830, 180), (920, 210), (820, 300)])], rgb("#6d86a8"), drop=12)
    s.group([curve([(960, 330), (1010, 440), (1120, 480), (1240, 420), (1260, 300)])], rgb("#3f4448"), drop=24); s.group([oval(1110, 314, 156, 44, -8)], rgb("#565d62"), w=8, dark=0); s.group([oval(1110, 314, 122, 30, -8)], rgb("#2d3134"), w=5, dark=0, light=0); s.line([(930, 300), (900, 340), (920, 390)], 14, rgb("#cdb58a"), taper=False)
    s.group([curve([(560, 720), (520, 660), (560, 600), (630, 600), (664, 660), (640, 724)])], rgb("#f0c8a2")); s.group([curve([(516, 664), (520, 596), (590, 566), (660, 596), (668, 660), (630, 622), (570, 628)])], rgb("#33292b")); s.group([oval(590, 556, 28, 26)], rgb("#33292b"), w=8)
    for x in (566, 616): s.group([oval(x, 668, 7, 10)], INK, w=0)
    s.line([(578, 702), (592, 696), (606, 702)], 6)
    for i, x in enumerate((300, 1180)): tuft(s, x, 954, 60, i)

def garment(s, x, y, k, colour, trim):
    f = lambda p: (x + p[0] * k, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]
    s.group([curve(g((-190, 40), (-170, 0), (-60, -12), (60, -12), (170, 0), (190, 40), (180, 150), (110, 150), (104, 90), (112, 380), (0, 396), (-112, 380), (-104, 90), (-110, 150), (-180, 150)), n=5)], colour, drop=30, marks=[([g((-40, -20), (0, 60), (40, -20), (60, -20), (10, 90), (10, 400), (-14, 400), (-14, 90), (-60, -20))], trim), ([g((-200, 128), (200, 128), (200, 156), (-200, 156))], trim)])

def home_line(s):
    for x in (230, 1310): s.group([[(x - 80, 180), (x + 80, 180), (x + 80, 950), (x - 80, 950)]], rgb("#8a5a3c"), drop=20, marks=[([[(x - 60, 210), (x + 60, 210), (x + 60, 420), (x - 60, 420)]], rgb("#e6d6b2")), ([[(x - 4, 200), (x + 4, 200), (x + 4, 430), (x - 4, 430)]], rgb("#6d482f")), ([[(x - 70, 310), (x + 70, 310), (x + 70, 318), (x - 70, 318)]], rgb("#6d482f")), ([[(x - 60, 520), (x + 60, 520), (x + 60, 910), (x - 60, 910)]], rgb("#76492f"))])
    s.line([(300, 330), (770, 400), (1240, 330)], 9, rgb("#d9c79c"), taper=False)
    garment(s, 520, 384, 1.0, rgb("#6f8fae"), rgb("#e9e4d6")); garment(s, 880, 388, .96, rgb("#cbb489"), rgb("#6d482f"))
    for x, y in ((1070, 366), (1130, 356), (1190, 346)): s.group([curve([(x - 18, y), (x + 18, y), (x + 20, y + 90), (x + 52, y + 118), (x + 40, y + 142), (x - 12, y + 130), (x - 20, y + 90)], n=6)], rgb("#efece0"), w=8, drop=10)
    for x, y in ((440, 850), (600, 880), (860, 860), (1100, 560), (1160, 620), (960, 900)): s.group([curve([(x, y - 26), (x + 12, y + 2), (x, y + 16), (x - 12, y + 2)])], rgb("#a9d6e4"), w=5, drop=4)
    s.group([oval(700, 950, 260, 22)], rgb("#8fb7c4"), w=6, dark=0)

FUR, PATCH, BLACK = rgb("#f1e8d8"), rgb("#d9914a"), rgb("#4a4040")
def cat_asleep(s, x, y, k, patches=True):
    f = lambda p: (x + p[0] * k, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]
    s.group([curve(g((-210, 0), (-250, -90), (-180, -190), (-20, -226), (140, -190), (220, -90), (190, 0)), n=9)], FUR, drop=int(34 * k), marks=[([curve(g((-60, -240), (120, -220), (170, -120), (40, -100), (-60, -150)))], PATCH), ([curve(g((-250, -110), (-170, -200), (-110, -150), (-170, -70)))], BLACK)] if patches else [])
    s.group([tube(g((190, -40), (120, 6), (-20, 4), (-90, -14)), [30 * k, 28 * k, 24 * k, 16 * k])], PATCH if patches else FUR, drop=int(12 * k), marks=[([oval(*f((-86, -12)), 30 * k, 30 * k)], BLACK)] if patches else [])
    for d in (-1, 1): s.group([g((-150 + d * 62, -86), (-150 + d * 66, -168), (-150 + d * 14, -128))], (BLACK if d < 0 else PATCH) if patches else FUR, w=8, drop=6)
    s.group([curve(g((-226, -60), (-208, -124), (-150, -142), (-92, -124), (-74, -60), (-106, -14), (-194, -14)))], FUR, drop=int(16 * k), marks=[([curve(g((-226, -70), (-214, -140), (-150, -140), (-168, -80)))], BLACK), ([curve(g((-74, -70), (-86, -140), (-130, -140), (-120, -84)))], PATCH)] if patches else [])
    for d in (-1, 1): s.line(g((-150 + d * 48, -62), (-150 + d * 32, -52), (-150 + d * 16, -62)), 7 * k)
    s.group([g((-160, -42), (-140, -42), (-150, -30))], rgb("#e08a7a"), w=4, drop=2)
    if k > .5:
        for d in (-1, 1): s.line(g((-150 + d * 40, -34), (-150 + d * 92, -40)), 4); s.line(g((-150 + d * 40, -26), (-150 + d * 90, -20)), 4)

def home_cat(s):
    # Crossed legs in a robe, seen from the front and no higher than the belt; the cat has the middle of them.
    robe = rgb("#eae6da"); s.group([oval(740, 920, 560, 60)], rgb("#b9975c"), drop=26, marks=[([oval(740, 914, 470, 44)], rgb("#cfae72"))])
    s.group([curve([(500, 180), (980, 180), (1040, 520), (1010, 700), (470, 700), (440, 520)], n=8)], robe, drop=40, marks=[([[(690, 170), (740, 330), (790, 170), (840, 170), (760, 420), (760, 560), (720, 560), (720, 420), (640, 170)]], rgb("#4f8576")), ([[(430, 540), (1050, 540), (1050, 600), (430, 600)]], rgb("#4f8576"))])
    for d in (-1, 1): s.group([curve([(740 + d * 60, 700), (740 + d * 300, 640), (740 + d * 500, 740), (740 + d * 520, 850), (740 + d * 340, 910), (740 + d * 20, 890)], n=8)], robe, drop=36)
    for d in (-1, 1): s.group([tube([(740 + d * 270, 230), (740 + d * 380, 460), (740 + d * 300, 640)], [66, 60, 74])], robe, drop=30); s.group([oval(740 + d * 270, 690, 44, 32)], rgb("#f0c8a2"), w=8)
    cat_asleep(s, 760, 850, 1.05)
    t = Sheet(); words(t, "z", 330, 640, 60, rgb("#e6ebe6")); words(t, "z", 280, 550, 84, rgb("#e6ebe6")); s.im.alpha_composite(t.im)

def home_cat_again(s):
    s.group([curve([(220, 930), (200, 760), (330, 660), (740, 640), (1150, 660), (1290, 760), (1270, 930), (740, 966)], n=9)], rgb("#7c93a8"), drop=50, marks=[([curve([(330, 760), (740, 700), (1160, 760), (1100, 860), (740, 890), (380, 860)])], rgb("#5f7488"))])
    for d in (-1, 1): s.group([curve([(745 + d * 480, 740), (745 + d * 620, 640), (745 + d * 650, 540), (745 + d * 540, 560), (745 + d * 420, 680)])], rgb("#7c93a8"), drop=16)
    cat_asleep(s, 700, 820, 1.25)
    for i, (x, y, c) in enumerate(((520, 880, PATCH), (680, 896, BLACK), (840, 894, FUR), (990, 876, PATCH))):
        s.group([curve([(x - 70, y), (x - 76, y - 40), (x - 20, y - 66), (x + 50, y - 50), (x + 70, y)])], c, w=8, drop=12); s.group([oval(x - 54, y - 26, 36, 31)], c, w=8, drop=10)
        for d in (-1, 1): s.group([[(x - 54 + d * 28, y - 40), (x - 54 + d * 28, y - 72), (x - 54 + d * 6, y - 54)]], c, w=6, drop=3); ink = (230, 220, 205) if c == BLACK else INK; s.line([(x - 54 + d * 22, y - 28), (x - 54 + d * 14, y - 24), (x - 54 + d * 6, y - 28)], 5, ink)

def home_scratches(s):
    planks(s, 260, 1240, 90, 800); r = random.Random(12)
    for row in range(3):
        for col in range(8):
            x, y = 330 + col * 108, 170 + row * 116
            for i in range(4): s.line([(x + i * 18, y + r.uniform(-4, 4)), (x + i * 18 + 3, y + 40), (x + i * 18 + r.uniform(-3, 5), y + 76)], 7, rgb("#4c3426"))
            s.line([(x - 12, y + 62), (x + 26, y + 38), (x + 68, y + 12)], 7, rgb("#4c3426"))
    u = Sheet(); words_across(u, "第一百二十日 悟了", 700, 560, 58, rgb("#4c3426")); s.im.alpha_composite(u.im.rotate(2, center=(700, 560), resample=Image.BICUBIC)); words_across(s, "没悟 欠三日房钱", 800, 650, 46, rgb("#8a2f28"))
    s.group([[(180, 800), (1320, 800), (1350, 900), (150, 900)]], rgb("#c9ab74"), drop=20, marks=[([[(150, 826 + i * 24), (1360, 826 + i * 24), (1360, 832 + i * 24), (150, 832 + i * 24)]], rgb("#a98b55")) for i in range(3)])
    s.group([curve([(220, 806), (210, 750), (260, 724), (420, 724), (470, 750), (460, 806)])], rgb("#6d86a8"), drop=18); s.group([[(170, 900), (1330, 900), (1330, 950), (170, 950)]], WOOD, drop=14)

def home_wall_talk(s):
    # The thin wall by night, and what comes through it.
    planks(s, 240, 1260, 130, 760, n=8)
    for i, text in enumerate(("筑基不难", "筑基不难", "筑基不难", "筑基真难啊")): words(s, text, 1130 - i * 190, 250 + i * 16, 72 if i < 3 else 80, rgb(("#6a4a34", "#5d3f2c", "#50352a", "#8a2f28")[i]), 1.08)
    s.group([[(150, 760), (1350, 760), (1380, 880), (120, 880)]], rgb("#c9ab74"), drop=20); s.group([curve([(210, 770), (200, 700), (260, 670), (430, 670), (490, 700), (480, 770)])], rgb("#6d86a8"), drop=18); s.group([[(140, 880), (1360, 880), (1360, 940), (140, 940)]], WOOD, drop=14)
    lamp(s, 1230, 770, .7)

def bamboo(s, x, y0, y1, w, seed, hue="#6f9a5e"):
    r = random.Random(seed); n = 5; h = (y1 - y0) / n; lean = r.uniform(-40, 40)
    for i in range(n): a, b = x + lean * (1 - i / n), x + lean * (1 - (i + 1) / n); s.group([[(a - w, y0 + i * h), (a + w, y0 + i * h), (b + w, y0 + (i + 1) * h), (b - w, y0 + (i + 1) * h)]], rgb(hue), w=7, drop=8); s.line([(b - w - 4, y0 + (i + 1) * h), (b, y0 + (i + 1) * h + 4), (b + w + 4, y0 + (i + 1) * h)], 7, rgb("#4c7044"), taper=False)
    for i in range(9):
        p = x + lean * (1 - (i % 4) / n) + r.uniform(-10, 10), y0 + (i % 4) * h + r.uniform(0, 40); a = r.choice((r.uniform(.2, .9), r.uniform(2.2, 2.9))); k = r.uniform(80, 130)
        q = p[0] + math.cos(a) * k, p[1] + math.sin(a) * k; m = (p[0] + q[0]) / 2, (p[1] + q[1]) / 2; s.group([curve([p, (m[0] - math.sin(a) * 12, m[1] + math.cos(a) * 12), q, (m[0] + math.sin(a) * 12, m[1] - math.cos(a) * 12)])], rgb(("#7fae69", "#5f8a50")[i % 2]), w=5, drop=5)

def home_flute(s):
    # Across the stream, half behind bamboo, a lit window and somebody's flute.
    s.group([curve([(140, 960), (260, 780), (700, 750), (1160, 780), (1380, 960)], n=8)], rgb("#7a8f62"), drop=30)
    s.group([[(520, 420), (1040, 420), (1040, 790), (520, 790)]], rgb("#d9c79c"), drop=20, marks=[([[(520, 640), (1040, 640), (1040, 790), (520, 790)]], rgb("#9a6b43"))]); s.group([[(440, 430), (560, 270), (1000, 270), (1120, 430)]], rgb("#7d8a5a"), drop=30, marks=[([[(560 + i * 74, 270), (572 + i * 74, 270), (500 + i * 100, 430), (484 + i * 100, 430)]], rgb("#5d6a42")) for i in range(6)])
    s.glow(780, 570, 170, rgb("#ffc56e"), 150); s.group([[(660, 490), (900, 490), (900, 660), (660, 660)]], rgb("#ffd98c"), w=9, dark=0, light=0)
    s.group([curve([(700, 658), (706, 600), (740, 572), (780, 600), (790, 658)])], rgb("#7c5a3c"), w=0, dark=0, light=0); s.group([oval(742, 548, 28, 30)], rgb("#7c5a3c"), w=0, dark=0, light=0); s.group([oval(742, 514, 13, 12)], rgb("#7c5a3c"), w=0, dark=0, light=0); s.line([(752, 562), (810, 570), (870, 580)], 10, rgb("#7c5a3c"), taper=False)
    for a, b in (((780, 490), (780, 660)), ((660, 540), (900, 540))): s.line([a, b], 6, rgb("#6d482f"), taper=False)
    for i, (x, w) in enumerate(((300, 20), (390, 16), (1190, 18), (1290, 22))): bamboo(s, x, 130 + i * 30, 940, w, i + 3)
    for i in range(3): s.line([(960 + i * 70, 400 - i * 60), (990 + i * 70, 370 - i * 60), (1010 + i * 70, 400 - i * 60), (1050 + i * 70, 366 - i * 60)], 8, rgb("#eef2e4"))

def home_fish(s):
    s.group([curve([(120, 940), (180, 800), (500, 770), (740, 800), (1000, 768), (1300, 800), (1400, 940), (740, 980)], n=8)], rgb("#7fb0ba"), drop=30, marks=[([curve([(240, 860), (520, 830), (760, 860), (1020, 828), (1260, 860), (760, 880)])], rgb("#a9d0d4"))])
    for i, (x, y) in enumerate(((560, 860), (690, 900), (820, 858), (930, 906), (740, 838))):
        d = 1 if i % 2 else -1; s.group([curve([(x - 52 * d, y), (x, y - 24), (x + 44 * d, y), (x, y + 22)]), [(x - 44 * d, y), (x - 82 * d, y - 22), (x - 80 * d, y + 22)]], rgb(("#e08a4a", "#cfd6d6", "#d9674a")[i % 3]), w=7, drop=10); s.group([oval(x + 24 * d, y - 4, 5, 6)], INK, w=0)
    from make_props import hat_man
    for x, k, c in ((250, .92, "#8b7a5c"), (430, .78, "#6b7f8f"), (1260, .92, "#7d8a5a"), (1090, .78, "#a5715a")):
        flip = -1 if x < 700 else 1; hat_man(s, x, 800, k, rgb(c), flip); a = x - flip * 90 * k; s.group([tube([(a, 712), (a - flip * 150, 470)], [8, 4])], rgb("#c9a26c"), w=6, drop=5); s.line([(a - flip * 150, 470), (a - flip * 158, 660), (a - flip * 154, 830)], 3, rgb("#eef2e4"), taper=False)

def home_bill(s):
    # The mat against the light, two holes worn through it.
    s.group([tube([(230, 180), (1270, 170)], [14, 14])], WOOD); r = random.Random(6)
    m = [(330, 190), (1170, 182), (1190, 850), (310, 860)]
    s.glow(600, 560, 190, rgb("#fff0c0"), 180); s.glow(900, 560, 190, rgb("#fff0c0"), 180)
    s.group([m], rgb("#cbb07a"), drop=26, marks=[([[(300, 230 + i * 52), (1200, 226 + i * 52), (1200, 234 + i * 52), (300, 238 + i * 52)]], rgb("#a98b55")) for i in range(12)] + [([[(396 + i * 100, 180), (404 + i * 100, 180), (402 + i * 100, 870), (394 + i * 100, 870)]], rgb("#b89b65")) for i in range(8)])
    for x in (596, 904):
        hole = [(x + math.cos(i * math.tau / 16) * 112 * r.uniform(.88, 1.06), 560 + math.sin(i * math.tau / 16) * 136 * r.uniform(.9, 1.05)) for i in range(16)]
        s.group([curve(hole)], rgb("#fdf3cf"), w=9, dark=0, light=0)
        for i in range(16): p = hole[i]; s.line([p, (p[0] + (x - p[0]) * .16 + r.uniform(-8, 8), p[1] + (560 - p[1]) * .16)], 5, rgb("#a98b55"))
    for x in (330, 1170): s.group([[(x - 20, 150), (x + 20, 150), (x + 20, 210), (x - 20, 210)]], rgb("#8a5a3c"), w=7, drop=8)

def home_drill(s):
    # One file of swords, all to the left but for the nearest.
    for i in range(6):
        x = 1180 - i * 170; k = .62 + i * .09; y = 640 + i * 60; d = 1 if i == 5 else -1
        f = lambda p: (x + p[0] * k * d, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]
        s.group([curve(g((-60, 0), (-74, -180), (-50, -330), (50, -330), (74, -180), (60, 0)))], rgb("#eae6da"), marks=[([g((-90, -190), (90, -190), (90, -164), (-90, -164))], rgb("#4f8576")), ([g((-10, -340), (10, -340), (10, 0), (-10, 0))], rgb("#4f8576"))])
        s.group([tube(g((30, -290), (120, -300), (180, -310)), [26 * k, 22 * k, 17 * k])], rgb("#eae6da"), drop=10); s.group([oval(*f((194, -312)), 18 * k, 17 * k)], rgb("#f0c8a2"), w=7, drop=6)
        s.group([g((206, -330), (400, -352), (430, -346), (404, -334), (206, -306))], rgb("#d3dcde"), w=7, drop=6)
        s.group([curve(g((-50, -350), (-52, -410), (0, -446), (52, -410), (50, -350), (0, -322)))], rgb("#33292b")); s.group([oval(*f((0, -456)), 24 * k, 22 * k)], rgb("#33292b"), w=8, drop=8)

ALL = {k: v for k, v in list(globals().items()) if k.startswith("home_") and callable(v)}
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        s = Sheet(); ALL[name](s)
        im = s.im.resize((768, 512), Image.LANCZOS)
        im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()); im.save(OUT + name + ".png", optimize=True); print(name, im.size)
