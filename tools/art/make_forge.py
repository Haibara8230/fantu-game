"""Draws the smith's corner of the 炼器 page (assets/art/ui/anvil.png): a hearth of coals, an anvil on its stump
and a blade drawn out on it, in the manner of make_beasts.py. Run from the project root: python tools/art/make_forge.py"""
import math, random
import make_beasts as B
from make_beasts import Sheet, tube, curve, oval, rgb

def hearth(s):
    brick, dark = rgb("#7d6354"), rgb("#4a3a36")
    s.glow(1040, 380, 250, rgb("#ff9a3c"), 90)
    s.group([[(820, 930), (838, 470), (1262, 470), (1284, 930)]], brick, drop=40)
    r = random.Random(3)
    for row in range(7):
        y = 512 + row * 56
        s.line([(836 - row * 2, y), (1050, y + 3), (1264 + row * 2, y)], 6, dark, taper=False)
        for k in range(5):
            x = 880 + k * 88 + (row % 2) * 44 + r.uniform(-6, 6)
            if x < 1250: s.line([(x, y), (x + 2, min(y + 54, 916))], 6, dark, taper=False)
    s.group([curve([(900, 930), (896, 770), (960, 690), (1050, 668), (1140, 690), (1206, 770), (1204, 930)])], rgb("#231a1c"), dark=0, light=0)
    s.glow(1050, 850, 130, rgb("#ff7a2a"), 190)
    for i in range(16):
        x, y = 916 + (i % 8) * 38, 884 + (i // 8) * 30
        s.group([B.rock(x, y, 26, 20, i, 7)], rgb(("#c4401f", "#e8702a", "#3a2a2c")[i % 3]), w=6, drop=8)
    for i, (x, k) in enumerate(((960, 110), (1050, 160), (1130, 120))): s.flame(x, 880, k, i)
    s.group([curve([(790, 476), (800, 428), (1050, 410), (1296, 428), (1310, 476), (1050, 492)])], rgb("#94796a"), drop=20)
    for i in range(12): s.group([B.rock(850 + i * 36, 420 - (i % 3) * 13, 27, 20, i + 30, 7)], rgb(("#e8702a", "#2f2529", "#c4401f")[i % 3]), w=6, drop=8)
    for i, (x, k) in enumerate(((930, 130), (1030, 200), (1130, 150), (1200, 90))): s.flame(x, 408, k, i + 5)

def anvil(s):
    wood, iron, light = rgb("#8a6242"), rgb("#4c5560"), rgb("#8d99a5")
    s.group([[(330, 946), (352, 700), (700, 700), (726, 946)]], wood, drop=40, marks=[([[(330, 836), (726, 836), (728, 872), (328, 872)]], rgb("#5c5e63"))])
    for x in (400, 468, 540, 610, 668): s.line([(x, 720), (x + 5, 776), (x - 4, 826)], 7, rgb("#5e402c"))
    s.group([oval(526, 700, 176, 30)], rgb("#b98a5e"), drop=8)
    s.line(oval(526, 700, 104, 16), 6, rgb("#7d573a"), True, False)
    # The anvil: foot, waist, face and horn (to the left).
    s.group([[(388, 706), (408, 656), (468, 632), (478, 560), (420, 534), (250, 520), (168, 470), (300, 452), (742, 452), (742, 536), (640, 552), (606, 632), (654, 656), (676, 706)]], iron, drop=30, marks=[([[(168, 440), (742, 440), (742, 478), (190, 478)]], light)])
    # A blade on it, red from the hearth, its light on the iron.
    s.glow(470, 440, 150, rgb("#ff8a35"), 130)
    s.group([[(96, 424), (200, 398), (640, 402), (640, 446), (200, 450)]], rgb("#f07a2c"), w=9, dark=.2, marks=[([[(150, 418), (640, 416), (640, 430), (150, 430)]], rgb("#ffe08a"))])
    s.group([[(640, 412), (770, 414), (770, 436), (640, 438)]], rgb("#5b4a44"), w=8)
    # The hammer, laid by.
    s.group([tube([(430, 392), (560, 300), (700, 196)], [13, 14, 15])], rgb("#a87448"))
    s.group([[(330, 372), (396, 296), (482, 372), (416, 448)]], rgb("#6b7681"), drop=22, marks=[([[(330, 372), (396, 296), (416, 314), (352, 392)]], light)])
    r = random.Random(7)
    for i in range(26):
        a = r.uniform(math.pi * 1.05, math.pi * 1.95); d = r.uniform(60, 250)
        x, y = 410 + math.cos(a) * d, 410 + math.sin(a) * d
        s.line([(x, y), (x + math.cos(a) * r.uniform(8, 26), y + math.sin(a) * r.uniform(8, 26))], r.uniform(6, 11), rgb(("#ffd873", "#ff9a3c")[i % 2]), taper=False)

if __name__ == "__main__":
    s = Sheet()
    hearth(s); anvil(s)
    im = s.im.crop(s.im.getchannel("A").point(lambda v: 255 if v > 60 else 0).getbbox())
    im = im.resize((im.width * 2 // 3, im.height * 2 // 3), B.Image.LANCZOS)
    im.save("assets/art/ui/anvil.png", optimize=True); print(im.size)
