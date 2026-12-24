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

def hat_man(s, x, y, k, coat, flip=1, beard=True):
    """Somebody squatting under a straw hat, seen from the side: the hat hides the face."""
    f = lambda p: (x + p[0] * k * flip, y + p[1] * k)
    g = lambda *ps: [f(p) for p in ps]
    s.group([curve(g((-60, 0), (-64, -80), (-30, -168), (30, -176), (74, -96), (70, 0)))], coat)
    s.group([curve(g((-70, -20), (-96, -70), (-40, -104), (6, -66), (-14, -12)))], rgb("#5e5a58"))
    s.group([tube(g((26, -140), (-20, -96), (-84, -92)), [22 * k, 18 * k, 14 * k])], coat)
    s.group([oval(*f((-94, -92)), 15 * k, 13 * k)], rgb("#e0b48c"), w=7)
    s.group([curve(g((-40, -170), (-46, -206), (0, -220), (30, -196), (26, -162)))], rgb("#e0b48c"))
    if beard: s.group([curve(g((-46, -176), (-62, -160), (-30, -120), (-14, -168)))], rgb("#d9d6cf"), w=6)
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

# --- 开头几日与路上常见的事 ---------------------------------------------------------------------------------------
JADE, PAPER, GOLD, RED = rgb("#8fc7a4"), rgb("#ece0c2"), rgb("#d9b25c"), rgb("#b5443a")

def table(s, x0, x1, y, foot, cloth=None):
    """A table seen from the front: the top at y, the feet at foot."""
    for x in (x0 + 66, x1 - 66): s.group([tube([(x, y + 40), (x, foot - 30)], [17, 15])], WOOD_D)
    s.group([[(x0 + 30, y + 40), (x1 - 30, y + 40), (x1 - 46, y + 132), (x0 + 46, y + 132)]], WOOD_D, marks=[([[(x0, y + 82), (x1, y + 82), (x1, y + 90), (x0, y + 90)]], rgb("#5a3a28"))])
    for x in (x0 + 22, x1 - 22): s.group([tube([(x, y + 40), (x, foot)], [25, 21])], WOOD)
    s.group([[(x0 + 46, y - 44), (x1 - 46, y - 44), (x1 + 14, y + 16), (x0 - 14, y + 16)]], WOOD_L, marks=[([[(x0 + a, y - 44), (x0 + a + 90, y - 44), (x0 + a + 60, y - 36), (x0 + a - 20, y - 36)]], WOOD) for a in (160, 460, 700)])
    s.group([[(x0 - 14, y + 16), (x1 + 14, y + 16), (x1 + 14, y + 50), (x0 - 14, y + 50)]], WOOD, drop=14)
    if cloth: c = (x0 + x1) / 2; s.group([[(c - 110, y - 44), (c + 110, y - 44), (c + 126, y + 16), (c + 122, y + 170), (c, y + 200), (c - 122, y + 170), (c - 126, y + 16)]], cloth, marks=[([[(c - 130, y + 146), (c, y + 176), (c + 130, y + 146), (c + 130, y + 158), (c, y + 188), (c - 130, y + 158)]], GOLD)])

def lamp(s, x, y, k=1.0):
    s.glow(x, y - 190 * k, 230 * k, rgb("#ffcf7a"), 120)
    s.group([curve([(x - 60 * k, y), (x - 44 * k, y - 22 * k), (x + 44 * k, y - 22 * k), (x + 60 * k, y)])], rgb("#7a5d35")); s.group([tube([(x, y - 16 * k), (x, y - 110 * k)], [11 * k, 9 * k])], rgb("#a37f45"))
    s.group([curve([(x - 62 * k, y - 132 * k), (x + 62 * k, y - 132 * k), (x + 30 * k, y - 98 * k), (x - 30 * k, y - 98 * k)])], rgb("#a37f45"))
    s.group([curve([(x, y - 230 * k), (x + 26 * k, y - 172 * k), (x + 16 * k, y - 136 * k), (x - 16 * k, y - 136 * k), (x - 26 * k, y - 170 * k)])], rgb("#ffb347"), w=7, drop=8); s.group([oval(x, y - 154 * k, 9 * k, 16 * k)], rgb("#fff3c4"), w=0, dark=0, light=0)

def abacus(s, x, y, k=1.0):
    f = lambda a, b: (x + a * k, y + b * k)
    s.group([[f(-150, -10), f(-126, -130), f(150, -130), f(166, -10)]], WOOD_D); s.group([[f(-128, -24), f(-108, -116), f(134, -116), f(146, -24)]], rgb("#e6d3a4"), w=6, dark=0, light=0)
    s.line([f(-116, -88), f(12, -88), f(140, -88)], 9, WOOD_D, taper=False)
    r = random.Random(5)
    for i in range(7):
        a = -96 + i * 38; s.line([f(a, -24), f(a + 1, -70), f(a + 2, -116)], 5, WOOD_D, taper=False)
        for b in (-102, *(-74 + j * 15 + (r.random() < .5) * 8 for j in range(3))): s.group([oval(*f(a, b), 15 * k, 8 * k)], rgb("#4a2f2a"), w=5, drop=4)

def pouch(s, x, y, k, colour):
    s.group([curve([(x - 90 * k, y), (x - 100 * k, y - 70 * k), (x - 34 * k, y - 130 * k), (x + 34 * k, y - 130 * k), (x + 100 * k, y - 70 * k), (x + 90 * k, y)])], colour)
    s.group([curve([(x - 32 * k, y - 126 * k), (x - 58 * k, y - 176 * k), (x, y - 160 * k), (x + 58 * k, y - 178 * k), (x + 32 * k, y - 126 * k)])], colour); s.line([(x - 38 * k, y - 126 * k), (x, y - 120 * k), (x + 38 * k, y - 126 * k)], 13 * k, RED, taper=False)

def coin(s, x, y, k=1.0): s.group([curve([(x - 30 * k, y), (x - 18 * k, y - 20 * k), (x + 18 * k, y - 22 * k), (x + 30 * k, y - 2), (x + 10 * k, y + 14 * k), (x - 14 * k, y + 13 * k)])], rgb("#9fd6d0"), w=6, drop=8)

def herb(s, x, y, k, seed, colour=GRASS, bloom=None):
    r = random.Random(seed)
    for i in (-1, 0, 1):
        tip = (x + i * 44 * k + r.uniform(-8, 8), y - (124 - abs(i) * 22) * k); s.line([(x, y), ((x + tip[0]) / 2 + i * 8, y - 60 * k), tip], 7, rgb("#4f6b3a"), taper=False)
        for j in (.4, .66, .9):
            q = (x + (tip[0] - x) * j, y + (tip[1] - y) * j)
            for d in (-1, 1): s.group([curve([q, (q[0] + d * 20 * k, q[1] - 24 * k), (q[0] + d * 44 * k, q[1] - 16 * k), (q[0] + d * 24 * k, q[1] + 4 * k)])], colour, w=5, drop=6)
        if bloom: s.group([oval(tip[0], tip[1] - 6 * k, 15 * k, 14 * k)], bloom, w=5, drop=6)

