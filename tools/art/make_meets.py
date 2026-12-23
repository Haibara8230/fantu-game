"""Draws who and what is met on a walk through the wilds (assets/art/props/meet_<name>.png), to stand on the
route map beside its seal (expedition_view.gd; data/art.json meeting_art). Small on the map, so each is one plain
thing in bold shapes. The manner is that of make_props.py. Run from the project root:
python tools/art/make_meets.py [name ...]"""
import math, random, sys
from PIL import Image
from make_beasts import Sheet, tube, curve, oval, rgb, INK
from make_props import tuft, stone, hat_man, kid, basket, monkey, words, words_across, WOOD, WOOD_D, WOOD_L, STONE, MOSS, GRASS, OUT

PAPER, SKIN, ROPE, RED = rgb("#f3e8c8"), rgb("#f0c8a2"), rgb("#d9b36a"), rgb("#b8443a")

def bloom(s, x, y, k=1.0, colour="#d9583c"):
    s.line([(x, y), (x + 4, y - 60 * k)], 9 * k, rgb("#4f6b3a"), taper=False)
    for d in (-1, 1): s.group([curve([(x, y - 14 * k), (x + d * 34 * k, y - 44 * k), (x + d * 44 * k, y - 16 * k)])], GRASS, w=6, drop=6)
    for i in range(5): a = i * math.tau / 5 - .3; s.group([oval(x + 4 + math.cos(a) * 22 * k, y - 76 * k + math.sin(a) * 20 * k, 17 * k, 15 * k)], rgb(colour), w=6, drop=6)
    s.group([oval(x + 4, y - 76 * k, 10 * k, 9 * k)], rgb("#f0c25a"), w=5, drop=0)

def rock(s, x, y, w, h, top=MOSS):
    p = [(x - w / 2, y), (x - w * .47, y - h * .6), (x - w * .3, y - h * .94), (x + w * .1, y - h), (x + w * .38, y - h * .84), (x + w * .5, y - h * .4), (x + w * .5, y)]
    s.group([curve(p, n=7)], STONE, drop=34, marks=[([curve([(x - w * .5, y - h * .7), (x - w * .3, y - h * 1.04), (x + w * .12, y - h * 1.1), (x + w * .5, y - h * .8), (x + w * .2, y - h * .78), (x - w * .14, y - h * .72)])], top)] if top else [])

def sign(s, x, y, lines, w=300, size=74):
    s.group([[(x - 16, y), (x - 14, y - 420), (x + 14, y - 420), (x + 16, y)]], WOOD_D)
    s.group([[(x - w / 2, y - 430), (x + w / 2, y - 446), (x + w / 2 + 6, y - 250), (x - w / 2 + 4, y - 238)]], WOOD_L, drop=16)
    for i, line in enumerate(lines): words_across(s, line, x + 2, y - 342 + (i - (len(lines) - 1) / 2) * size * 1.05, size, rgb("#3a2a22"))

def egg(s, x, y, k, crack=False):
    s.group([curve([(x - 44 * k, y), (x - 34 * k, y - 66 * k), (x, y - 100 * k), (x + 34 * k, y - 66 * k), (x + 44 * k, y), (x, y + 26 * k)])], rgb("#e9dcc0"), drop=14, marks=[([oval(x + a * k, y - b * k, 7 * k, 6 * k)], rgb("#b48d63")) for a, b in ((-18, 30), (14, 52), (20, 8), (-6, 74))])
    if crack: s.line([(x - 34 * k, y - 40 * k), (x - 12 * k, y - 24 * k), (x + 4 * k, y - 48 * k), (x + 32 * k, y - 30 * k)], 8, INK, taper=False)

