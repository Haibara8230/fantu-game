"""Draws the beasts met past 筑基 that stood in borrowed pictures: 鲨妖, 瘴泽毒蟾, 铁甲礁蟹. Same sheets and hand as
make_beasts.py (four poses, facing left). Run from the project root: python tools/art/make_sea.py [id ...]"""
import math, random, sys
from PIL import Image
from make_beasts import OUT, Sheet, curve, tube, oval, rgb

# --- 铁甲礁蟹 -------------------------------------------------------------------------------------------------
def crab(pose):
    s = {"idle": Sheet(0, 1, (0, 32)), "attack": Sheet(-3, .92, (70, 10)), "hit": Sheet(6, .97, (20, 4)), "guard": Sheet(0, (1.02, .9), (0, 34))}[pose]
    shell, under, limb, dark, pale = rgb("#51707a"), rgb("#d8c39c"), rgb("#6d8b8e"), rgb("#3b545e"), rgb("#c9d3c4")
    tuck = 60 if pose == "guard" else 0
    def leg(side, i):
        x = 768 + side * (220 + i * 34); knee = (768 + side * (420 + i * 66 - tuck), 560 + i * 44); foot = (768 + side * (470 + i * 88 - tuck * 1.6), 900 + (i % 2) * 22)
        s.group([tube([(x, 700 + i * 14), knee], [30, 25])], limb, w=8); s.group([tube([knee, ((knee[0] + foot[0]) / 2 + side * 22, (knee[1] + foot[1]) / 2), foot], [25, 18, 4])], limb, w=8)
        s.group([oval(knee[0], knee[1], 25, 21)], dark, w=6)
    for side in (1, -1):
        for i in (2, 1, 0): leg(side, i)
    # The shell: a rock with things living on it.
    dome = [(330, 660), (360, 520), (480, 400), (640, 350), (768, 366), (900, 340), (1070, 400), (1180, 530), (1206, 660), (1080, 770), (768, 806), (450, 770)]
    s.group([curve(dome)], shell, drop=54, marks=[
        ([curve([(420, 560), (520, 450), (640, 430), (600, 540), (480, 620)])], rgb("#64858d")), ([curve([(860, 420), (1010, 440), (1090, 540), (960, 560), (850, 500)])], rgb("#64858d")),
        ([curve([(680, 440), (768, 420), (850, 450), (830, 570), (768, 600), (700, 570)])], rgb("#5d7c85"))])
    for line in ([(660, 372), (640, 480), (690, 610)], [(890, 366), (900, 480), (850, 610)], [(400, 620), (560, 660), (768, 672), (980, 660), (1150, 620)]): s.line(line, 8)
    r = random.Random(3)
    for x, y, k in ((520, 400, 34), (580, 372, 24), (1010, 384, 36), (1070, 430, 24), (950, 356, 20)):
        s.group([[(x - k, y + 14), (x - k * .45, y - k), (x + k * .45, y - k), (x + k, y + 14)]], pale, w=6, drop=10); s.group([oval(x, y - k, k * .42, k * .2)], dark, w=4, dark=0, light=0)
    for i in range(6):
        x = 700 + i * 24; s.group([tube([(x, 366), (x - 8 + r.uniform(-14, 14), 320), (x + r.uniform(-24, 24), 270 + r.uniform(0, 26))], [9, 9, 3])], rgb("#5f8f62"), w=5, drop=6)
    s.group([curve([(540, 716), (768, 690), (1000, 716), (960, 800), (768, 830), (570, 800)])], under, drop=26)
    # Face.
    for side in (-1, 1):
        x = 768 + side * 92; up = 20 if pose == "guard" else 74
        s.group([tube([(x, 712), (x + side * 10, 706 - up)], [15, 13])], limb, w=6, drop=8)
        if pose == "hit": s.group([oval(x + side * 10, 694 - up, 30, 28)], dark, w=7); s.line([(x + side * 10 - 18, 694 - up), (x + side * 10, 702 - up), (x + side * 10 + 18, 692 - up)], 7, pale)
        else: s.eye(x + side * 10, 694 - up, 30, rgb("#f2b84a"), a=side * 14)
    s.line([(700, 760), (740, 774), (768, 766), (800, 774), (836, 760)], 9)
    for x in (728, 768, 808): s.line([(x, 766), (x - 4, 800)], 7, rgb("#9b8258"))
    # The claws, the left one far bigger.
    def claw(root, elbow, at, size, turn, gape):
        s.group([tube([root, elbow], [38, 34])], limb, w=9); s.group([tube([elbow, at], [36, 40])], limb, w=9); s.group([oval(elbow[0], elbow[1], 36, 30)], dark, w=7)
        def put(points, a=turn):
            c, d = math.cos(math.radians(a)), math.sin(math.radians(a)); return [(at[0] + (x * c - y * d) * size, at[1] + (x * d + y * c) * size) for x, y in points]
        s.group([curve(put([(-20, -20), (-90, -80 - gape * .4), (-210, -96 - gape), (-318, -30 - gape), (-220, -30 - gape), (-130, 0)]))], limb, drop=20)
        s.group([curve(put([(30, -70), (60, 20), (10, 96), (-110, 104 + gape * .3), (-220, 76 + gape * .6), (-306, 4 + gape * .5), (-200, 20 + gape * .4), (-110, 0), (-60, -76)]))], limb, drop=30, marks=[([oval(*put([(-20, 40)])[0], 62 * size, 34 * size, turn)], rgb("#809f9f"))])
        for i in range(3): s.group([put([(-150 - i * 44, 14 + gape * .4 + i * 2), (-164 - i * 44, -14 + gape * .4), (-180 - i * 44, 14 + gape * .45)])], pale, w=5, dark=.1, light=0)
    if pose == "attack": claw((1010, 720), (1190, 560), (1230, 400), .72, 70, 30); claw((520, 720), (380, 560), (330, 560), 1.16, -6, 74)
    elif pose == "hit": claw((1010, 720), (1200, 700), (1290, 620), .7, 110, 50); claw((520, 720), (360, 640), (330, 520), 1.05, 40, 60)
    elif pose == "guard": claw((1010, 730), (1120, 800), (1010, 800), .8, 4, 4); claw((520, 730), (430, 820), (760, 800), 1.06, 6, 2)
    else: claw((1010, 720), (1180, 740), (1190, 630), .72, 60, 26); claw((520, 720), (390, 700), (400, 640), 1.08, 14, 34)
    return s.im