def basket(s, x, y, k, tilt=0):
    """A herb gatherer's basket with its back strap; tilted it lies on its side."""
    c, q = math.cos(tilt), math.sin(tilt); f = lambda a, b: (x + (a * c - b * q) * k, y + (a * q + b * c) * k)
    s.group([[f(-96, -210), f(96, -210), f(74, 0), f(-74, 0)]], rgb("#c49a57"), marks=[([[f(-110, -180 + i * 44), f(110, -180 + i * 44), f(110, -164 + i * 44), f(-110, -164 + i * 44)]], rgb("#94703a")) for i in range(4)])
    for a in (-56, -18, 20, 58): s.line([f(a, -204), f(a * .9, -100), f(a * .78, -6)], 5, rgb("#94703a"), taper=False)
    ring = [f(math.cos(i * math.tau / 14) * 104, -212 + math.sin(i * math.tau / 14) * 30) for i in range(14)]
    s.group([curve(ring)], rgb("#e0bc78")); s.group([curve([f(math.cos(i * math.tau / 14) * 82, -212 + math.sin(i * math.tau / 14) * 18) for i in range(14)])], rgb("#4f3c2a"), w=5, dark=0, light=0)

def lettering(s, x, y, text, size, colour):
    """Characters in the game's own hand, one under another."""
    f = ImageFont.truetype(FONT + sorted(q for q in os.listdir(FONT) if q.lower().endswith((".ttf", ".otf")))[0], size)
    im = Image.new("L", s.im.size, 0); d = ImageDraw.Draw(im)
    for i, c in enumerate(text): d.text((x, y + (i - (len(text) - 1) / 2) * size * 1.02), c, 255, f, "mm")
    s.im.paste(Image.new("RGBA", s.im.size, tuple(colour) + (255,)), (0, 0), im)

def azhi_token(s):
    """Her father's basket: its foot patched with rope, the bamboo tag with her name, half a notebook."""
    basket(s, 640, 930, 2.75)
    for i, (x, y) in enumerate(((512, 840), (560, 868), (608, 846), (656, 874), (704, 850))): s.group([tube([(x - 34, y - 26), (x + 34, y + 26)], [10, 9])], rgb("#d8c69a"), w=5, drop=5); s.group([tube([(x + 32, y - 28), (x - 32, y + 28)], [10, 9])], rgb("#c6b283"), w=5, drop=5)
    s.line([(500, 902), (430, 918), (404, 950)], 10, rgb("#c6b283"))
    s.line([(806, 372), (850, 420), (846, 470)], 9, rgb("#8a4a3c"), taper=False)
    s.group([[(780, 466), (916, 458), (924, 760), (786, 770)]], rgb("#d3c07a"), drop=20, marks=[([[(776, 600), (930, 592), (930, 602), (776, 610)]], rgb("#b3a05e"))])
    s.group([oval(848, 494, 11, 11)], INK, w=0, dark=0, light=0); lettering(s, 852, 632, "阿芷", 104, rgb("#4a3423"))
    s.group([[(980, 900), (1230, 868), (1330, 926), (1070, 966)]], rgb("#4f6b74"), drop=12); s.group([[(990, 884), (1226, 854), (1318, 908), (1072, 944)]], rgb("#e9dfc4"), w=7, drop=8)
    for i in range(5): s.line([(1040 + i * 44, 888 - i * 6), (1106 + i * 44, 926 - i * 6)], 5, rgb("#8b7f6c"), taper=False)
    s.group([curve([(1222, 856), (1262, 846), (1330, 894), (1318, 908)], False) + [(1222, 856)]], rgb("#f6efda"), w=5, drop=4)

def rushi_inn(s):
    table(s, 330, 1230, 640, 950, rgb("#3f6f72"))
    s.group([[(690, 612), (870, 612), (900, 654), (664, 654)]], rgb("#8a3c45"), w=7, drop=8)
    s.glow(780, 596, 100, JADE, 120); s.group([oval(780, 600, 56, 40)], JADE, drop=16); s.group([oval(780, 594, 30, 19)], rgb("#5d3038"), w=7, dark=0, light=0); s.line([(740, 592), (752, 574), (776, 566)], 8, rgb("#e8fff0"))
    # The dye coming off it.
    s.group([curve([(812, 626), (838, 634), (846, 652), (820, 658), (806, 642)])], rgb("#b9b3a0"), w=5, drop=5)
    lamp(s, 460, 628, 1.0); abacus(s, 1040, 644, 1.0)
    for i in range(3): s.group([[(560 + i * 8, 632 - i * 13), (650 + i * 8, 632 - i * 13), (656 + i * 8, 645 - i * 13), (554 + i * 8, 645 - i * 13)]], (PAPER, rgb("#6b87a0"), PAPER)[i], w=6, drop=4)

def rushi_path(s):
    table(s, 280, 1290, 660, 950); lamp(s, 800, 640, 1.1)
    # The empty sword case, open, and the pages laid out beside it.
    s.group([[(330, 610), (690, 588), (704, 640), (340, 664)]], rgb("#5a3431"), drop=16); s.group([[(352, 622), (680, 600), (688, 630), (358, 652)]], rgb("#30222a"), w=6, dark=0, light=0)
    s.group([curve([(420, 634), (520, 622), (640, 612), (640, 604), (520, 612), (420, 624)])], rgb("#54404c"), w=0, dark=0, light=0); s.group([[(318, 600), (330, 542), (690, 516), (690, 588)]], rgb("#7a4a40"), marks=[([[(330, 570), (690, 546), (690, 552), (330, 576)]], GOLD)])
    for i, (x, y, c) in enumerate(((920, 640, "#8fb7d0"), (1010, 656, "#d98556"), (1100, 640, "#a9d9e6"), (1190, 658, "#93b26a"), (970, 612, "#c9a06a"), (1070, 610, "#b49ad0"), (1160, 614, "#e0c873"))):
        s.group([[(x - 34, y - 22), (x + 34, y - 26), (x + 42, y + 18), (x - 36, y + 22)]], PAPER, w=6, drop=6); s.group([oval(x + 2, y - 3, 14, 10)], rgb(c), w=4, drop=3)

def rushi_gate(s):
    wheel(s, 1140, 470, 130)
    s.group([[(560, 560), (1010, 396), (1120, 560), (1060, 760), (640, 860)]], WOOD, drop=36, marks=[([[(560 + k, 560 + k * 1.6), (1010 + k * .7, 396 + k * 1.6), (1010 + k * .7, 406 + k * 1.6), (560 + k, 570 + k * 1.6)]], WOOD_D) for k in (50, 100, 150)])
    s.group([tube([(640, 800), (330, 700)], [16, 13])], WOOD_L); wheel(s, 960, 800, 130)
    s.group([curve([(430, 930), (470, 800), (560, 742), (650, 800), (700, 930)])], rgb("#c9a970")); s.group([curve([(500, 780), (460, 720), (560, 744), (650, 716), (622, 786)])], rgb("#c9a970")); s.line([(506, 784), (560, 794), (620, 786)], 13, RED, taper=False)
    for i, (x, k, b) in enumerate(((190, .9, None), (300, 1.1, rgb("#e8d9f0")), (400, .8, None), (760, 1, rgb("#e07a5a")), (1180, 1.05, None), (1290, .9, rgb("#e8d9f0")))): herb(s, x, 940 - (i % 2) * 20, k, i, (GRASS, rgb("#8fae5a"), rgb("#5f9a7c"))[i % 3], b)