def bowl(s, x, y, seed=1):
    """A great nest of sticks; what lies in it is drawn between its two halves."""
    s.group([oval(x, y - 120, 330, 74)], rgb("#5a4230"), drop=0, dark=0)
    def front():
        s.group([curve([(x - 350, y - 120), (x - 300, y - 20), (x - 140, y + 26), (x + 150, y + 26), (x + 306, y - 20), (x + 350, y - 120), (x + 180, y - 66), (x, y - 52), (x - 180, y - 66)], n=8)], rgb("#a67c4c"), drop=34)
        r = random.Random(seed)
        for i in range(20):
            a = x + r.uniform(-300, 300); b = y - 40 + r.uniform(-34, 44); d = r.uniform(60, 110) * r.choice((-1, 1)); s.group([tube([(a - d, b - r.uniform(-20, 34)), (a, b), (a + d * .7, b - r.uniform(-14, 34))], [6, 8, 5])], rgb(r.choice(("#7a5636", "#c39a62", "#8f6840"))), w=5, drop=4)
    return front

def chick(s, x, y, k, open_=True):
    f = lambda p: (x + p[0] * k, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]; down = rgb("#c9b48c")
    s.group([curve(g((-60, 0), (-66, -90), (-20, -140), (40, -130), (70, -60), (60, 10)))], down); s.group([oval(*f((-4, -176)), 56 * k, 52 * k)], down)
    for i in (-1, 0, 1): s.line(g((-4 + i * 10, -222), (-6 + i * 24, -258)), 9 * k, rgb("#7d6646"))
    if open_: s.group([g((-40, -190), (-120, -226), (-70, -170))], rgb("#e8a53c"), w=7, drop=5); s.group([g((-40, -160), (-112, -138), (-66, -176))], rgb("#e8a53c"), w=7, drop=5); s.group([g((-46, -186), (-92, -192), (-86, -160), (-46, -164))], rgb("#b8443a"), w=0, dark=0, light=0)
    else: s.group([g((-46, -196), (-106, -176), (-46, -160))], rgb("#e8a53c"), w=7, drop=5)
    s.group([oval(*f((-12, -186)), 9 * k, 11 * k)], INK, w=0)

def fox(s, x, y, k, flip=1, sit=True):
    f = lambda p: (x + p[0] * k * flip, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]; fur, shade = rgb("#f4f1ea"), rgb("#d8d6dc")
    s.group([curve(g((60, -20), (150, -60), (210, -190), (170, -300), (120, -260), (110, -150), (50, -90)))], fur, marks=[([curve(g((150, -200), (220, -240), (170, -320), (110, -270)))], rgb("#c9d9e2"))])
    s.group([curve(g((-70, 0), (-66, -150), (-30, -240), (30, -230), (90, -110), (92, 0)))], fur, marks=[([curve(g((-60, -10), (-50, -150), (-20, -170), (0, -80), (-10, 0)))], (255, 255, 255))])
    for d in (-46, 6): s.group([tube(g((d, -90), (d - 6, -8)), [18 * k, 17 * k])], fur, w=8, drop=8)
    s.group([curve(g((-72, -330), (-86, -420), (-20, -372)))], fur, marks=[([g((-70, -350), (-76, -396), (-44, -366))], rgb("#e3a7a0"))]); s.group([curve(g((20, -372), (64, -430), (62, -330)))], fur, marks=[([g((34, -366), (56, -402), (54, -346))], rgb("#e3a7a0"))])
    s.group([curve(g((-150, -262), (-84, -334), (-10, -376), (56, -340), (60, -262), (0, -214), (-90, -230)))], fur, marks=[([curve(g((-100, -240), (0, -262), (60, -230), (0, -200)))], shade)])
    s.group([oval(*f((-148, -262)), 13 * k, 11 * k)], INK, w=0)
    s.line(g((-70, -296), (-52, -304), (-34, -292)), 9 * k); s.line(g((-120, -238), (-90, -236), (-70, -248)), 7 * k)

