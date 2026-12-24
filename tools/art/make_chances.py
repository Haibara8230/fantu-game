"""Draws what stands in the scenes of the early chances and of the outlaws hunted down (assets/art/props/<event id>.png):
the vole by the milky drops, the palm in the rock, the map like earthworms, the bun on the cold stove, the lamp in the
alley. Same manner and helpers as make_props.py. Run from the project root: python tools/art/make_chances.py [id ...]"""
import math, random, sys
from PIL import Image
from make_beasts import Sheet, tube, curve, oval, rgb, INK
from make_props import OUT, WOOD, WOOD_D, WOOD_L, STONE, MOSS, GRASS, tuft, stone, hat_man, lamp, words
from make_home_props import sheet_of, brush, PAPER, PAPER_L, INKED

ROCK, ROCK_L, ROCK_D = rgb("#87908b"), rgb("#a9b1a8"), rgb("#4b5355")
MILK = rgb("#eef8f4")
WHITE = (255, 255, 255)

def drop_of(s, x, y, k):
    s.glow(x, y, 74 * k, rgb("#d8fff4"), 150)
    s.group([curve([(x, y - 34 * k), (x + 19 * k, y + 4 * k), (x, y + 24 * k), (x - 19 * k, y + 4 * k)])], MILK, w=6, dark=.12, drop=6)

def vole(s, x, y, k):
    f = lambda p: (x + p[0] * k, y + p[1] * k); g = lambda *ps: [f(p) for p in ps]; fur, belly, pink = rgb("#a9764a"), rgb("#ecd6b0"), rgb("#e9a894")
    s.group([tube(g((120, -30), (210, -16), (270, -60), (330, -44)), [12 * k, 9 * k, 7 * k, 4 * k])], pink, w=6)
    s.group([curve(g((-150, -8), (-176, -110), (-110, -210), (10, -240), (120, -190), (164, -90), (140, -8), (0, 6)))], fur, drop=round(34 * k), marks=[([oval(*f((-70, -50)), 92 * k, 78 * k)], belly)])
    for d in (-122, -30): s.group([oval(*f((d, 0)), 40 * k, 13 * k)], pink, w=6, drop=5)
    for a, b in ((-84, -262), (0, -258)): s.group([oval(*f((a, b)), 34 * k, 36 * k)], fur, w=8, drop=8); s.group([oval(*f((a, b + 4)), 18 * k, 21 * k)], pink, w=0, dark=.1, light=0)
    s.group([curve(g((-176, -166), (-150, -238), (-50, -262), (30, -214), (36, -140), (-40, -96), (-140, -108)))], fur, w=8, drop=14)
    s.group([curve(g((-182, -150), (-140, -176), (-104, -150), (-124, -116), (-164, -118)))], belly, w=0, dark=.05, light=0)
    s.group([oval(*f((-180, -160)), 13 * k, 11 * k)], pink, w=6, drop=3)
    s.group([oval(*f((-104, -192)), 12 * k, 15 * k)], INK, w=0); s.group([oval(*f((-108, -198)), 4 * k, 5 * k)], WHITE, w=0, dark=0, light=0)
    s.line(g((-160, -126), (-146, -118), (-128, -124)), 6 * k)
    for a, b in ((-60, -120), (-40, -100)): s.line(g((-140, -140), (-90, b - 10), (a + 10, b)), 3.5 * k)
    s.group([oval(*f((-134, -76)), 19 * k, 14 * k)], pink, w=6, drop=4); s.group([oval(*f((-84, -70)), 19 * k, 14 * k)], pink, w=6, drop=4)

def humble_spring(s):
    # The cleft in the cliff, the withered vine over it, what drips there, and who has been drinking it.
    s.group([curve([(170, 960), (200, 620), (330, 330), (560, 190), (900, 170), (1130, 290), (1240, 560), (1290, 960)], n=7)], ROCK, drop=60, marks=[
        ([curve([(300, 340), (560, 180), (900, 160), (1140, 290), (1000, 300), (820, 270), (600, 320), (440, 420)])], MOSS), ([[(1100, 380), (1250, 560), (1300, 960), (1130, 960), (1080, 640)]], rgb("#6b7472"))])
    s.group([curve([(420, 900), (440, 640), (560, 470), (760, 430), (930, 520), (980, 700), (960, 900), (700, 920)], n=9)], rgb("#2c3438"), w=9, dark=.1, light=0)
    s.glow(690, 690, 250, rgb("#a8efe0"), 90)
    for pts in (((330, 300), (480, 400), (600, 560), (560, 700)), ((760, 250), (720, 420), (780, 560), (740, 660)), ((1000, 290), (930, 460), (880, 560), (890, 650))):
        s.group([tube(list(pts), [17, 14, 11, 5])], rgb("#77593f"), w=8, drop=8)
    for a, b, c, d in ((480, 400, 420, 470), (600, 560, 660, 600), (780, 560, 830, 590)): s.group([tube([(a, b), (c, d)], [8, 3])], rgb("#77593f"), w=6, drop=4)
    for x, y, k in ((556, 730, 1.2), (664, 624, .85), (736, 696, 1.4), (836, 616, .8), (892, 686, 1.15)): drop_of(s, x, y, k)
    s.group([oval(700, 880, 170, 24)], rgb("#cdeee6"), w=7, dark=.08, drop=5); s.line([(610, 878), (680, 870), (760, 876)], 6, WHITE)
    vole(s, 1130, 950, .86)
    for i, x in enumerate((230, 330, 1400)): tuft(s, x, 962, 74, i)