def road_peddler(s):
    s.group([tube([(1060, 940), (1040, 700), (1080, 470), (1040, 260)], [74, 56, 48, 36]), tube([(1070, 520), (1180, 400), (1300, 350)], [30, 22, 12])], rgb("#7b5a45"))
    for x, y, r in ((900, 230, 150), (1080, 150, 170), (1260, 240, 160), (1350, 350, 100), (800, 320, 90)): s.group([curve([(x + math.cos(i * math.tau / 9) * r * (1 + .1 * (i % 2)), y + math.sin(i * math.tau / 9) * r * .62) for i in range(9)])], rgb("#6f9a5c"), drop=40)
    hat_man(s, 940, 945, 1.15, rgb("#8a6a86"), 1)
    s.group([tube([(180, 700), (430, 660), (690, 706)], [11, 14, 11])], WOOD_L)
    for x in (230, 630):
        for d in (-80, 80): s.line([(x, 700), (x + d * .6, 760), (x + d, 800)], 6, rgb("#5a4a3a"), taper=False)
        basket(s, x, 946, .82)
    for i, x in enumerate((180, 230, 284)): herb(s, x, 780, .62, i + 3, (GRASS, rgb("#8fae5a"))[i % 2], (None, rgb("#e07a5a"), None)[i])
    for x, c in ((580, "#d8dccf"), (636, "#7fa7a0"), (690, "#c98a5c")): s.group([curve([(x - 25, 786), (x - 28, 742), (x - 10, 720), (x + 10, 720), (x + 28, 742), (x + 25, 786)])], rgb(c), w=6, drop=10); s.group([oval(x, 716, 13, 8)], RED, w=5, drop=4)

def demon_scout(s):
    s.glow(700, 520, 330, rgb("#6d4a9a"), 90)
    robe = rgb("#3b3548")
    s.group([curve([(560, 950), (570, 620), (640, 430), (740, 330), (850, 420), (900, 640), (920, 950)])], robe, drop=46, marks=[([[(700, 520), (724, 520), (700, 950), (660, 950)]], rgb("#5a4d73"))])
    s.group([curve([(640, 440), (650, 320), (740, 250), (830, 320), (836, 440), (740, 480)])], robe); s.group([curve([(672, 420), (682, 346), (740, 314), (790, 350), (790, 430), (730, 456)])], rgb("#171420"), w=7, dark=0, light=0)
    for x in (704, 752): s.glow(x, 386, 30, rgb("#c6f08a"), 170); s.group([curve([(x - 17, 382), (x, 376), (x + 17, 388), (x, 393)])], rgb("#e2ffb0"), w=0, dark=0, light=0)
    # The banner showing from the sleeve.
    s.group([tube([(520, 860), (430, 420), (420, 250)], [11, 10, 9])], rgb("#cbbd9c")); s.group([curve([(420, 262), (330, 270), (262, 330), (300, 420), (250, 520), (330, 590), (300, 690), (400, 640), (452, 560)])], rgb("#2a2433"), drop=26, marks=[([oval(350, 420, 34, 40)], rgb("#8c5fb8")), ([oval(340, 414, 9, 12), oval(362, 414, 9, 12), oval(350, 446, 10, 12)], INK)])
    s.group([oval(420, 240, 24, 26)], rgb("#e2dcc8"), w=7); s.group([tube([(660, 560), (560, 640), (484, 640)], [46, 44, 32])], robe); s.group([oval(470, 640, 24, 22)], rgb("#b9b4a8"), w=7)
    bark = rgb("#5d5248"); s.group([tube([(980, 960), (950, 700), (980, 400), (940, 90)], [150, 120, 112, 96]), tube([(960, 380), (820, 230), (700, 190)], [42, 26, 12])], bark, drop=60)
    for x, y, q in ((820, 150, 110), (1130, 170, 130), (980, 110, 150)): s.group([curve([(x + math.cos(i * math.tau / 9) * q * (1 + .12 * (i % 2)), y + math.sin(i * math.tau / 9) * q * .56) for i in range(9)])], rgb("#3f5a4c"), drop=34)
    for a, b in ((900, 330), (1000, 520), (930, 700)): s.line([(a, b), (a + 14, b + 90), (a - 4, b + 170)], 8, INK)
    for i, x in enumerate((520, 860, 1090, 1180)): tuft(s, x, 962, 86, i, rgb("#587052"))

def pursued_traveller(s):
    blood = rgb("#a8322f")
    for x, y, r in ((300, 930, 34), (420, 900, 18), (180, 902, 14), (1130, 930, 26), (1230, 900, 14)): s.group([oval(x, y, r * 1.6, r * .5)], blood, w=0, dark=.15, light=0)
    basket(s, 700, 850, 1.35, 1.3)
    s.glow(1090, 700, 150, rgb("#ffc890"), 100)
    s.group([curve([(1060, 900), (1066, 800), (1100, 800), (1112, 900)])], rgb("#e6cfa4")); s.group([curve([(930, 796), (980, 706), (1090, 672), (1200, 710), (1240, 800), (1090, 826)])], rgb("#c2503c"), marks=[([curve([(960, 780), (1010, 726), (1090, 706), (1170, 730), (1210, 784), (1090, 764)])], rgb("#e58a5a"))]); s.line([(990, 742), (1080, 714), (1160, 736)], 8, rgb("#ffd9a8"))
    s.group([curve([(420, 944), (440, 860), (560, 830), (640, 880), (620, 944), (520, 960)])], rgb("#6f8794"), marks=[([oval(540, 900, 44, 22)], blood)]); s.line([(470, 880), (520, 890), (560, 930)], 7, rgb("#4d6270"))
    s.group([tube([(180, 860), (420, 700)], [11, 11])], WOOD_L); s.group([[(400, 660), (478, 700), (500, 790), (440, 760), (396, 716)]], rgb("#9aa4a6"))
    for i, x in enumerate((880, 1010, 1300)): herb(s, x, 944, .8, i, (GRASS, rgb("#8fae5a"))[i % 2])

def road_robbers(s):
    s.group([tube([(160, 860), (1360, 800)], [84, 74])], rgb("#80604a"), drop=40); s.group([oval(1366, 800, 40, 74)], rgb("#dcb98a")); s.line([(1352, 790), (1366, 776), (1380, 800), (1364, 822), (1350, 806)], 6, rgb("#a37a50"), taper=False)
    for x, y in ((400, 780), (640, 770), (1150, 740)): s.group([tube([(x, y + 20), (x + 30, y - 60), (x + 70, y - 90)], [22, 15, 7])], rgb("#80604a"))
    for a in (300, 560, 900, 1180): s.line([(a, 850), (a + 80, 838), (a + 150, 846)], 7, rgb("#54402f"))
    # A sabre driven into it, a red rag on the ring.
    s.group([curve([(770, 800), (752, 600), (772, 400), (850, 396), (850, 600), (826, 800)], n=10)], rgb("#b8c3c8"), marks=[([[(752, 380), (786, 380), (790, 810), (752, 810)]], rgb("#e4edf0"))]); s.group([[(740, 372), (876, 362), (880, 396), (744, 408)]], rgb("#8a6d3c")); s.group([tube([(806, 372), (790, 226)], [17, 16])], rgb("#5a3a34")); s.group([oval(786, 196, 32, 32)], rgb("#8a6d3c")); s.group([oval(786, 196, 14, 14)], rgb("#4a4038"), w=5, dark=0, light=0)
    s.group([curve([(800, 206), (880, 190), (960, 230), (1040, 206), (1000, 270), (920, 280), (850, 246)])], RED, drop=14)
    for i, x in enumerate((130, 480, 1080, 1420)): tuft(s, x, 950, 80, i)