def pine(s, x0, y0, x1, y1, seed=1):
    """A bough reaching across, with its flat green pads."""
    r = random.Random(seed)
    s.group([tube([(x0, y0), ((x0 + x1) / 2, (y0 + y1) / 2 - 30), (x1, y1)], [40, 28, 12])], rgb("#6f5644"), marks=[([tube([(x0, y0 - 10), ((x0 + x1) / 2, (y0 + y1) / 2 - 42), (x1, y1 - 4)], [7, 6, 3])], rgb("#8f735c"))])
    for i in range(3):
        t = .3 + i * .3; x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - 78 - (i % 2) * 26
        s.group([curve([(x - 150, y + 34), (x - 96, y - 18), (x, y - 44), (x + 100, y - 14), (x + 148, y + 36), (x, y + 48)])], rgb(("#5f7f50", "#4f7048")[i % 2]), drop=20, marks=[([curve([(x - 120, y + 6), (x, y - 40), (x + 110, y + 2), (x, y - 8)])], rgb("#86a566"))])

def robed(s, x, y, k, flip, coat, trim):
    """A swordsman from the back, arms folded, the sword across his shoulders."""
    f = lambda p: (x + p[0] * k * flip, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]
    s.group([curve(g((-104, 0), (-96, -210), (-84, -380), (0, -416), (84, -380), (92, -210), (112, 0), (0, 14)))], coat, drop=34, marks=[([g((-120, -232), (120, -232), (120, -200), (-120, -200))], trim)])
    s.group([curve(g((60, -380), (128, -330), (134, -250), (60, -238), (40, -300)))], coat, drop=16)
    s.group([tube(g((110, -470), (-90, -170)), [15 * k, 15 * k])], rgb("#4f4a56"), w=8); s.group([tube(g((112, -474), (154, -536)), [12 * k, 11 * k])], ROPE, w=8)
    s.group([curve(g((-62, -420), (-66, -500), (0, -548), (66, -500), (62, -420), (0, -396)))], rgb("#33292b")); s.group([oval(*f((0, -562)), 32 * k, 28 * k)], rgb("#33292b")); s.line(g((-26, -544), (0, -536), (26, -544)), 10 * k, trim)

# --- 落霞谷 ------------------------------------------------------------------------------------------
def picker(s):
    rock(s, 1010, 950, 420, 430)
    hat_man(s, 800, 950, 1.55, rgb("#7d8f5a"), -1)
    s.group([tube([(700, 930), (520, 900), (430, 924)], [44, 40, 34])], rgb("#c9b48c")); s.group([oval(486, 902, 58, 46)], PAPER, w=8); s.line([(446, 880), (520, 924)], 8, rgb("#b8443a")); s.group([oval(400, 916, 34, 48)], SKIN, w=8)
    basket(s, 270, 950, 1.0)
def picker_girl(s):
    hat_man(s, 960, 950, 1.75, rgb("#7d8f5a"), 1)
    kid(s, 560, 950, 1.35, rgb("#c4735f"), "buns", ((112, -230), (128, -262)), 2, "flat")
    s.group([curve([(446, 578), (560, 560), (674, 578), (670, 540), (560, 520), (450, 540)])], PAPER, w=8, drop=8); s.group([curve([(664, 556), (740, 590), (760, 650), (720, 640), (690, 590)])], PAPER, w=7, drop=8)
def picker_up(s):
    hat_man(s, 640, 950, 1.9, rgb("#7d8f5a"), 1); basket(s, 980, 950, 1.35)
    for i in range(4): bloom(s, 900 + i * 52, 690 - (i % 2) * 22, 1.1)
def crutch(s):
    rock(s, 860, 950, 560, 420)
    s.group([tube([(520, 950), (640, 420)], [17, 15])], WOOD_L); s.group([tube([(560, 380), (740, 428)], [30, 30])], PAPER, drop=12); s.line([(620, 376), (606, 418)], 7, rgb("#b5a57e")); s.line([(680, 392), (666, 434)], 7, rgb("#b5a57e"))
    for i in range(3): s.group([oval(440 - i * 120, 930 - (i % 2) * 24, 40, 17, -8)], rgb("#6e5a46"), w=0, dark=0, light=0)