# --- 瘴泽毒蟾 -------------------------------------------------------------------------------------------------
def toad(pose):
    s = {"idle": Sheet(), "attack": Sheet(-6, 1, (70, 0)), "hit": Sheet(8, (.98, .95), (60, 0)), "guard": Sheet(0, (1.04, .97))}[pose]
    skin, far, belly, wart, spot = rgb("#6f7f46"), rgb("#505d38"), rgb("#d6cfa0"), rgb("#a9557c"), rgb("#55643a")
    # Far legs.
    s.group([curve([(1020, 700), (1130, 600), (1250, 660), (1240, 800), (1120, 880), (1020, 860)])], far); s.group([tube([(620, 720), (560, 820), (520, 912)], [48, 40, 26])], far)
    s.group([curve([(560, 890), (480, 896), (400, 930), (520, 936), (590, 930)])], far, w=8)
    body = curve([(330, 560), (380, 430), (500, 370), (640, 396), (800, 330), (980, 360), (1120, 480), (1190, 640), (1180, 800), (1060, 890), (760, 904), (560, 870), (440, 770), (350, 660)])
    r = random.Random(8)
    s.group([body], skin, drop=60, marks=[([curve([(320, 640), (460, 690), (640, 730), (900, 830), (1100, 880), (760, 930), (520, 900), (380, 760)])], belly)] + [([curve([(x - k, y), (x, y - k * .7), (x + k, y - 6), (x + 10, y + k * .7)])], spot) for x, y, k in ((760, 440, 66), (930, 470, 78), (1060, 600, 70), (860, 610, 60), (640, 500, 46), (980, 720, 54))])
    for x, y, k in ((700, 404, 26), (790, 372, 34), (880, 380, 26), (960, 408, 32), (1040, 470, 30), (1100, 550, 26), (850, 480, 22), (960, 560, 26), (760, 540, 18), (1060, 680, 20), (900, 680, 18), (670, 470, 16)):
        s.group([oval(x, y, k, k * .86)], wart, w=6, drop=10); s.fill(oval(x - k * .3, y - k * .32, k * .28, k * .2, -30), (255, 225, 220), 190)
    # The throat: a bladder of bad air.
    big = {"guard": 1.5, "attack": .7, "hit": .8}.get(pose, 1)
    s.group([oval(470, 730 + 26 * big, 126 * big, 92 * big, 14)], mix_pale(big), drop=30, marks=[([oval(440, 712 + 20 * big, 60 * big, 36 * big, 14)], rgb("#e9e3bd"))])
    # Head: the brow, the eye, the wide mouth.
    s.group([curve([(296, 600), (330, 500), (430, 430), (560, 436), (650, 530), (640, 640), (520, 690), (380, 676)])], skin, drop=30)
    if pose in ("attack", "hit"):
        s.group([curve([(290, 610), (400, 610), (560, 620), (640, 640), (540, 730), (400, 736), (310, 690)])], rgb("#7b2f45"), drop=16)
        s.group([curve([(300, 690), (400, 730), (540, 724), (640, 640), (600, 740), (470, 780), (350, 756)])], belly, w=8, drop=12)
    else: s.line([(296, 612), (380, 640), (500, 640), (640, 606)], 13)
    if pose == "attack":
        s.group([tube([(520, 680), (360, 660), (210, 560), (90, 610)], [30, 24, 20, 20])], rgb("#d8697f"), w=8, drop=12); s.group([oval(84, 612, 48, 38)], rgb("#d8697f"), w=8, drop=14)
    s.group([oval(500, 424, 76, 66)], skin, drop=16)
    if pose == "hit": s.line([(446, 430), (500, 446), (556, 424)], 13)
    else:
        s.group([oval(492, 424, 50, 46)], rgb("#f0b53c"), w=7, dark=.15, light=0); s.group([oval(486, 426, 36, 11 if pose != "guard" else 7)], (28, 24, 32), w=0, dark=0, light=0); s.fill(oval(472, 408, 9, 7), (255, 255, 255))
    s.group([oval(332, 556, 9, 6)], (28, 24, 32), w=0, dark=0, light=0)
    # Near legs over the body.
    s.group([curve([(860, 760), (930, 640), (1070, 610), (1200, 690), (1230, 820), (1130, 900), (960, 900)])], skin, drop=40, marks=[([oval(1080, 720, 60, 44, 20)], spot), ([oval(980, 820, 40, 28)], spot)])
    s.group([curve([(1170, 870), (1010, 872), (880, 896), (800, 940), (960, 938), (1010, 950), (1180, 936)])], skin, w=8, drop=14)
    s.group([tube([(700, 730), (660, 830), (690, 916)], [62, 48, 30])], skin, drop=24); s.group([curve([(730, 890), (620, 894), (530, 944), (640, 936), (680, 956), (760, 934)])], skin, w=8, drop=12)
    if pose == "attack":
        for i in range(9):
            x, y, k = r.uniform(60, 420), r.uniform(700, 900), r.uniform(12, 30); s.group([oval(x, y, k, k)], rgb("#a6c25a"), w=5, drop=8)
    return s.im