def herb_shortage(s):
    table(s, 300, 1260, 660, 950, rgb("#4d7a63"))
    # The scales: one pan stones, the other a single stalk.
    s.group([tube([(780, 640), (780, 300)], [15, 12])], GOLD); s.group([curve([(700, 644), (730, 612), (830, 612), (860, 644)])], GOLD); s.group([tube([(540, 380), (780, 316), (1020, 270)], [9, 13, 9])], GOLD); s.group([oval(780, 298, 24, 24)], GOLD)
    for x, y in ((540, 380), (1020, 270)):
        for d in (-84, 84): s.line([(x, y), (x + d * .5, y + 80), (x + d, y + 150)], 5, rgb("#6a5230"), taper=False)
        s.group([curve([(x - 100, y + 150), (x + 100, y + 150), (x + 54, y + 194), (x - 54, y + 194)])], rgb("#b88f44"))
    for x, y in ((500, 520), (546, 508), (588, 522), (526, 494)): coin(s, x, y, 1.1)
    herb(s, 1020, 422, .85, 4, GRASS)
    s.group([[(1100, 470), (1260, 462), (1266, 640), (1106, 648)]], rgb("#d9b98a"), drop=14)
    for y, c in ((506, RED), (556, RED), (606, INK)): s.line([(1130, y), (1180, y - 4), (1236, y - 2)], 11, INK); (c == RED) and s.line([(1120, y + 14), (1180, y - 6), (1244, y - 18)], 8, RED)
    for i, x in enumerate((360, 420)): s.group([curve([(x - 40, 640), (x - 44, 570), (x - 16, 540), (x + 16, 540), (x + 44, 570), (x + 40, 640)])], rgb(("#7fa7a0", "#d8dccf")[i]), drop=14); s.group([oval(x, 536, 22, 10)], rgb("#4a3a34"), w=6, drop=4)

def slope_caravan(s):
    ox(s, 240, 930)
    for i, (x, y, c) in enumerate(((1040, 640, "#a5764a"), (1190, 640, "#8f6440"), (1110, 530, "#b98a58"))): s.group([[(x, y), (x + 140, y - 6), (x + 140, y + 104), (x, y + 110)]], rgb(c), marks=[([[(x + 56, y - 10), (x + 82, y - 10), (x + 82, y + 114), (x + 56, y + 114)]], rgb("#5a3a28"))])
    s.group([tube([(1010, 740), (720, 700)], [15, 13])], WOOD_L); s.group([[(980, 740), (1390, 732), (1376, 806), (1000, 814)]], WOOD); wheel(s, 1190, 836, 116)
    s.group([tube([(1360, 740), (1364, 180)], [12, 9])], WOOD_D); s.group([curve([(1356, 200), (1240, 190), (1130, 230), (1030, 210), (1050, 300), (1030, 400), (1130, 420), (1240, 384), (1356, 400)])], rgb("#c08a3c"), drop=26, marks=[([oval(1200, 304, 62, 60)], rgb("#f0dcae"))]); lettering(s, 1200, 304, "宝", 92, INK)

def slope_common_return(s):
    for i in range(13): tuft(s, 130 + i * 106, 900 + (i % 3) * 14, 190 + (i % 4) * 30, i, (rgb("#7d9a4e"), rgb("#93ab5a"), rgb("#6d8d4c"))[i % 3], 6)
    for i, (x, c) in enumerate(((300, "#c0503f"), (620, "#4f86a0"), (940, "#d2a13f"), (1250, "#7a5f9a"))):
        s.group([tube([(x, 950), (x + 10, 380 - i * 14)], [14, 11])], rgb("#a9b765"), marks=[([[(x - 30, y), (x + 40, y), (x + 40, y + 9), (x - 30, y + 9)]], rgb("#6f7f3a")) for y in range(420, 940, 104)])
        s.group([curve([(x + 8, 420), (x + 90, 400), (x + 170, 430), (x + 150, 500), (x + 80, 480), (x + 8, 500)])], rgb(c), drop=12)
        if i < 3: s.line([(x + 6, 640), (x + 165, 690), (x + 326, 630)], 7, rgb("#d9c79c"), taper=False)
    for i in range(12): tuft(s, 160 + i * 112, 962, 90, i + 20)
    basket(s, 790, 956, .9)

def slope_leased_return(s):
    s.group([curve([(420, 950), (500, 890), (780, 872), (1040, 890), (1120, 950), (770, 966)])], rgb("#7a624a"))
    for x in (590, 970): s.group([tube([(x, 930), (x + 6, 420)], [30, 26])], rgb("#5a443a"), marks=[([[(x - 40, 330), (x + 50, 330), (x + 50, 560), (x + 10, 520), (x - 40, 590)]], rgb("#2b2426"))])
    s.group([[(480, 470), (560, 440), (1000, 420), (1100, 452), (1080, 700), (1010, 716), (560, 736), (470, 700)]], rgb("#8d6a4a"), drop=30, marks=[([curve([(460, 440), (720, 420), (640, 500), (560, 540), (500, 640), (440, 620)])], rgb("#2f2628")), ([curve([(1110, 640), (1000, 660), (960, 740), (1110, 740)])], rgb("#2f2628"))])
    im = Image.new("L", s.im.size, 0); d = ImageDraw.Draw(im); f = ImageFont.truetype(FONT + sorted(q for q in os.listdir(FONT) if q.lower().endswith((".ttf", ".otf")))[0], 150)
    d.text((790, 584), "宝丰", 255, f, "mm"); s.im.paste(Image.new("RGBA", s.im.size, RED + (255,)), (0, 0), im)
    for x, y in ((560, 470), (1030, 452)): s.group([oval(x, y, 11, 11)], rgb("#6d747a"), w=5, drop=4)
    for x, y in ((520, 420), (700, 396)): s.line([(x, y), (x - 24, y - 60), (x + 10, y - 120)], 12, rgb("#8d8a90"))
    for i, x in enumerate((360, 700, 900, 1180)): tuft(s, x, 962, 74, i)
    stone(s, 500, 930, 60, 38, 4); stone(s, 1060, 936, 48, 30, 8)

def river_steps(s):
    # The bed of the stream seen from the bank: wide, flat, going away from the eye.
    s.group([curve([(20, 880), (120, 740), (420, 668), (780, 650), (1130, 668), (1420, 740), (1510, 880), (1300, 962), (770, 984), (230, 962)])], rgb("#6fa7a8"), drop=26, marks=[([curve([(330, 900), (520, 700), (800, 664), (1080, 700), (1180, 900), (770, 960)])], rgb("#558f95"))])
    y = 926
    for i in range(6):
        k = .84 ** i; w = 330 * k; x = 740 + i * 16
        c = tuple(int(a + (b - a) * i / 7) for a, b in zip((166, 172, 156), (84, 136, 142)))
        s.group([[(x - w, y), (x - w * .9, y - 40 * k), (x + w * .9, y - 40 * k), (x + w, y)]], c, w=6, drop=8); s.group([[(x - w, y), (x + w, y), (x + w, y + 20 * k), (x - w, y + 20 * k)]], tuple(int(v * .66) for v in c), w=6, drop=5)
        for a in (-.68, -.1, .5): s.group([oval(x + w * a, y - 13 * k, 46 * k, 10 * k)], MOSS, w=0, dark=0, light=0)
        y -= 58 * k
    for x, q, w in ((230, 820, 140), (1230, 790, 170), (380, 740, 100), (1090, 720, 110), (1300, 890, 130), (300, 910, 120), (760, 868, 200), (800, 760, 130)): s.line([(x - w / 2, q), (x, q - 7), (x + w / 2, q)], 8, rgb("#dff3ef"))
    stone(s, 90, 880, 86, 56, 2); stone(s, 1450, 880, 90, 58, 5); stone(s, 1330, 950, 60, 34, 7); stone(s, 210, 950, 66, 36, 9); stone(s, 250, 712, 54, 28, 3); stone(s, 1300, 716, 50, 26, 6)
    for i, x in enumerate((40, 160, 1390, 1490)): tuft(s, x, 862 if i in (0, 3) else 940, 90, i)