def garden(s, tied=False):
    for i in range(6):
        if tied and i > 2 or not tied and i in (1, 2, 4): continue
        stone(s, 380 + i * 160, 928, 92, 62, i)
    if tied:
        for i in range(3): stone(s, 380 + i * 160, 838, 88, 54, i + 9)
    for i in range(3 if tied else 9): tuft(s, 420 + i * (110 if not tied else 60), 876 if not tied else 800, 150 if not tied else 60, i, rgb(("#8a9a5a", "#6f8f4e")[i % 2]))
    for i in range(3): x = 860 + i * 150 if tied else 560 + i * 230; bloom(s, x, 900, 2.0 if tied else 1.7); tied and s.group([tube([(x - 24, 852), (x + 4, 864), (x + 32, 850)], [9, 10, 9])], ROPE, w=6, drop=4)
def garden_tied(s): garden(s, True)
def garden_burnt(s):
    s.group([curve([(260, 950), (300, 840), (560, 800), (900, 806), (1220, 850), (1260, 950)], n=8)], rgb("#4a4244"), drop=30)
    for i in range(9): s.line([(330 + i * 100, 880 + (i % 2) * 30), (344 + i * 100, 820 + (i % 3) * 14)], 11, rgb("#2e2a2e"))
    for x in (420, 1080): s.line([(x, 780), (x - 26, 700), (x + 18, 640), (x - 10, 570)], 11, rgb("#b9b3b0"))
    sign(s, 760, 880, ["谁烧的", "？"], 330, 92)
def wall(s, second=False):
    s.group([[(420, 950), (400, 420), (520, 190), (820, 120), (1090, 210), (1150, 520), (1120, 950)]], STONE, drop=50, marks=[([[(400, 260), (560, 150), (840, 90), (1130, 190), (1000, 240), (700, 220), (540, 300)]], MOSS)])
    s.group([[(520, 800), (560, 770), (1050, 330), (1030, 360), (600, 780)]], rgb("#3f4648"), w=7, dark=0, light=0)
    if second:
        for a, b, c, d in ((880, 790, 940, 740), (966, 748, 1010, 690), (1000, 660, 1050, 640)): s.line([(a, b), (c, d)], 17, rgb("#3f4648"))
    for i, x in enumerate((420, 1120)): tuft(s, x, 956, 90, i)
def wall_second(s): wall(s, True)
def trader(s):
    for i, (y, h, c) in enumerate(((950, 210, "#8f6440"), (740, 170, "#a5764a"), (570, 130, "#8f6440"))): s.group([[(830, y - h), (1160, y - h), (1160, y), (830, y)]], rgb(c), drop=18, marks=[([[(830, y - h + 26), (1160, y - h + 26), (1160, y - h + 40), (830, y - h + 40)]], WOOD_D)]); s.group([oval(995, y - h / 2 + 12, 20, 20)], ROPE, w=7, drop=5)
    s.group([curve([(860, 440), (880, 380), (980, 360), (1090, 384), (1120, 440)])], rgb("#5f7f83")); hat_man(s, 560, 950, 1.9, rgb("#8a5f7a"), -1)
def nest(s):
    f = bowl(s, 768, 900); egg(s, 610, 760, 1.6); egg(s, 920, 764, 1.6); egg(s, 768, 780, 1.8, True); f()
def nest_empty(s):
    bowl(s, 768, 900)(); s.group([[(690, 780), (720, 730), (760, 760), (800, 724), (830, 780), (760, 800)]], rgb("#e9dcc0"), w=8, drop=8)
    for i in range(3): s.line([(1130 + i * 46, 700), (1090 + i * 46, 830)], 13, rgb("#4a4244"))
def nest_chicks(s):
    f = bowl(s, 768, 900); chick(s, 600, 800, 1.35, False); chick(s, 960, 800, 1.35, False); chick(s, 780, 850, 1.45); f()