def humble_echo(s):
    # The wall that breathes: a palm worn into it, lit while it lets a breath go.
    s.group([curve([(130, 960), (170, 520), (270, 220), (520, 110), (980, 90), (1260, 200), (1360, 500), (1400, 960)], n=6)], ROCK, drop=64, marks=[
        ([curve([(250, 230), (520, 100), (980, 80), (1270, 200), (1080, 210), (780, 170), (460, 230)])], MOSS)])
    for pts in ([(300, 420), (360, 540), (330, 700), (380, 860)], [(1180, 260), (1130, 380), (1190, 500)], [(1090, 720), (1160, 800), (1130, 920)], [(460, 260), (520, 330), (500, 400)]): s.line(pts, 8, ROCK_D)
    x, y = 760, 600
    s.glow(x, y, 350, rgb("#8fe9d2"), 150); s.glow(x, y, 240, rgb("#d6fff0"), 170)
    for i, k in enumerate((250, 330, 414)):
        for a in (-.62, math.pi - .62): s.line([(x + math.cos(a + j * .155) * k, y + math.sin(a + j * .155) * k * .92) for j in range(9)], 9 - i * 2, rgb(("#e4fff5", "#b9f3e2", "#8fd9c8")[i]))
    deep, lit = rgb("#3f6f68"), rgb("#d9fff0")
    hand = [curve([(x - 96, y - 30), (x + 88, y - 44), (x + 104, y + 70), (x + 54, y + 172), (x - 52, y + 172), (x - 104, y + 70)])]
    for a, b, c, d, w in ((-74, -30, -104, -196, 24), (-24, -40, -34, -244, 26), (30, -40, 38, -234, 26), (76, -36, 104, -180, 22), (84, 70, 190, -34, 27)): hand.append(tube([(x + a, y + b), (x + (a + c) / 2, y + (b + d) / 2), (x + c, y + d)], [w + 4, w + 1, w - 3]))
    s.group([[(p[0], p[1] - 9) for p in q] for q in hand], deep, w=12, dark=0, light=0, drop=0)
    s.group(hand, lit, w=0, dark=.12, light=0, drop=16)
    for pts in ([(-70, 30), (-10, 6), (70, 20)], [(-76, 66), (0, 60), (40, 100), (46, 150)], [(-40, 20), (-60, 90), (-30, 150)]): s.line([(x + a, y + b) for a, b in pts], 7, rgb("#7fbfae"))
    for i, a in enumerate((190, 330, 1180, 1330)): tuft(s, a, 962, 70, i + 3)

def humble_temper(s):
    # The road the blood took, drawn with a shaking hand on whatever was in the sleeve.
    s.group([curve([(180, 950), (230, 780), (420, 700), (1060, 690), (1280, 780), (1340, 950)], n=8)], ROCK, drop=46, marks=[([curve([(230, 780), (420, 690), (1060, 680), (1290, 780), (1000, 760), (700, 790), (420, 770)])], ROCK_L)])
    def body(t):
        c = rgb("#8f8069")
        t.line(oval(770, 250, 52, 60), 8, c, True, False)
        for d in (-1, 1): t.line([(770 + d * 24, 306), (770 + d * 110, 340), (770 + d * 150, 470), (770 + d * 176, 590)], 8, c); t.line([(770 + d * 84, 350), (770 + d * 74, 520), (770 + d * 84, 660), (770 + d * 74, 760)], 8, c)
        r = random.Random(8); red = rgb("#b5392e")
        for a, b, n in (((930, 560), (800, 400), 9), ((800, 400), (742, 520), 7), ((742, 520), (806, 610), 6), ((806, 610), (712, 740), 8)):
            t.line([(a[0] + (b[0] - a[0]) * i / n + (18 if i % 2 else -18) * (0 < i < n), a[1] + (b[1] - a[1]) * i / n + r.uniform(-10, 10)) for i in range(n + 1)], 11, red, taper=False)
        t.group([oval(930, 560, 17, 17)], red, w=0, dark=0, light=0); t.group([oval(712, 740, 13, 13)], red, w=0, dark=0, light=0)
        words(t, "绕这里", 1000, 420, 46, INKED); words(t, "疼", 610, 640, 58, INKED)
    sheet_of(s, 500, 150, 560, 650, 5, body)
    brush(s, 1060, 760, -.5)
    for x, y, k in ((440, 760, 1.0), (404, 800, .6), (486, 812, .7)): s.group([oval(x, y, 24 * k, 12 * k)], rgb("#a3322b"), w=5, dark=.1, drop=3)
    # The strip torn off a sleeve, no longer needed.
    s.group([tube([(230, 880), (300, 842), (360, 884), (430, 850), (490, 890)], [20, 24, 24, 23, 14])], rgb("#e6e0d2"), drop=12, marks=[([oval(356, 874, 40, 18)], rgb("#c2574c"))])
    for i, x in enumerate((170, 1330)): tuft(s, x, 960, 66, i + 1)