def qingdeng_choice(s):
    table(s, 290, 1270, 650, 950); lamp(s, 480, 632, 1.25); abacus(s, 800, 650, 1.1); pouch(s, 1090, 650, 1.0, rgb("#7d6a4e"))
    for x, y in ((980, 654), (1184, 650), (1210, 636)): coin(s, x, y)
    s.group([[(616, 612), (650, 596), (676, 650), (640, 666)]], rgb("#9a6b43"), w=7, drop=8)

def truth_choice(s):
    table(s, 290, 1270, 660, 950, rgb("#4b5a78")); lamp(s, 420, 640, 1.0)
    s.group([[(560, 610), (786, 590), (1010, 610), (1044, 664), (786, 650), (530, 664)]], rgb("#38506b")); s.group([[(580, 596), (786, 578), (992, 596), (1016, 646), (786, 632), (556, 646)]], PAPER, drop=12)
    s.line([(786, 580), (786, 606), (786, 632)], 6)
    for i in range(6): s.line([(600 + i * 28, 604 - i * 2), (596 + i * 28, 620 - i * 2), (592 + i * 28, 636 - i * 2)], 6, INK)
    # Where the pages were cut out.
    for i in range(3): s.group([[(800 + i * 15, 584 + i * 2), (812 + i * 15, 586 + i * 2), (816 + i * 15, 632 + i * 2), (802 + i * 15, 630 + i * 2)]], rgb("#c9b98e"), w=5, drop=3)
    for i in range(4): s.group([[(1080, 640 - i * 24), (1230, 636 - i * 24), (1236, 658 - i * 24), (1076, 662 - i * 24)]], (rgb("#38506b"), rgb("#7a4a40"), rgb("#4d6b58"), rgb("#38506b"))[i], w=6, drop=6)

def storm_shrine(s):
    pale = rgb("#dff1ff"); s.glow(770, 560, 420, rgb("#9fd0ff"), 130)
    # The bolt drawn down through the hole in the roof.
    bolt = [(900, 0), (812, 170), (866, 186), (760, 372), (806, 384), (744, 560), (772, 390), (724, 376), (810, 200), (756, 184), (850, 0)]
    s.group([bolt], pale, w=6, dark=0, light=0, drop=0)
    s.group([[(400, 520), (1140, 520), (1130, 930), (410, 930)]], rgb("#8d8271"), drop=40, marks=[([[(400, 860), (1140, 850), (1140, 930), (400, 930)]], rgb("#6f7a5c")), ([[(470, 560), (520, 566), (506, 640), (462, 628)]], rgb("#6e6456"))])
    for x in (430, 600, 940, 1106): s.group([tube([(x, 500), (x, 936)], [21, 23])], rgb("#7c3f36"), marks=[([[(x - 26, 700 + (x % 7) * 9), (x + 6, 706 + (x % 7) * 9), (x - 2, 760 + (x % 7) * 9), (x - 26, 750 + (x % 7) * 9)]], rgb("#a9927a"))])
    # The door stands open on the light inside.
    s.group([[(640, 600), (900, 600), (900, 930), (640, 930)]], pale, w=9, dark=0, light=0); s.glow(770, 760, 200, pale, 160)
    s.group([curve([(706, 930), (712, 790), (742, 744), (742, 700), (770, 676), (798, 700), (798, 744), (832, 790), (838, 930)])], rgb("#3d4a5c"), drop=10); s.group([tube([(820, 800), (872, 730), (886, 650)], [17, 13, 9])], rgb("#3d4a5c"), w=7); s.group([[(876, 660), (884, 540), (896, 540), (900, 660)]], rgb("#eef7ff"), w=5, dark=0)
    s.group([[(560, 590), (640, 610), (640, 936), (566, 960)]], rgb("#7a5538"), marks=[([[(566, 700), (640, 706), (640, 714), (566, 710)]], WOOD_D)])
    s.group([[(690, 534), (850, 534), (846, 592), (694, 592)]], WOOD_D); words(s, "雷", 770, 563, 46, rgb("#d9b96a"))
    # The roof, broken open to the right of the ridge.
    tile = rgb("#56636b")
    s.group([[(270, 520), (420, 404), (560, 330), (700, 316), (716, 352), (690, 392), (724, 440), (700, 520), (600, 528), (420, 536)]], tile, drop=36); s.group([[(850, 520), (836, 452), (870, 420), (850, 372), (890, 322), (1000, 334), (1130, 408), (1276, 520), (1120, 536)]], tile, drop=36)
    for x0, y0, x1, y1 in ((420, 412, 372, 528), (490, 372, 450, 530), (560, 340, 530, 526), (630, 328, 612, 522), (930, 334, 934, 526), (1000, 340, 1020, 528), (1070, 376, 1106, 530), (1140, 420, 1190, 526)): s.line([(x0, y0), (x1, y1)], 9, rgb("#3c474e"), taper=False)
    s.group([curve([(238, 500), (284, 526), (430, 540), (424, 556), (270, 548)])], rgb("#46525a")); s.group([curve([(1306, 500), (1262, 526), (1116, 540), (1122, 556), (1276, 548)])], rgb("#46525a"))
    for x, y, a in ((676, 356, 60), (708, 470, 80), (868, 396, -70), (858, 500, -40)): s.group([[(x, y), (x + a, y + 26), (x + a - 8, y + 42), (x - 6, y + 18)]], WOOD_D, w=6, drop=5)
    for i, (x, y) in enumerate(((330, 950), (480, 964), (980, 962), (1200, 948), (1080, 970))): stone(s, x, y - 14, 40 + i * 5, 22, i)
    for i, x in enumerate((250, 540, 1040, 1290)): tuft(s, x, 966, 74, i + 2, rgb("#5f7f5a"))
    r = random.Random(4)
    for _ in range(46): x, y = r.uniform(180, 1360), r.uniform(20, 880); s.line([(x, y), (x - 16, y + 54)], 4, rgb("#b9cfdf"))