def pot(s):
    for x in (540, 996): stone(s, x, 880, 96, 74, x)
    s.flame(690, 950, 120, 3); s.flame(850, 950, 120, 5)
    s.group([curve([(500, 610), (510, 760), (600, 850), (930, 850), (1026, 760), (1036, 610)], n=9)], rgb("#565d62"), drop=46); s.group([oval(768, 610, 280, 60)], rgb("#737b80"), drop=10); s.group([oval(768, 610, 236, 42)], rgb("#c98f4c"), w=7, dark=0, light=0)
    for x, c in ((660, "#7f9a4e"), (780, "#d9b48a"), (880, "#7f9a4e")): s.group([oval(x, 608, 34, 15)], rgb(c), w=5, drop=4)
    s.group([tube([(880, 596), (1000, 480), (1130, 420)], [13, 13, 15])], WOOD_L)
    for x in (620, 760, 900): s.line([(x, 520), (x - 34, 440), (x + 22, 370), (x - 12, 290)], 14, rgb("#eef2ec"))
def two_backs(s):
    stone(s, 768, 890, 150, 90, 5); robed(s, 500, 950, 1.35, -1, rgb("#5f86a0"), PAPER); robed(s, 1040, 950, 1.35, 1, rgb("#c08a4a"), PAPER)
def shoes(s):
    rock(s, 768, 950, 860, 300, None)
    for d in (-1, 1): s.group([curve([(768 + d * 120 - 86, 690), (768 + d * 120 - 90, 560), (768 + d * 120, 470), (768 + d * 120 + 90, 560), (768 + d * 120 + 86, 690), (768 + d * 120, 726)])], rgb("#4a5f78"), drop=24); s.group([oval(768 + d * 120, 624, 58, 66)], rgb("#e7dcc4"), w=8, dark=.2)
    s.group([[(840, 600), (900, 380), (1010, 410), (950, 640)]], PAPER, drop=12); t = Sheet(); words(t, "水不深", 926, 444, 58, rgb("#40342e")); s.im.alpha_composite(t.im.rotate(-14, center=(926, 500), resample=Image.BICUBIC))
    for y in (890, 930): s.line([(230, y), (420, y - 10), (600, y + 4)], 9, rgb("#9fd6e0")); s.line([(960, y + 6), (1140, y - 8), (1320, y + 4)], 9, rgb("#9fd6e0"))

# --- 松风岭 ------------------------------------------------------------------------------------------
def boy(s):
    kid(s, 560, 950, 1.6, rgb("#8f8a9a"), "tuft", ((112, -230), (128, -262)), 1, "flat")
    s.group([curve([(800, 950), (820, 880), (1280, 870), (1320, 950)])], STONE)
    for i in range(4): tuft(s, 880 + i * 120, 884, 90, i)
def boy_bundle(s):
    kid(s, 660, 950, 1.75, rgb("#8f8a9a"), "tuft", ((112, -230), (128, -262)), 1, "shout")
    for i in range(5): tuft(s, 870 + i * 26, 520, 170, i, n=4)
    s.group([curve([(850, 470), (990, 470), (970, 620), (870, 620)])], GRASS); s.group([[(846, 520), (996, 520), (992, 556), (850, 556)]], RED, w=8, drop=6)
def boy_two(s):
    kid(s, 980, 950, 1.75, rgb("#6f7a8c"), "bun", ((112, -230), (128, -262)), 1, "flat"); kid(s, 540, 950, 1.35, rgb("#8f8a9a"), "tuft", ((112, -230), (128, -262)), 2, "flat")