def bounty_found(s):
    # Sitting on the cold stove with half a bun, and the bill on the wall that makes them fat.
    s.group([tube([(210, 90), (220, 940)], [22, 24])], WOOD_D); s.group([tube([(1320, 90), (1312, 940)], [22, 24])], WOOD_D); s.group([tube([(150, 130), (1390, 100)], [20, 20])], WOOD_D)
    s.group([[(330, 600), (1120, 600), (1160, 950), (300, 950)]], rgb("#a7674d"), drop=50, marks=[([[(300, 690 + i * 86), (1170, 690 + i * 86), (1170, 698 + i * 86), (300, 698 + i * 86)]], rgb("#7f4a39")) for i in range(3)]
        + [([[(x + (i % 2) * 70, 612 + i * 86), (x + 8 + (i % 2) * 70, 612 + i * 86), (x + 8 + (i % 2) * 70, 690 + i * 86), (x + (i % 2) * 70, 690 + i * 86)]], rgb("#7f4a39")) for i in range(4) for x in range(340, 1150, 150)])
    s.group([[(290, 560), (1160, 556), (1180, 612), (276, 616)]], rgb("#c9b79a"), drop=14)
    s.group([curve([(420, 950), (416, 800), (500, 740), (590, 800), (590, 950)])], rgb("#2a2527"), w=9, dark=0, light=0); s.line([(440, 946), (500, 930), (570, 944)], 8, rgb("#6e6668"))
    s.group([curve([(380, 560), (396, 516), (560, 516), (580, 560)])], rgb("#3f4448"), drop=10); s.group([oval(478, 516, 104, 20)], rgb("#565d61"), w=7, dark=0)
    hat_man(s, 840, 566, 1.45, rgb("#59606e"), -1, False)
    # The bun, bitten.
    s.group([curve([(944, 440), (950, 396), (990, 374), (1036, 388), (1024, 410), (1046, 424), (1030, 446)])], rgb("#f3e8cf"), w=7, drop=10); s.line([(1034, 396), (1022, 412), (1040, 426)], 5, rgb("#b8a57f"))
    def bill(t):
        t.line(oval(1310, 366, 66, 58), 7, INKED, True, False)
        for d in (-26, 26): t.group([oval(1310 + d, 356, 6, 7)], INK, w=0)
        t.line([(1286, 392), (1310, 386), (1334, 392)], 6, INKED); t.line([(1230, 320), (1310, 262), (1390, 320)], 8, INKED)
        for i in range(2): t.line([(1250, 460 + i * 26), (1310, 458 + i * 26), (1374, 461 + i * 26)], 6, INKED)
    sheet_of(s, 1220, 220, 180, 300, 5, bill)

def bounty_twist(s):
    # The dead end, the lamp set down between, and the old prescription held out to it.
    for i in range(7):
        for j in range(8 + i % 2):
            x = 190 + j * 146 - (i % 2) * 73; y = 180 + i * 100
            s.group([[(max(x, 180), y), (min(x + 138, 1330), y), (min(x + 138, 1330), y + 92), (max(x, 180), y + 92)]], rgb(("#4d5766", "#566070", "#47515f")[(i * 3 + j * 5) % 3]), w=6, dark=.1, light=.08, drop=6)
    s.group([[(140, 120), (1370, 120), (1410, 190), (100, 190)]], rgb("#333b47"), drop=16)
    s.glow(480, 700, 300, rgb("#ffcf7a"), 150)
    hat_man(s, 960, 930, 1.75, rgb("#7a6a58"), 1, False)
    t = [(560, 560), (790, 600), (800, 836), (584, 800)]
    s.group([curve([(556, 548), (800, 590), (806, 632), (560, 590)])], PAPER, drop=8)
    s.group([[(566, 580), (796, 622), (790, 846), (690, 838), (574, 806)]], PAPER_L, drop=14, marks=[([[(574, 780), (790, 824), (790, 850), (570, 812)]], PAPER)])
    for i in range(6): s.line([(766 - i * 33, 650 - i * 6), (764 - i * 33, 700 - i * 6), (762 - i * 33, 790 - i * 6 - (i % 3) * 24)], 6, INKED)
    s.group([oval(800, 742, 26, 22)], rgb("#e0b48c"), w=7)
    lamp(s, 400, 940, 1.15)

ALL = {f.__name__: f for f in (humble_spring, humble_echo, humble_temper, bounty_found, bounty_twist)}
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        s = Sheet(); ALL[name](s)
        im = s.im.resize((768, 512), Image.LANCZOS)
        im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()); im.save(OUT + name + ".png", optimize=True); print(name, im.size)