def baicao_choice(s):
    # The board over the old hall taken down, and a hoe for each who is left: the old man's own the most worn.
    s.group([tube([(230, 130), (1320, 130)], [19, 19])], WOOD_D)
    for x in (440, 1100): s.line([(x, 136), (x - 4, 206)], 9, rgb("#8a6d3c"), taper=False)
    s.group([[(350, 200), (1190, 200), (1210, 410), (330, 410)]], rgb("#4b3a34"), drop=26, marks=[([[(362, 214), (1178, 214), (1192, 226), (350, 226)]], GOLD), ([[(340, 386), (1200, 386), (1206, 400), (334, 400)]], GOLD)])
    for c, x in zip("百草门", (520, 770, 1020)): words(s, c, x, 306, 150, rgb("#d9b96a"))
    s.line([(352, 330), (430, 344), (470, 330), (520, 352)], 6, rgb("#2d211f"))
    s.group([tube([(260, 620), (1290, 620)], [17, 17])], WOOD_D)
    for x in (290, 1260): s.group([tube([(x, 90), (x, 950)], [21, 21])], WOOD_D)
    for i in range(7):
        x = 380 + i * 128; old = i == 0; top = 470 if old else 520 + (i % 3) * 14; wood = rgb("#6d4a30") if old else (WOOD_L, WOOD)[i % 2]
        s.group([tube([(x + 22, top), (x, 720), (x - 18, 948)], [11, 10, 10])], wood, w=7)
        iron = rgb("#8d8a83") if old else rgb("#a9b4ba")
        s.group([curve([(x + 8, top + 6), (x + 44, top - 14), (x + 84, top + 10), (x + (86 if old else 104), top + (44 if old else 62)), (x + 62, top + 36), (x + 34, top + 22)])], iron, drop=8)
        s.line([(x + 2, 640), (x + 18, 648), (x + 6, 656)], 8, (RED, rgb("#5f86a8"), rgb("#d9b96a"), rgb("#7fa06a"), rgb("#b88ab0"), rgb("#c98a5c"), rgb("#6aa6a0"))[i], taper=False)
    basket(s, 1050, 950, .8); s.group([curve([(560, 950), (546, 890), (660, 890), (646, 950)])], rgb("#d8dccf")); s.group([oval(603, 890, 57, 15)], rgb("#6b4a35"), w=6, dark=0)
    for i, x in enumerate((594, 616)): s.line([(x, 868), (x + 10, 840), (x - 4, 812), (x + 8, 784)], 7, rgb("#eef2ea"))
    for i, x in enumerate((330, 760, 880, 1220)): herb(s, x, 956, .6, i + 2, (GRASS, rgb("#8fae5a"))[i % 2], (None, rgb("#e07a5a"))[i % 2])

def letter_given(s):
    table(s, 280, 1080, 660, 950, rgb("#7a3b3f"))
    s.group([[(600, 632), (640, 480), (850, 500), (828, 650)]], rgb("#ead9b0"), marks=[([[(668, 622), (692, 506), (752, 512), (732, 628)]], rgb("#f6ecd0"))]); t = Sheet(); words(t, "何三更亲启", 710, 520, 24, rgb("#40342e"), 1.0); s.im.alpha_composite(t.im.rotate(-8, center=(710, 566), resample=Image.BICUBIC)); s.group([oval(806, 520, 18, 18)], rgb("#b03a2e"), w=5, drop=4)
    # A cup gone cold beside it; the block and the fan are in his own hands.
    s.group([curve([(920, 596), (928, 650), (946, 664), (982, 664), (1000, 650), (1008, 596)])], rgb("#d8dccf"), marks=[([[(916, 616), (1012, 616), (1012, 626), (916, 626)]], rgb("#4f7fa0"))]); s.group([oval(964, 597, 44, 11)], rgb("#9a7448"), w=6, dark=0)
    lamp(s, 350, 640, .8)

def rushi_bench(s):
    # A bench set square across the landing, a cracked bowl on it and the toll on a rag.
    for i in range(5): s.group([[(120 + i * 30, 1000 - i * 52), (1400 - i * 30, 1000 - i * 52), (1386 - i * 30, 952 - i * 52), (134 + i * 30, 952 - i * 52)]], (WOOD, rgb("#8c6040"))[i % 2], w=6, drop=6)
    for x in (260, 1240): s.group([tube([(x, 860), (x, 420)], [20, 18])], WOOD_D); s.group([tube([(x - 26, 640), (x + 26, 628)], [12, 12])], rgb("#d3bd8d"), w=5, drop=5)
    for a, b in ((470, 430), (1030, 1070)): s.group([tube([(a + 22, 700), (b + 30, 868)], [17, 15])], WOOD_D)
    s.group([[(380, 650), (1120, 650), (1150, 700), (350, 700)]], WOOD_L, marks=[([[(420, 668), (900, 668), (900, 674), (420, 674)]], WOOD)])
    s.group([[(350, 700), (1150, 700), (1150, 728), (350, 728)]], WOOD)
    for a, b in ((470, 430), (1030, 1070)): s.group([tube([(a, 726), (b, 920)], [20, 18])], WOOD)
    s.group([curve([(820, 588), (832, 640), (858, 664), (930, 664), (956, 640), (968, 588)])], rgb("#cfd3c4"), marks=[([[(816, 604), (972, 604), (972, 614), (816, 614)]], rgb("#5b7f95"))])
    s.group([oval(894, 589, 74, 16)], rgb("#8d9185"), w=6, dark=0); s.line([(872, 604), (884, 628), (876, 650)], 6)
    for p in ((880, 586), (908, 590)): s.group([oval(*p, 14, 7)], rgb("#a9dbe6"), w=4, dark=0)
    s.group([tube([(590, 660), (590, 300)], [11, 9])], WOOD_D); s.group([[(598, 306), (780, 322), (772, 470), (690, 452), (598, 478)]], rgb("#e6d6b2")); words(s, "过河五块", 688, 345, 31, rgb("#40342e"), 1.0)

def camp_fire(s, x, y, k=1.0):
    s.glow(x, y - 105 * k, 150 * k, rgb("#ff9a45"), 150)
    for a, b in ((-70, 60), (70, -60)): s.group([tube([(x + a * k, y), (x + b * k, y - 26 * k)], [13 * k, 11 * k])], WOOD_D, w=7, drop=8)
    s.flame(x - 24 * k, y - 14 * k, 80 * k, 1); s.flame(x + 22 * k, y - 14 * k, 96 * k, 2)

def stay_fire(s):
    # The coffin roped to its barrow, a stick of incense at the head, and the son squatting by.
    wheel(s, 930, 830, 116)
    s.group([tube([(520, 742), (1290, 742), (1440, 660)], [15, 15, 11])], WOOD_L); s.group([tube([(560, 742), (540, 936)], [13, 12])], WOOD_L)
    s.group([[(500, 706), (560, 560), (1216, 540), (1284, 706)]], rgb("#5a3a34"), drop=40, marks=[([[(560, 560), (1216, 540), (1228, 572), (548, 594)]], rgb("#7d5244"))])
    s.group([[(520, 566), (566, 510), (1206, 490), (1250, 544)]], rgb("#6f463b"), marks=[([[(566, 510), (1206, 490), (1212, 502), (560, 522)]], rgb("#93604d"))])
    s.group([curve([(500, 706), (560, 560), (540, 556), (470, 640)])], rgb("#4a2f2c"), drop=10)
    for x in (690, 1080): s.group([tube([(x, 500), (x + 6, 600), (x + 26, 724)], [8, 8, 8])], rgb("#d3bd8d"), w=5, drop=6)
    s.group([tube([(560, 512), (556, 392)], [4, 3])], rgb("#a8503f"), w=4, drop=0); s.glow(556, 388, 34, rgb("#ff8a35"), 220)
    s.line([(556, 380), (540, 330), (566, 286), (546, 240)], 6, rgb("#dfe3e4"))
    hat_man(s, 250, 944, 1.0, rgb("#8d8f93")); camp_fire(s, 410, 948, .8)