def monkeys(s, board=False):
    for i, x in enumerate((420, 1120)): monkey(s, x, 860, 1.5, 1 if i else -1)
    monkey(s, 768, 800, 1.7)
    rock(s, 768, 960, 940, 250, None)
    if board:
        s.group([[(560, 700), (980, 686), (986, 900), (566, 910)]], WOOD_L, drop=14); s.line(oval(660, 800, 46, 46), 11, INK, True, False)
        s.line([(740, 760), (800, 840)], 11, INK); s.line([(800, 760), (740, 840)], 11, INK); s.line(oval(890, 800, 50, 54), 9, INK, True, False)
        for d in (-18, 18): s.group([oval(890 + d, 790, 6, 8)], INK, w=0)
        s.line([(872, 826), (890, 816), (908, 826)], 8, INK)
    else:
        s.group([curve([(500, 800), (520, 740), (600, 730), (650, 780), (640, 810)])], rgb("#4a5f78"), w=8, drop=8); s.group([[(720, 800), (740, 700), (840, 710), (830, 806)]], PAPER, w=7, drop=8)
        s.group([curve([(910, 800), (920, 730), (980, 700), (1040, 740), (1030, 800)])], rgb("#c9a24a"), w=8, drop=8); s.group([oval(974, 764, 34, 28)], rgb("#a9d6d2"), w=5, drop=0)
def monkeys_board(s): monkeys(s, True)
def monkeys_wary(s):
    for i, x in enumerate((420, 1120)): monkey(s, x, 860, 1.5, 1 if i else -1)
    monkey(s, 768, 800, 1.7); rock(s, 768, 960, 940, 250, None)
    s.group([[(690, 756), (850, 748), (852, 800), (692, 806)]], rgb("#a5673f"), w=8, drop=8)
def sleeper(s, gone=False):
    pine(s, 1360, 560, 180, 470, 2)
    if not gone:
        s.group([tube([(1100, 460), (840, 430), (560, 440)], [66, 74, 48])], rgb("#5f8a80")); s.group([tube([(600, 440), (470, 470), (420, 560)], [44, 34, 28])], rgb("#d8d2c0")); s.group([oval(412, 590, 30, 40)], SKIN, w=8)
        s.group([oval(1150, 420, 66, 62)], SKIN); s.group([curve([(1010, 420), (1120, 300), (1200, 296), (1290, 420), (1150, 450)])], ROPE, marks=[([curve([(1080, 400), (1130, 316), (1190, 310), (1160, 400)])], rgb("#ecd08c"))]); x = 412
    else:
        s.group([curve([(720, 470), (830, 330), (920, 326), (1030, 470), (880, 510)])], ROPE, marks=[([curve([(800, 440), (850, 346), (910, 340), (880, 440)])], rgb("#ecd08c"))]); x = 520
    s.line([(x, 560), (x + 8, 620)], 8, RED, taper=False)
    s.group([[(x - 12, 620), (x + 26, 620), (x + 24, 700), (x - 8, 700)]], rgb("#4a3a44")); s.group([[(x - 44, 700), (x + 60, 696), (x + 60, 720), (x - 44, 724)]], ROPE, w=8); s.group([[(x - 12, 724), (x + 28, 724), (x + 24, 920), (x + 8, 960), (x - 8, 920)]], rgb("#c3cfd4"), marks=[([[(x + 8, 720), (x + 30, 720), (x + 26, 960), (x + 8, 960)]], rgb("#97a6b0"))])
def sleeper_hat(s): sleeper(s, True)
def chess(s):
    s.group([[(330, 700), (560, 560), (1210, 580), (1110, 750)]], rgb("#aab0a6"), drop=10, marks=[([tube([(330 + (1110 - 330) * t, 700 + 50 * t), (560 + 650 * t, 560 + 20 * t)], [4, 4])], rgb("#5a615e")) for t in (.2, .4, .6, .8)] + [([tube([(330 + 230 * t, 700 - 140 * t), (1110 + 100 * t, 750 - 170 * t)], [4, 4])], rgb("#5a615e")) for t in (.25, .5, .75)])
    s.group([[(330, 700), (1110, 750), (1090, 950), (380, 950)]], STONE, drop=30); s.group([[(1110, 750), (1210, 580), (1190, 860), (1090, 950)]], rgb("#747b77"), drop=30)
    for x, y in ((560, 690), (700, 640), (860, 700), (900, 610)): s.group([curve([(x - 40, y), (x - 24, y - 64), (x, y - 84), (x + 24, y - 64), (x + 40, y), (x, y + 12)])], rgb("#8a5a3a"), w=8, drop=10); s.line([(x - 26, y - 26), (x, y - 14), (x + 26, y - 26)], 6); s.line([(x - 20, y - 50), (x, y - 40), (x + 20, y - 50)], 6)
    for x, y in ((640, 730), (780, 690), (1010, 660), (760, 600)): s.group([oval(x, y - 12, 42, 27)], rgb("#eef0ea"), w=8, drop=10)
