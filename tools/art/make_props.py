"""Draws what stands in the small scenes met on the early roads (assets/art/props/<id>.png): the cart in the mud,
the grave with its broken sword, the tea stall and so on. The manner is that of make_beasts.py: flat colour,
one ink outline, a hard shadow below. Run from the project root: python tools/art/make_props.py [id ...]"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFont, ImageChops, ImageFilter
from make_beasts import Sheet, tube, curve, oval, spikes, rgb, INK

OUT = "assets/art/props/"
FONT = "assets/fonts/"
WOOD, WOOD_D, WOOD_L = rgb("#9a6b43"), rgb("#6d482f"), rgb("#c0905c")
STONE, MOSS, GRASS = rgb("#8f9690"), rgb("#7f9a55"), rgb("#6f8f4e")

def tuft(s, x, y, k=60, seed=1, colour=GRASS, n=7):
    r = random.Random(seed)
    for i in range(n):
        a = -math.pi / 2 + (i - (n - 1) / 2) * .22 + r.uniform(-.08, .08); d = k * r.uniform(.7, 1.15); b = x + (i - (n - 1) / 2) * k * .13
        s.group([[(b - k * .07, y), (b + math.cos(a) * d * .6 - 3, y + math.sin(a) * d * .55), (b + math.cos(a) * d, y + math.sin(a) * d), (b + k * .07, y)]], colour, w=5, dark=.2, drop=8)

def stone(s, x, y, rx, ry, seed=1, colour=STONE):
    r = random.Random(seed)
    p = [(x + math.cos(i * math.tau / 9) * rx * r.uniform(.85, 1.08), y + math.sin(i * math.tau / 9) * ry * r.uniform(.85, 1.08)) for i in range(9)]
    s.group([p], colour, drop=18); return p

def wheel(s, x, y, k, cut=None):
    s.group([oval(x, y, k, k)], WOOD_D); s.group([oval(x, y, k * .78, k * .78)], rgb("#4c3a34"), w=6, dark=0, light=0)
    for i in range(8):
        a = i * math.tau / 8 + .2
        s.group([tube([(x, y), (x + math.cos(a) * k * .84, y + math.sin(a) * k * .84)], [9, 8])], WOOD, w=6, drop=6)
    s.group([oval(x, y, k * .2, k * .2)], WOOD_L, w=6, drop=8)

def hat_man(s, x, y, k, coat, flip=1):
    """Somebody squatting under a straw hat, seen from the side: the hat hides the face."""
    f = lambda p: (x + p[0] * k * flip, y + p[1] * k)
    g = lambda *ps: [f(p) for p in ps]
    s.group([curve(g((-60, 0), (-64, -80), (-30, -168), (30, -176), (74, -96), (70, 0)))], coat)
    s.group([curve(g((-70, -20), (-96, -70), (-40, -104), (6, -66), (-14, -12)))], rgb("#5e5a58"))
    s.group([tube(g((26, -140), (-20, -96), (-84, -92)), [22 * k, 18 * k, 14 * k])], coat)
    s.group([oval(*f((-94, -92)), 15 * k, 13 * k)], rgb("#e0b48c"), w=7)
    s.group([curve(g((-40, -170), (-46, -206), (0, -220), (30, -196), (26, -162)))], rgb("#e0b48c"))
    s.group([curve(g((-46, -176), (-62, -160), (-30, -120), (-14, -168)))], rgb("#d9d6cf"), w=6)
    s.group([g((-116, -186), (-4, -272), (102, -186), (-6, -168))], rgb("#d8b46a"), marks=[([g((-116, -186), (-4, -272), (-30, -178))], rgb("#ecd08c"))])

def ox(s, x, y):
    hide, far = rgb("#8b6a52"), rgb("#634a3c")
    for a, b in ((250, 0), (540, 6)): s.group([tube([(x + a, y - 190), (x + a + 6, y - 90), (x + a, y - 6)], [40, 28, 26])], far)
    s.group([tube([(x + 650, y - 330), (x + 700, y - 220), (x + 690, y - 130)], [15, 11, 9])], far); s.group([oval(x + 690, y - 112, 17, 32)], INK, w=0)
    s.group([tube([(x + 170, y - 300), (x + 380, y - 262), (x + 610, y - 296)], [104, 126, 104]), tube([(x + 190, y - 330), (x + 60, y - 330)], [86, 64])]
        + [tube([(x + a, y - 200), (x + a - 8, y - 96), (x + a, y - 8)], [50, 32, 29]) for a in (180, 610)], hide, marks=[([oval(x + 390, y - 160, 190, 36)], rgb("#b08d6c"))])
    for a in (180, 610): s.group([[(x + a - 34, y - 26), (x + a + 32, y - 26), (x + a + 36, y + 4), (x + a - 40, y + 4)]], INK, w=4, dark=0, light=0)
    s.group([curve([(x + 84, y - 392), (x + 150, y - 440), (x + 172, y - 384), (x + 100, y - 366)])], far)
    s.group([curve([(x + 70, y - 410), (x - 10, y - 384), (x - 76, y - 300), (x - 70, y - 236), (x - 6, y - 226), (x + 76, y - 290), (x + 108, y - 360)])], hide, marks=[([oval(x - 52, y - 252, 56, 40)], rgb("#cbab8c"))])
    s.group([tube([(x + 50, y - 404), (x + 36, y - 474), (x - 24, y - 500)], [21, 15, 6])], rgb("#e4dac2")); s.group([tube([(x + 92, y - 402), (x + 124, y - 470), (x + 92, y - 512)], [20, 14, 6])], rgb("#c9bfa8"))
    s.line([(x - 6, y - 344), (x + 14, y - 336), (x + 36, y - 342)], 12); s.group([oval(x - 66, y - 272, 8, 6)], INK, w=0)
    s.line([(x - 62, y - 238), (x - 34, y - 236), (x - 14, y - 246)], 8)

def cart(s, x, y, stuck):
    s.group([tube([(x + 20, y - 190), (x - 330, y - 236)], [15, 13])], WOOD_L)
    for i, (dx, dy) in enumerate(((60, 0), (160, -26), (270, -8), (110, -70), (220, -82))): s.group([curve([(x + dx - 70, y - 236 + dy), (x + dx - 56, y - 330 + dy), (x + dx + 10, y - 350 + dy), (x + dx + 70, y - 316 + dy), (x + dx + 72, y - 236 + dy)])], rgb(("#c9a970", "#b9965c")[i % 2]))
    s.group([[(x - 20, y - 246), (x + 370, y - 262), (x + 356, y - 162), (x, y - 150)]], WOOD, marks=[([[(x - 20, y - 246 + k), (x + 370, y - 262 + k), (x + 370, y - 256 + k), (x - 20, y - 240 + k)]], WOOD_D) for k in (30, 62)])
    wheel(s, x + 180, y - (92 if stuck else 122), 126)
    if stuck:
        s.group([curve([(x + 10, y + 26), (x + 40, y - 26), (x + 120, y - 44), (x + 250, y - 40), (x + 350, y - 20), (x + 390, y + 28), (x + 200, y + 48)])], rgb("#6e5644"), marks=[([oval(x + 200, y + 10, 120, 12)], rgb("#8d7360"))])

def road_ox(s):
    ox(s, 350, 930); cart(s, 1090, 930, True); hat_man(s, 150, 940, .92, rgb("#5f7f83"), -1)
def road_ox_again(s):
    ox(s, 260, 930); cart(s, 1000, 930, False)
    s.group([curve([(1240, 660), (1222, 600), (1250, 556), (1310, 556), (1338, 600), (1320, 660)])], rgb("#7b5a46")); s.group([oval(1280, 554, 32, 14)], rgb("#c0392f"), w=7)
    s.group([oval(330, 700, 19, 23)], rgb("#e3b445"), w=7)

def road_grave(s):
    s.group([curve([(330, 936), (400, 770), (560, 640), (770, 596), (980, 646), (1130, 780), (1190, 936), (760, 956)], n=12)], rgb("#86765c"), drop=50, marks=[([curve([(420, 740), (560, 630), (770, 586), (980, 640), (1110, 750), (1000, 720), (880, 760), (760, 700), (640, 760), (540, 710)])], rgb("#7f9a55"))])
    blade = [[(748, 628), (744, 330), (790, 296), (800, 628)]]
    s.group(blade, rgb("#aab6bd"), marks=[([[(770, 628), (770, 300), (800, 290), (800, 628)]], rgb("#7f8c96"))]); s.line([(752, 470), (774, 486), (770, 520)], 6)
    s.group([[(690, 340), (850, 326), (854, 352), (694, 366)]], rgb("#8a6d3c")); s.group([[(756, 340), (752, 190), (786, 186), (792, 338)]], rgb("#5a3a34"), marks=[([[(750, 200 + k), (794, 214 + k), (794, 222 + k), (750, 208 + k)]], rgb("#8a6458")) for k in range(0, 130, 28)])
    s.group([oval(770, 178, 26, 20)], rgb("#8a6d3c"))
    s.group([tube([(792, 200), (850, 240), (840, 300)], [6, 6, 3])], rgb("#a33b32"), w=6)
    s.group([curve([(1010, 950), (990, 860), (1040, 800), (1044, 760), (1100, 760), (1104, 800), (1154, 860), (1134, 950)])], rgb("#d8dccf"), marks=[([[(1000, 868), (1146, 868), (1146, 884), (1000, 884)]], rgb("#4f7fa0"))]); s.group([oval(1072, 758, 26, 12)], rgb("#b5483c"), w=7)
    s.group([curve([(1190, 948), (1184, 906), (1250, 906), (1244, 948)])], rgb("#d8dccf")); s.group([oval(1217, 906, 32, 10)], rgb("#9fc3cc"), w=6, dark=0)
    for i, x in enumerate((320, 420, 600, 900, 1280)): tuft(s, x, 954, 70, i)
    stone(s, 480, 930, 54, 34, 3)

def kid(s, x, y, k, coat, hair, stick, seed, mouth):
    f = lambda p: (x + p[0] * k, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]; skin = rgb("#f0c8a2")
    for d in (-30, 30): s.group([tube(g((d, -90), (d, -14)), [22 * k, 18 * k])], rgb("#6a6660")); s.group([oval(*f((d - 6, -8)), 30 * k, 15 * k)], rgb("#4a3d38"), w=7)
    s.group([tube(g((52, -190), (112, -210), (126, -262)), [22 * k, 18 * k, 15 * k])], coat)
    s.group([tube(g(*stick), [10 * k, 9 * k])], WOOD_L, w=7); s.group([oval(*f((126, -270)), 18 * k, 17 * k)], skin, w=7)
    s.group([curve(g((-62, -70), (-54, -200), (0, -220), (54, -200), (64, -70), (0, -58)))], coat, marks=[([g((-70, -122), (70, -122), (70, -104), (-70, -104))], rgb("#4a4340")), ([g((-4, -220), (36, -220), (-10, -120), (-24, -130))], rgb("#ece4d2"))])
    s.group([tube(g((-50, -186), (-92, -130), (-56, -108)), [22 * k, 18 * k, 15 * k])], coat); s.group([oval(*f((-50, -106)), 17 * k, 15 * k)], skin, w=7)
    for d in (-74, 74): s.group([oval(*f((d, -290)), 15 * k, 20 * k)], skin, w=7)
    s.group([curve(g((-76, -300), (-60, -226), (0, -204), (60, -226), (76, -300), (50, -374), (-50, -374)))], skin, marks=[([oval(*f((d, -252)), 15 * k, 9 * k)], rgb("#ee9f86")) for d in (-46, 46)])
    if hair == "buns":
        for d in (-64, 64): s.group([oval(*f((d, -392)), 32 * k, 32 * k)], rgb("#33292b")); s.line(g((d - 22, -370), (d, -362), (d + 22, -370)), 9 * k, rgb("#c0392f"))
    if hair == "tuft": s.group([curve(g((-16, -386), (-26, -440), (4, -462), (30, -430), (16, -386)))], rgb("#33292b"))
    s.group([curve(g((-80, -290), (-84, -370), (-30, -412), (34, -412), (84, -368), (80, -290), (56, -334), (20, -318), (-16, -338), (-52, -318)))], rgb("#33292b"))
    for d in (-32, 32): s.group([oval(*f((d, -282)), 10 * k, 15 * k)], INK, w=0); s.group([oval(*f((d - 3, -288)), 3.5 * k, 5 * k)], (255, 255, 255), w=0, dark=0, light=0)
    for d in (-32, 32): s.line(g((d - 17, -308 + (-5 if d < 0 else 6)), (d + 17, -308 + (6 if d < 0 else -5))), 7 * k)
    if mouth == "shout":
        s.group([curve(g((-20, -250), (20, -250), (12, -224), (-12, -224)))], rgb("#8c2b30"), w=5, dark=0, light=0); s.group([g((-14, -250), (-2, -250), (-2, -240), (-14, -240))], (255, 252, 240), w=0, dark=0, light=0)
    else: s.line(g((-12, -240), (0, -234), (12, -240)), 7 * k)

def road_kids(s):
    kid(s, 420, 930, 1.12, rgb("#5f86a0"), "tuft", ((70, -330), (190, -120)), 1, "flat"); kid(s, 1130, 930, 1.0, rgb("#7f9a55"), "buns", ((130, -180), (126, -420)), 2, "flat"); kid(s, 770, 944, 1.5, rgb("#c4643f"), "tuft", ((126, -150), (140, -520)), 3, "shout")

def road_bridge(s):
    for x0, x1, seed in ((40, 420, 1), (1110, 1500, 4)):
        r = random.Random(seed)
        s.group([[(x0, 640), (x0 + 60, 590), (x1 - 40, 600), (x1, 650), (x1 - 30, 780), (x1 - 60, 960), (x0 + 30, 960)]], rgb("#7d857f"), drop=44, marks=[([[(x0 - 20, 580), (x1 + 20, 580), (x1 + 10, 660), (x1 - 60, 640), ((x0 + x1) / 2, 676), (x0 + 80, 640), (x0 - 20, 670)]], MOSS)])
        for i in range(4): a, b = r.uniform(x0 + 60, x1 - 90), r.uniform(700, 900); s.line([(a, b), (a + 26, b + 26), (a + 14, b + 60)], 7, rgb("#565d5b"))
        tuft(s, x0 + 110, 606, 60, seed); tuft(s, x1 - 80, 612, 46, seed + 1)
    s.group([tube([(290, 640), (760, 652), (1240, 634)], [40, 36, 33])], WOOD, marks=[([tube([(290, 620), (760, 632), (1240, 616)], [9, 7, 8])], WOOD_L)] + [([oval(x, 652, 20, 9)], WOOD_D) for x in (480, 700, 960, 1090)])
    s.group([oval(284, 640, 20, 40)], rgb("#d8b27e")); s.line(oval(284, 640, 10, 22), 5, WOOD_D, True, False)
    s.group([tube([(820, 622), (842, 560), (884, 530)], [10, 7, 5])], WOOD); s.group([curve([(884, 534), (890, 496), (930, 486), (920, 524)])], GRASS, w=7)
    # Water far below, only a glint.
    for i in range(6): s.line([(470 + i * 100, 900 + (i % 3) * 22), (530 + i * 100, 892 + (i % 3) * 22), (590 + i * 100, 902 + (i % 3) * 22)], 8, rgb("#bfe0e2"))

def road_voice(s):
    r = random.Random(4)
    for i in range(26): s.glow(r.uniform(180, 1360), r.uniform(330, 900), r.uniform(120, 230), rgb("#c9d3d6"), 120)
    s.glow(770, 560, 300, rgb("#1d2430"), 230); s.glow(770, 540, 200, rgb("#141a24"), 220)
    for x in (690, 850): s.eye(x, 540, 34, rgb("#8dffb0"), a=-14 if x < 770 else 14)
    for i in range(9): s.glow(r.uniform(300, 1240), r.uniform(700, 900), r.uniform(110, 190), rgb("#dfe7e8"), 150)
    for y, a, b in ((470, 360, 640), (660, 880, 1240), (780, 430, 900)): s.line([(a, y), ((a + b) / 2, y - 16), (b, y + 4)], 14, rgb("#eef3f3"))

def road_night_boat(s):
    s.group([curve([(210, 700), (330, 850), (700, 900), (1120, 860), (1330, 670), (1200, 740), (760, 780), (340, 760)])], WOOD, drop=40, marks=[([curve([(220, 716), (360, 792), (760, 812), (1180, 770), (1320, 690), (1200, 744), (760, 780), (340, 764)])], WOOD_L)])
    s.group([curve([(560, 764), (556, 620), (640, 540), (800, 520), (950, 550), (1020, 630), (1016, 760), (780, 780)])], rgb("#b99a62"), marks=[([[(540 + i * 62, 500), (560 + i * 62, 500), (552 + i * 62, 790), (532 + i * 62, 790)]], rgb("#94783f")) for i in range(1, 8)])
    s.group([curve([(610, 766), (616, 660), (690, 610), (740, 660), (742, 770)])], rgb("#3a2d2e"), dark=0, light=0)
    s.group([tube([(1090, 760), (1070, 420)], [9, 7])], WOOD_D); s.line([(1072, 430), (1150, 420), (1180, 450)], 9); s.glow(1182, 510, 130, rgb("#ffc861"), 170)
    s.group([curve([(1150, 470), (1214, 470), (1228, 512), (1214, 556), (1150, 556), (1136, 512)])], rgb("#e9893c"), marks=[([[(1174, 460), (1190, 460), (1190, 566), (1174, 566)]], rgb("#ffd98a"))]); s.group([[(1150, 456), (1214, 456), (1214, 472), (1150, 472)]], WOOD_D, w=6)
    s.group([tube([(330, 780), (420, 460), (470, 250)], [10, 9, 8])], WOOD_L)
    for i in range(12):
        x = 180 + (i * 163) % 1150; y = 894 + (i % 4) * 24; k = 60 + (i * 37) % 70
        s.line([(x, y), (x + k, y - 7), (x + 2 * k, y)], 10, rgb(("#cfe6ea", "#8fb8c6")[i % 2]))
    for i in range(5): s.line([(1130 + (i % 2) * 24, 890 + i * 20), (1180, 886 + i * 20), (1236 - (i % 2) * 26, 890 + i * 20)], 11, rgb("#ffcf73"))

def words(s, text, x, y, size, colour, step=1.08):
    names = [n for n in os.listdir(FONT) if n.lower().endswith((".ttf", ".otf"))]
    kai = [n for n in names if "kai" in n.lower() or "brush" in n.lower()] or names
    font = ImageFont.truetype(FONT + kai[0], size); d = ImageDraw.Draw(s.im)
    for i, c in enumerate(text): d.text((x, y + i * size * step), c, font=font, fill=colour + (255,), anchor="mm")

def road_letter(s):
    stone(s, 1010, 850, 250, 140, 7); s.group([curve([(800, 780), (900, 716), (1060, 716), (1200, 780), (1100, 790), (980, 760), (880, 800)])], MOSS, w=0, light=0)
    s.group([[(470, 880), (590, 380), (900, 456), (784, 950)]], rgb("#ead9b0"), marks=[([[(560, 860), (640, 520), (724, 540), (640, 880)]], rgb("#f6ecd0")), ([[(470, 880), (500, 750), (560, 900)]], rgb("#d3bd8e"))])
    t = Sheet(); words(t, "何三更", 680, 600, 74, rgb("#40342e")); s.im.alpha_composite(t.im.rotate(-13.5, center=(684, 690), resample=Image.BICUBIC, translate=(-14, 6)))
    s.group([curve([(818, 480), (860, 470), (884, 506), (862, 546), (818, 540), (798, 510)])], rgb("#b03a2e")); s.line(oval(842, 508, 20, 20), 6, rgb("#7c231d"), True, False)
    for i, (x, k) in enumerate(((420, 130), (560, 96), (700, 90), (850, 110), (1230, 130), (1010, 80), (330, 80))): tuft(s, x, 966, k, i, rgb(("#6f8f4e", "#87a65a")[i % 2]))
    for x, y in ((520, 800), (620, 460), (770, 900)): s.group([oval(x, y, 10, 13)], rgb("#cfe9ee"), w=4, dark=.1, drop=4)

def road_fortune(s):
    s.group([tube([(1130, 960), (1120, 130)], [11, 9])], WOOD_D); s.group([tube([(1030, 170), (1330, 156)], [9, 8])], WOOD_D)
    s.group([[(1160, 170), (1318, 162), (1326, 640), (1246, 600), (1168, 650)]], rgb("#ead9b0"), marks=[([[(1160, 162), (1322, 156), (1322, 186), (1160, 192)]], rgb("#a33b32"))]); words(s, "铁口直断", 1243, 258, 88, rgb("#40342e"))
    for x in (380, 960): s.group([tube([(x, 700), (x - 10, 956)], [17, 15])], WOOD_D)
    s.group([[(300, 640), (1040, 640), (1070, 712), (270, 712)]], rgb("#7b4b8c"), marks=[([[(270, 694), (1070, 694), (1070, 712), (270, 712)]], rgb("#e0b65a"))]); s.group([[(290, 712), (1050, 712), (1040, 830), (960, 806), (860, 836), (760, 806), (660, 836), (560, 806), (460, 836), (380, 806), (300, 830)]], rgb("#6a3f7c"), drop=36)
    s.group([curve([(420, 640), (410, 500), (430, 484), (530, 484), (550, 500), (540, 640)])], rgb("#b98a4e"), marks=[([[(400, 560), (560, 560), (560, 580), (400, 580)]], rgb("#8a3b30"))])
    for i, (dx, dy) in enumerate(((-34, -90), (-16, -124), (4, -104), (24, -130), (40, -86))): s.group([tube([(480 + dx * .7, 500), (480 + dx * 1.5, 500 + dy)], [7, 8])], rgb("#e4cf9a"), w=6); s.group([oval(480 + dx * 1.5, 500 + dy, 10, 14)], rgb("#c0392f"), w=0)
    s.group([curve([(700, 600), (716, 652), (830, 652), (846, 600)])], rgb("#b7a58c")); s.group([oval(773, 600, 74, 16)], rgb("#7d6d58"), w=7, dark=0); s.line([(812, 604), (800, 622), (812, 640)], 7)
    for i, x in enumerate((760, 792)): s.group([[(x - 14, 598), (x, 578), (x + 14, 598), (x, 612)]], rgb("#8fe0d0"), w=5, drop=6)
    for i in range(3): s.group([oval(940 + i * 34, 632 - (i % 2) * 8, 17, 12)], rgb("#c99a3f"), w=6, drop=6)

def road_bag(s):
    s.glow(770, 560, 330, rgb("#8fe8dc"), 130)
    s.group([curve([(500, 950), (420, 850), (450, 700), (580, 620), (780, 600), (980, 620), (1100, 710), (1130, 860), (1040, 950), (770, 966)])], rgb("#a97b4c"), drop=50, marks=[([curve([(820, 760), (930, 740), (960, 830), (880, 880), (800, 840)])], rgb("#8a5f3a"))])
    for a, b in ((818, 756), (930, 742), (956, 828), (884, 876), (804, 838)): s.line([(a - 14, b - 10), (a + 14, b + 10)], 6, rgb("#e4cf9a"))
    s.group([oval(770, 610, 210, 62)], rgb("#5a3d2a"), dark=0, light=0)
    r = random.Random(8)
    for i in range(17):
        x, y, k = 770 + r.uniform(-165, 165), 600 - r.uniform(0, 62) * (1 - abs(i - 8) / 14), r.uniform(26, 42)
        s.group([[(x - k, y), (x - k * .4, y - k * .9), (x + k * .5, y - k), (x + k, y - k * .1), (x + k * .3, y + k * .7), (x - k * .5, y + k * .6)]], rgb(("#7fd8cc", "#a9ece2", "#5fbfb8")[i % 3]), w=6, drop=12)
    s.group([curve([(552, 610), (600, 660), (770, 684), (940, 662), (988, 610), (1000, 650), (930, 706), (770, 726), (610, 706), (540, 650)])], rgb("#c2935f"))
    s.group([tube([(560, 700), (500, 760), (520, 850)], [11, 10, 9])], rgb("#b03a2e")); s.group([tube([(980, 700), (1050, 740), (1040, 800)], [11, 10, 9])], rgb("#b03a2e"))
    for i, (x, k) in enumerate(((330, 90), (1240, 100), (1130, 60), (430, 60))): tuft(s, x, 966, k, i)

def road_tea(s):
    for x in (300, 1240): s.group([tube([(x, 330), (x, 956)], [15, 16])], WOOD_D)
    s.group([[(180, 340), (420, 170), (1130, 170), (1370, 340)]], rgb("#b99a62"), drop=36, marks=[([[(200 + i * 98, 350), (430 + i * 60, 160), (442 + i * 60, 160), (224 + i * 98, 350)]], rgb("#94783f")) for i in range(12)])
    s.group([[(180, 334), (1370, 334), (1370, 372)] + [(1370 - i * 60, 372 + (i % 2) * 30) for i in range(20)] + [(180, 372)]], rgb("#5f86a0"), drop=16)
    s.group([[(350, 650), (1010, 650), (1030, 690), (330, 690)]], WOOD_L); 
    for x in (390, 960): s.group([tube([(x, 690), (x - 6, 956)], [16, 15])], WOOD)
    for x in (450, 560, 670):
        s.group([curve([(x - 40, 616), (x - 26, 652), (x + 26, 652), (x + 40, 616)])], rgb("#dfe3d6"), w=7, drop=10); s.group([oval(x, 616, 41, 11)], rgb("#b9803f"), w=6, dark=0)
    s.group([curve([(1060, 956), (1050, 760), (1090, 720), (1200, 720), (1236, 760), (1226, 956)])], rgb("#8d6a58"), drop=34); s.group([curve([(1096, 930), (1098, 850), (1143, 822), (1188, 850), (1190, 930)])], rgb("#2c2023"), dark=0, light=0)
    s.glow(1143, 890, 60, rgb("#ff8a35"), 200); s.flame(1126, 926, 50, 1); s.flame(1160, 926, 60, 2)
    s.group([curve([(1064, 716), (1056, 626), (1100, 580), (1186, 580), (1230, 626), (1222, 716)])], rgb("#565c66"), drop=30); s.group([tube([(1060, 650), (1010, 620), (1000, 580)], [17, 12, 9])], rgb("#565c66")); s.group([oval(1143, 578, 44, 13)], rgb("#7b828d")); s.group([oval(1143, 560, 13, 11)], rgb("#7b828d"), w=7)
    s.line([(1070, 590), (1060, 490), (1143, 460), (1226, 490), (1216, 590)], 11, taper=False)
    for i, x in enumerate((990, 1150, 1030)): s.line([(x, 540 - i * 24), (x + 22, 500 - i * 24), (x - 8, 462 - i * 24), (x + 16, 424 - i * 24)], 13, rgb("#f3f5f2"))
    for x in (500, 800): s.group([[(x - 80, 836), (x + 80, 836), (x + 86, 862), (x - 86, 862)]], WOOD); [s.group([tube([(x + d, 862), (x + d * 1.15, 962)], [11, 10])], WOOD_D) for d in (-60, 60)]

def beasts():
    """The wolf from the rain is the painted one with half an ear gone; the boar in the field is its own first pose."""
    w = Image.open("assets/art/beasts_atlas_v1.png").convert("RGBA").crop((81, 15, 756, 458)); w.save(OUT + "road_wolf.png", optimize=True); gone = Image.new("L", w.size, 255); d = ImageDraw.Draw(gone)
    cut = [(112, 31), (118, 36), (123, 29), (128, 35), (137, 29)]
    d.polygon(cut + [(138, -2), (112, -2)], fill=0); w.putalpha(ImageChops.multiply(w.getchannel("A"), gone))
    ImageDraw.Draw(w).line(cut[:-1] + [(134, 31)], fill=INK + (255,), width=2); w.save(OUT + "road_torn_ear.png", optimize=True)
    y = Image.open("assets/art/battle/ye_zhu.png").convert("RGBA").crop((0, 0, 768, 512))
    y.crop(y.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox()).save(OUT + "road_field.png", optimize=True)

ALL = {k: v for k, v in list(globals().items()) if k.startswith("road_") and callable(v)}
if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    beasts()
    for name in sys.argv[1:] or ALL:
        s = Sheet(); ALL[name](s)
        im = s.im.resize((768, 512), Image.LANCZOS)
        # Mist and light fade out before the edge of the picture.
        edge = Image.new("L", im.size, 0); ImageDraw.Draw(edge).rectangle([60, 60, 707, 451], fill=255)
        if name in ("road_voice", "road_bag"): im.putalpha(ImageChops.multiply(im.getchannel("A"), edge.filter(ImageFilter.GaussianBlur(26))))
        im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()); im.save(OUT + name + ".png", optimize=True); print(name, im.size)