def monkey(s, x, y, k, flip=1, tied=False):
    f = lambda p: (x + p[0] * k * flip, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]; fur, face = rgb("#8a6a4c"), rgb("#e2b493")
    s.group([tube(g((-60, -40), (-130, -30), (-160, -100), (-130, -150)), [14 * k, 12 * k, 10 * k, 8 * k])], fur, w=7)
    s.group([curve(g((-76, 0), (-84, -110), (-30, -190), (34, -186), (72, -100), (66, 0)))], fur, marks=[([oval(*f((10, -76)), 36 * k, 60 * k)], rgb("#c9a883"))])
    s.group([tube(g((-30, -14), (40, -50), (74, -6)), [26 * k, 22 * k, 16 * k])], fur, w=8, drop=10)
    if tied: s.group([tube(g((50, -40), (72, -14)), [24 * k, 22 * k])], rgb("#7f9a55"), w=6); s.line(g((40, -40), (78, -36)), 5, rgb("#5f7a3e")); s.line(g((50, -18), (90, -16)), 5, rgb("#5f7a3e"))
    for d in (-58, 58): s.group([oval(*f((d, -244)), 20 * k, 22 * k)], face, w=6, drop=6)
    s.group([oval(*f((0, -246)), 60 * k, 58 * k)], fur); s.group([curve(g((-40, -262), (-18, -284), (0, -270), (18, -284), (40, -262), (38, -222), (0, -196), (-38, -222)))], face, w=5, drop=6)
    for d in (-17, 17): s.group([oval(*f((d, -254)), 6 * k, 8 * k)], INK, w=0)
    s.line(g((-12, -216), (0, -218), (12, -216)), 5 * k); s.line(g((-28, -270), (-16, -276), (-8, -274)), 5 * k); s.line(g((8, -274), (16, -276), (28, -270)), 5 * k)

def herb(s, x, y, k=40, colour=GRASS, turn=0.0):
    # One plant laid flat to dry.
    d = (math.cos(turn), math.sin(turn)); s.line([(x - d[0] * k, y - d[1] * k), (x, y), (x + d[0] * k, y + d[1] * k)], 7, rgb("#5f7a3e"))
    for i in (-1, 0, 1):
        for q in (-1, 1): a, b = x + d[0] * i * k * .55, y + d[1] * i * k * .55; s.group([curve([(a, b), (a + 10 * q - 6, b + 14 * q), (a + 20 * q, b + 20 * q), (a + 14 * q + 4, b + 4 * q)])], colour, w=4, drop=4)

def stay_monkey(s):
    s.group([curve([(980, 950), (1010, 640), (1120, 520), (1300, 500), (1430, 610), (1470, 950)], n=8)], STONE, drop=44, marks=[([curve([(1010, 610), (1110, 510), (1300, 490), (1420, 590), (1300, 570), (1160, 580)])], MOSS)])
    monkey(s, 1230, 520, .82, -1, tied=True)
    s.group([curve([(130, 940), (160, 830), (300, 780), (700, 776), (820, 840), (840, 940)], n=8)], rgb("#a3a89f"), drop=40, marks=[([curve([(160, 838), (300, 786), (700, 782), (810, 840), (560, 856), (320, 852)])], rgb("#bfc4b8"))])
    for i, (a, b, c) in enumerate(((270, 826, .2), (370, 812, -.3), (470, 830, .1), (580, 814, .5), (690, 830, -.2))): herb(s, a, b, 40, (GRASS, rgb("#7fa86a"))[i % 2], c)
    monkey(s, 880, 944, 1.25, -1); s.line([(776, 800), (760, 760), (748, 730)], 7, rgb("#5f7a3e")); herb(s, 752, 736, 30, GRASS, 1.2)
    for i, x in enumerate((110, 930)): tuft(s, x, 950, 60, i)

def road_leopard(s):
    # The painted leopard lying along a bough, over the road.
    s.group([curve([(1150, 960), (1190, 600), (1170, 240), (1180, 40), (1390, 40), (1380, 260), (1400, 620), (1450, 960)], n=8)], rgb("#6f5644"), drop=46, marks=[([tube([(1230 + i * 52, 40), (1236 + i * 50, 500), (1226 + i * 60, 940)], [6, 6, 7])], rgb("#54402f")) for i in range(4)])
    s.group([tube([(1230, 620), (900, 640), (500, 610), (150, 560)], [52, 42, 32, 14])], rgb("#6f5644"), drop=24, marks=[([tube([(1200, 590), (900, 612), (520, 586), (180, 548)], [8, 7, 6, 4])], rgb("#8f735c"))])
    for x, y, a in ((190, 545, 1), (330, 602, -1), (1060, 668, -1)): s.group([curve([(x, y), (x - 60, y - 50 * a), (x - 130, y - 30 * a), (x - 70, y + 10 * a)])], rgb("#5f7f50"), w=6, drop=8); s.group([curve([(x, y), (x + 20, y - 70 * a), (x + 70, y - 90 * a), (x + 50, y - 20 * a)])], rgb("#6f8f4e"), w=6, drop=8)
    b = Image.open("assets/art/battle/chiban_bao.png").convert("RGBA").crop((0, 0, 768, 512)); b = b.crop(b.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox())
    k = 760 / b.width; b = b.resize((760, int(b.height * k)), Image.LANCZOS); s.im.alpha_composite(b, (330, 622 - b.height))

def stay_board(s):
    s.group([curve([(600, 960), (650, 800), (640, 420), (610, 60), (930, 60), (900, 420), (900, 800), (970, 960), (780, 930)], n=8)], rgb("#7b5a46"), drop=50, marks=[([tube([(690 + i * 62, 60), (700 + i * 50, 420), (690 + i * 60, 940)], [7, 6, 8])], rgb("#5f4336")) for i in range(4)])
    r = random.Random(9); rows = (("东坡有蛇", 380, 170, -5), ("没蛇是绳子", 800, 240, 6), ("绳子咬了我", 420, 370, 3), ("谁拿了我的锅", 790, 450, -4), ("", 520, 610, 2))
    for text, x, y, a in rows:
        t = Sheet(turn=a, at=(x + 170, y + 50)); w = 340
        t.group([[(x, y + 8), (x + w - 14, y), (x + w, y + 92), (x + 10, y + 100)]], rgb(("#c9a26c", "#b98d58")[len(text) % 2]) if text else rgb("#dcbc86"), drop=16, marks=[([[(x, y + 30 + k), (x + w, y + 24 + k), (x + w, y + 28 + k), (x, y + 34 + k)]], rgb("#a57c4a")) for k in (0, 38)])
        for q in (26, w - 26): t.group([oval(x + q, y + 24, 7, 7)], rgb("#5c6266"), w=4, drop=2)
        s.im.alpha_composite(t.im)
        if text:
            u = Sheet(); words_across(u, text, x + w / 2, y + 54, 46, rgb("#3a2c28")); s.im.alpha_composite(u.im.rotate(-a, center=(x + 170, y + 50), resample=Image.BICUBIC))
    s.line([(846, 640), (880, 700), (872, 770)], 5, rgb("#d3bd8d")); s.group([tube([(872, 770), (866, 826)], [10, 9])], rgb("#33302f"), w=5, drop=4)
    for i, x in enumerate((560, 1000, 1060)): tuft(s, x, 958, 70, i)

def words_across(s, text, x, y, size, colour):
    names = [n for n in os.listdir(FONT) if n.lower().endswith((".ttf", ".otf"))]; kai = [n for n in names if "kai" in n.lower() or "brush" in n.lower()] or names
    ImageDraw.Draw(s.im).text((x, y), text, font=ImageFont.truetype(FONT + kai[0], size), fill=colour + (255,), anchor="mm")