def pit(s, who=True):
    s.group([oval(768, 840, 470, 130)], rgb("#8a7453"), drop=0); s.group([oval(768, 846, 400, 98)], rgb("#3a2f2c"), w=8, dark=0, light=0)
    if who: fox(s, 790, 890, 1.25)
    else:
        for a, b, c, d in ((600, 850, 720, 800), (740, 860, 860, 850), (880, 810, 960, 870)): s.group([tube([(a, b), (c, d)], [15, 13])], WOOD, w=7, drop=5)
        for i in range(4): x = 1010 + i * 80; s.group([oval(x, 756 + i * 14, 22, 18)], rgb("#55463a"), w=0, dark=0, light=0)
    s.group([curve([(300, 850), (420, 930), (768, 964), (1110, 930), (1236, 850), (1100, 990), (768, 1010), (430, 990)], n=8)], rgb("#a08a63"), w=8, drop=10)
    for i, x in enumerate((330, 470, 1090, 1220)): tuft(s, x, 930 + (i in (1, 2)) * 40, 110, i)
def pit_empty(s): pit(s, False)
def foxes(s):
    fox(s, 980, 940, 1.8); fox(s, 620, 950, 1.0); fox(s, 330, 950, .86)
def bell(s, tongue=False):
    pine(s, 1300, 220, 260, 250, 4)
    s.line([(768, 270), (768, 380)], 13, rgb("#cdb58a"), taper=False)
    if tongue: s.group([tube([(768, 700), (780, 860)], [18, 22])], WOOD); s.group([curve([(740, 770), (820, 766), (822, 806), (742, 812)])], RED, w=7, drop=5); s.line([(816, 790), (880, 830), (860, 900)], 9, RED)
    s.group([curve([(640, 460), (676, 400), (768, 380), (860, 400), (896, 460), (920, 600), (950, 740), (586, 740), (616, 600)], n=9)], rgb("#a88446"), drop=46, marks=[([[(560, y), (980, y), (980, y + 14), (560, y + 14)]], rgb("#7b5c2c")) for y in (490, 680)] + [([oval(660 + i * 72, 590, 14, 14)], rgb("#d9bb74")) for i in range(4)])
    s.group([oval(768, 740, 184, 28)], rgb("#5a431f"), w=8, dark=0)
    if tongue: s.group([tube([(768, 740), (778, 870)], [16, 22])], WOOD); s.group([curve([(738, 800), (816, 796), (818, 836), (740, 842)])], RED, w=7, drop=5)
def bell_tongue(s): bell(s, True)

ALL = {f.__name__: f for f in (picker, picker_girl, picker_up, crutch, garden, garden_tied, garden_burnt, wall, wall_second, trader, nest, nest_empty, nest_chicks, pot, two_backs, shoes, boy, boy_bundle, boy_two, monkeys, monkeys_board, monkeys_wary, sleeper, sleeper_hat, chess, pit, pit_empty, foxes, bell, bell_tongue)}
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        s = Sheet(); ALL[name](s)
        im = s.im.crop(s.im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox())
        k = 300 / max(im.height, im.width * .8); im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
        im.save(OUT + "meet_" + name + ".png", optimize=True); print(name, im.size)