def mix_pale(big): return rgb("#d9b0a0") if big > 1.2 else rgb("#d3c795")

# --- 鲨妖 -----------------------------------------------------------------------------------------------------
def shark(pose):
    s = {"idle": Sheet(), "attack": Sheet(-14, .96, (40, 0)), "hit": Sheet(12, .92, (0, 20)), "guard": Sheet(5, (1, .84), (20, 40))}[pose]
    skin, dark, belly, water, foam = rgb("#5c7a92"), rgb("#435d74"), rgb("#dfe3da"), rgb("#4f9fb0"), rgb("#e4f1ee")
    # It stands out of a wave, bent like a bow.
    s.group([curve([(1130, 560), (1260, 420), (1400, 380), (1330, 520), (1360, 660), (1240, 620)])], dark)
    s.group([curve([(700, 330), (800, 170), (930, 96), (920, 240), (960, 370)])], dark)
    s.group([curve([(860, 640), (980, 700), (1060, 830), (900, 800), (790, 720)])], dark)
    body = curve([(170, 372), (280, 280), (460, 236), (680, 250), (900, 320), (1090, 460), (1210, 600), (1190, 690), (1060, 720), (1000, 830), (900, 950), (620, 960), (560, 800), (470, 650), (360, 560), (270, 500), (190, 440)])
    s.group([body], skin, drop=52, marks=[([curve([(150, 430), (300, 470), (480, 520), (640, 620), (760, 780), (800, 960), (560, 980), (460, 700), (300, 560)])], belly),
        ([curve([(540, 250), (580, 330), (550, 400), (520, 320)])], dark), ([curve([(700, 268), (750, 350), (720, 430), (680, 340)])], dark), ([curve([(860, 330), (900, 420), (860, 500), (830, 400)])], dark), ([curve([(1000, 420), (1020, 500), (970, 570), (950, 480)])], dark)])
    for i in range(3): s.line([(560 + i * 38, 440 + i * 16), (540 + i * 38, 500 + i * 18), (560 + i * 38, 560 + i * 20)], 10)
    # The jaw.
    gape = {"attack": 100, "hit": 54, "guard": 0}.get(pose, 34)
    if gape:
        s.group([curve([(196, 440), (320, 452), (470, 480), (430, 540 + gape * .5), (330, 520 + gape), (250, 480 + gape * .7)])], rgb("#8c2f3e"), drop=20)
        s.group([curve([(238, 470 + gape * .8), (330, 512 + gape), (440, 520 + gape * .5), (480, 480), (500, 560 + gape * .3), (400, 590 + gape), (290, 560 + gape)])], belly, w=8, drop=14)
        for i in range(6):
            x, y = 216 + i * 42, 440 + i * 7; s.group([[(x - 16, y - 4), (x + 4, y + 26 + gape * .22), (x + 18, y)]], rgb("#fbf7ea"), w=5, dark=0, light=0)
        for i in range(4):
            x, y = 268 + i * 44, 500 + gape * (.92 - i * .1) + i * 3; s.group([[(x - 14, y + 6), (x - 2, y - 18 - gape * .16), (x + 14, y + 4)]], rgb("#fbf7ea"), w=5, dark=0, light=0)
    else:
        s.line([(200, 446), (330, 482), (470, 486)], 12)
        for i in range(5): x, y = 236 + i * 44, 458 + i * 7; s.group([[(x - 13, y - 2), (x, y + 20), (x + 13, y + 1)]], rgb("#fbf7ea"), w=4, dark=0, light=0)
    s.eye(384, 356, 27, rgb("#f3d04c"), pose == "hit", 18); s.line([(336, 318), (390, 316), (436, 340)], 13); s.line([(236, 392), (252, 404)], 9)
    s.line([(300, 286), (330, 330), (320, 372)], 9, rgb("#c08a86"))   # an old wound
    s.group([curve([(620, 620), (560, 740), (430, 850), (640, 800), (740, 690)]) if pose != "attack" else curve([(620, 620), (500, 690), (330, 700), (520, 780), (730, 720)])], skin, drop=24)
    # The wave stays level however the body leans.
    s.c, s.s, s.k, s.shift = 1, 0, (1, 1), (0, 0)
    r = random.Random(5); top = [(330, 960), (420, 880), (520, 900), (610, 850), (720, 890), (830, 840), (940, 886), (1050, 850), (1150, 900), (1240, 960)]
    s.group([curve(top + [(1200, 996), (780, 1004), (370, 996)])], water, drop=16)
    for i in range(4): x = 430 + i * 200; s.line([(x, 936), (x + 60, 918), (x + 130, 938)], 9, foam)
    for i in range(14):
        a = r.uniform(math.pi * 1.05, math.pi * 1.95); d = r.uniform(.8, 1.15); k = r.uniform(9, 22); s.group([oval(780 + math.cos(a) * 470 * d, 940 + math.sin(a) * 190 * d, k, k * 1.15)], foam, w=5, drop=6)
    return s.im

BEASTS = {"reef_crab": crab, "du_chan": toad, "sha_yao": shark}
if __name__ == "__main__":
    for name in sys.argv[1:] or BEASTS:
        sheet = Image.new("RGBA", (1536, 1024))
        for i, pose in enumerate(("idle", "attack", "hit", "guard")):
            sheet.paste(BEASTS[name](pose).resize((768, 512), Image.LANCZOS), ((i % 2) * 768, (i // 2) * 512))
        sheet.save(OUT + name + ".png", optimize=True); print(name)