def stay_lamp(s):
    # The far slope with its one light, and the near fire that answers it.
    s.group([curve([(140, 880), (330, 520), (620, 330), (880, 400), (1180, 290), (1400, 520), (1440, 880), (800, 900)], n=10)], rgb("#3c5158"), w=0, dark=.1, light=.1)
    r = random.Random(3)
    for i in range(16):
        x = 220 + i * 74; y = 640 - 220 * math.sin((x - 150) / 1300 * math.pi) + r.uniform(0, 60)
        s.group([[(x - 26, y + 60), (x, y - 40), (x + 26, y + 60)]], rgb("#2f4249"), w=0, dark=0, light=0)
    s.glow(1010, 440, 170, rgb("#ffb65e"), 210); s.flame(1010, 462, 40, 3)
    s.group([curve([(80, 960), (200, 830), (560, 800), (900, 850), (1300, 820), (1470, 960)], n=8)], rgb("#54685a"), drop=30)
    camp_fire(s, 500, 900, 1.6)
    s.group([tube([(690, 900), (900, 884)], [26, 24])], WOOD, w=8); s.group([oval(690, 900, 16, 26)], rgb("#d8b27e"), w=6, drop=0)

def stay_bear(s):
    robe, fur = rgb("#e9e4d6"), rgb("#6d4c39")
    s.group([curve([(980, 950), (990, 760), (1060, 640), (1200, 600), (1340, 640), (1420, 780), (1440, 950)], n=8)], rgb("#4f6b46"), drop=40)
    for i in range(12): tuft(s, 1010 + i * 36, 700 + (i * 53) % 220, 80, i, rgb(("#5f7f50", "#486241")[i % 2]))
    for x in (1170, 1260): s.eye(x, 740, 20, rgb("#ffd27a"), a=0)
    for d in (-1, 1): s.group([curve([(560 + d * 50, 950), (560 + d * 40, 880), (560 + d * 120, 860), (560 + d * 170, 900), (560 + d * 164, 948)])], fur); s.group([oval(560 + d * 138, 918, 22, 24)], rgb("#c99d7c"), w=5, drop=4)
    for d in (-1, 1): s.group([oval(560 + d * 58, 440, 30, 34)], robe, drop=8)
    s.group([curve([(400, 940), (380, 760), (440, 600), (480, 470), (560, 410), (640, 470), (690, 600), (740, 770), (720, 940), (560, 920)], n=9)], robe, drop=46, marks=[([[(548, 400), (572, 400), (600, 940), (560, 940)]], rgb("#5f8a80")), ([curve([(384, 860), (560, 880), (738, 860), (726, 960), (390, 960)])], rgb("#cfc8b6"))])
    # The sleeves stand up, a paw out of each, tugging.
    for d in (-1, 1):
        s.group([curve([(560 + d * 100, 640), (560 + d * 190, 470), (560 + d * 210, 330), (560 + d * 110, 330), (560 + d * 60, 460), (560 + d * 60, 560)])], robe, marks=[([[(560 + d * 100, 320), (560 + d * 220, 320), (560 + d * 220, 366), (560 + d * 100, 366)]], rgb("#5f8a80"))])
        s.group([curve([(560 + d * 126, 338), (560 + d * 112, 270), (560 + d * 150, 240), (560 + d * 196, 268), (560 + d * 192, 338)])], fur, drop=10)
        for q in (-1, 0, 1): s.group([tube([(560 + d * 152 + q * 24, 262), (560 + d * 152 + q * 28, 232)], [6, 2])], rgb("#e4dac2"), w=4, drop=2)
    s.line([(500, 600), (540, 616), (580, 600)], 7, rgb("#b5ad99")); s.line([(480, 680), (550, 700), (630, 676)], 7, rgb("#b5ad99"))
    for i, x in enumerate((330, 830)): tuft(s, x, 954, 66, i)

def stay_notes(s):
    s.group([curve([(170, 950), (190, 560), (330, 300), (620, 210), (960, 230), (1240, 340), (1380, 620), (1390, 950)], n=8)], STONE, drop=56, marks=[([curve([(300, 330), (620, 200), (980, 220), (1230, 330), (960, 300), (640, 290)])], MOSS)])
    s.group([curve([(420, 950), (430, 640), (560, 480), (780, 440), (1010, 500), (1130, 660), (1140, 950)], n=8)], rgb("#3f4648"), dark=0, light=0)
    s.group([curve([(560, 940), (520, 830), (560, 740), (620, 710), (800, 710), (860, 740), (900, 830), (860, 940)], n=8)], rgb("#a5673f"), drop=40, marks=[([[(500, 800), (920, 800), (920, 820), (500, 820)]], rgb("#7f4a2e"))])
    s.group([oval(710, 706, 104, 24)], rgb("#4c2e22"), w=8, dark=0)
    for i, (x, a) in enumerate(((620, -16), (680, -5), (742, 8), (800, 19))): t = Sheet(turn=a, at=(x, 700)); t.group([[(x - 32, 560), (x + 30, 552), (x + 32, 706), (x - 30, 706)]], rgb(("#ead9b0", "#f3e8c8")[i % 2]), w=6, drop=10); s.im.alpha_composite(t.im); u = Sheet(); words(u, ("明年还", "借三朵", "不急", "欠两朵")[i], x, 588, 30, rgb("#40342e"), 1.05); s.im.alpha_composite(u.im.rotate(-a, center=(x, 700), resample=Image.BICUBIC))
    s.group([curve([(610, 716), (710, 740), (812, 716), (800, 744), (710, 760), (622, 744)])], rgb("#a5673f"), w=0, drop=4)
    for x, y in ((960, 900), (1020, 926), (1060, 890)):
        for i in range(5): a = i * math.tau / 5; s.group([oval(x + math.cos(a) * 17, y + math.sin(a) * 12, 13, 10)], rgb("#c9553a"), w=4, drop=4)
        s.group([oval(x, y, 7, 6)], rgb("#e8b04a"), w=3, drop=0)
    for i in range(12): s.line([(210 + i * 104, 130 + (i % 3) * 46), (196 + i * 104, 190 + (i % 3) * 46)], 6, rgb("#bfd6dc"))

def beasts():
    """The wolf from the rain is the painted one with half an ear gone; the boar in the field is its own first pose."""
    w = Image.open("assets/art/beasts_atlas_v1.png").convert("RGBA").crop((81, 15, 756, 458)); w.save(OUT + "road_wolf.png", optimize=True); gone = Image.new("L", w.size, 255); d = ImageDraw.Draw(gone)
    cut = [(112, 31), (118, 36), (123, 29), (128, 35), (137, 29)]
    d.polygon(cut + [(138, -2), (112, -2)], fill=0); w.putalpha(ImageChops.multiply(w.getchannel("A"), gone))
    ImageDraw.Draw(w).line(cut[:-1] + [(134, 31)], fill=INK + (255,), width=2); w.save(OUT + "road_torn_ear.png", optimize=True)
    y = Image.open("assets/art/battle/ye_zhu.png").convert("RGBA").crop((0, 0, 768, 512))
    y.crop(y.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox()).save(OUT + "road_field.png", optimize=True)

ALL = {k: v for k, v in list(globals().items()) if k.startswith(("stay_", "road_", "rushi_", "slope_", "river_")) and callable(v)}
ALL.update({f.__name__: f for f in (demon_scout, pursued_traveller, herb_shortage, qingdeng_choice, truth_choice, storm_shrine, baicao_choice, letter_given, azhi_token)})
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
