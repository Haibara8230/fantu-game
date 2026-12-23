"""Draws one thing for each ready-made life of a new journey (data/opening.json lives -> assets/art/lives/<id>.png):
the mortar of the herb shop, the escort's flag, the book box, the lamp by the tombs, the pedlar's drum, the bundle an
orphan was found in. Same hand as make_beasts.py. Run from the project root: python tools/art/make_lives.py [id ...]"""
import math, sys
from PIL import Image
from make_beasts import Sheet, curve, tube, oval, rgb

WOOD, DARK, PAPER, GOLD, RED = rgb("#8a5f3e"), rgb("#5f4130"), rgb("#efe3c4"), rgb("#d9ab4a"), rgb("#b8402f")

def mortar(s):
    stone, deep, leaf = rgb("#8f979a"), rgb("#5b6468"), rgb("#6f9f55")
    for a, b, k in (((640, 470), (470, 250), 60), ((700, 460), (640, 180), 70), ((800, 470), (820, 220), 60)):
        s.group([tube([a, ((a[0] + b[0]) / 2 + 14, (a[1] + b[1]) / 2), b], [9, 8, 5])], rgb("#567a44"), w=6, drop=5)
        for t, side in ((.35, 1), (.55, -1), (.75, 1), (.98, 0)):
            x, y = a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t
            s.group([curve([(x, y), (x + side * k * .9 - 14, y - k * .5), (x + side * k * 1.5, y - k * .9), (x + side * k * .7 + 16, y - k * .05)]) if side else curve([(x - 22, y + 30), (x - 8, y - 46), (x + 6, y - 60), (x + 22, y + 26)])], leaf, w=6, drop=8)
    s.group([tube([(800, 520), (960, 300), (1090, 130)], [42, 34, 44])], WOOD, drop=16)
    s.group([curve([(430, 480), (1110, 480), (1080, 700), (980, 850), (560, 850), (460, 700)], n=10)], stone, drop=52, marks=[([curve([(500, 560), (640, 590), (600, 640), (500, 620)])], rgb("#a7aeb0"))])
    s.group([oval(770, 490, 350, 74)], stone, drop=10); s.group([oval(770, 494, 292, 50)], deep, w=6, drop=-10); s.group([oval(740, 500, 190, 26)], leaf, w=5, drop=8)
    s.group([curve([(590, 840), (950, 840), (1010, 920), (530, 920)], n=8)], deep, drop=20)

def flag(s):
    s.group([tube([(560, 960), (580, 500), (600, 70)], [17, 16, 13])], WOOD, drop=10)
    s.group([curve([(596, 96), (560, 50), (602, -40 + 60), (642, 50)])], GOLD, w=8, drop=10)
    cloth = curve([(598, 130), (760, 170), (930, 120), (1130, 190), (1040, 330), (1150, 470), (940, 500), (780, 560), (592, 510)], n=10)
    s.group([cloth], RED, drop=40, marks=[([curve([(600, 460), (780, 510), (940, 450), (1130, 440), (1150, 500), (900, 560), (590, 540)])], rgb("#8f2d24"))])
    s.group([oval(810, 330, 118, 116)], PAPER, w=7, drop=10)
    for line in ([(740, 300), (880, 290)], [(810, 246), (806, 420)], [(750, 372), (806, 330), (872, 376)]): s.line(line, 20, taper=False)
    for y in (180, 480): s.group([tube([(576, y), (614, y + 4)], [12, 12])], GOLD, w=5, drop=4)
    s.group([tube([(700, 930), (900, 760), (1090, 600)], [20, 20, 12])], rgb("#c9d2d4"), w=8, drop=10); s.group([tube([(640, 980), (720, 912)], [22, 22])], DARK, drop=8); s.group([tube([(690, 860), (770, 950)], [15, 15])], GOLD, w=7, drop=6)

def bookbox(s):
    s.group([[(470, 330), (1060, 330), (1060, 900), (470, 900)]], WOOD, drop=40)
    s.group([[(510, 380), (1020, 380), (1020, 850), (510, 850)]], DARK, w=6, drop=-14)
    x = 530
    for w, h, c in ((66, 380, "#47708a"), (54, 400, "#8a3b34"), (72, 360, "#5d7a4d"), (58, 410, "#c29a4e"), (70, 370, "#54607f"), (64, 392, "#7a4f6a")):
        s.group([[(x, 846 - h), (x + w, 846 - h), (x + w, 846), (x, 846)]], rgb(c), w=6, drop=8); s.fill([(x + 14, 880 - h), (x + w - 14, 880 - h), (x + w - 14, 980 - h), (x + 14, 980 - h)], PAPER); x += w + 8
    s.group([tube([(500, 330), (520, 170), (768, 110), (1010, 170), (1030, 330)], [16, 16, 18, 16, 16])], DARK, drop=10)
    s.group([curve([(860, 250), (1140, 190), (1200, 290), (930, 370)], n=6)], PAPER, drop=14); s.line([(920, 290), (1120, 246)], 9); s.line([(940, 326), (1080, 296)], 9)
    s.group([[(440, 890), (1090, 890), (1090, 940), (440, 940)]], DARK, w=8, drop=10)

def lamp(s):
    stone, moss = rgb("#8b9293"), rgb("#6b8a5a")
    s.glow(768, 480, 200, rgb("#ffc766"), 200)
    s.group([[(560, 880), (976, 880), (1010, 960), (526, 960)]], stone, drop=20); s.group([curve([(700, 640), (836, 640), (820, 760), (860, 885), (676, 885), (716, 760)], n=8)], stone, drop=26)
    s.group([[(600, 590), (936, 590), (900, 650), (636, 650)]], stone, drop=16)
    s.group([[(640, 370), (896, 370), (896, 592), (640, 592)]], stone, drop=20); s.group([[(676, 400), (860, 400), (860, 566), (676, 566)]], rgb("#ffdd8c"), w=7, dark=0, light=0); s.flame(768, 560, 92, 3)
    for x in (737, 800): s.line([(x, 400), (x, 566)], 9, taper=False)
    s.group([curve([(470, 380), (560, 330), (680, 230), (768, 150), (856, 230), (976, 330), (1066, 380), (900, 384), (640, 384)], n=8)], rgb("#667073"), drop=26); s.group([oval(768, 146, 34, 38)], stone, w=8, drop=10)
    s.group([curve([(530, 960), (560, 900), (650, 920), (700, 965)])], moss, w=7, drop=10); s.group([curve([(930, 965), (980, 910), (1050, 930), (1060, 965)])], moss, w=7, drop=10); s.group([curve([(556, 348), (640, 290), (690, 300), (620, 352)])], moss, w=6, drop=8)

def drum(s):
    s.group([tube([(768, 600), (764, 800), (770, 980)], [22, 20, 24])], WOOD, drop=10)
    for side in (-1, 1):
        s.line([(768 + side * 250, 400), (768 + side * 340, 470), (768 + side * 390, 590)], 11, DARK); s.group([oval(768 + side * 394, 622, 36, 40)], RED, w=8, drop=12)
    s.group([oval(768, 400, 262, 262)], RED, drop=40); s.group([oval(768, 400, 208, 208)], PAPER, w=8, drop=26)
    for i in range(16): a = math.tau * i / 16; s.group([oval(768 + math.cos(a) * 236, 400 + math.sin(a) * 236, 12, 12)], GOLD, w=4, drop=3)
    s.group([oval(768, 400, 74, 74)], GOLD, w=8, drop=12); s.group([[(744, 376), (792, 376), (792, 424), (744, 424)]], PAPER, w=7, dark=.1, light=0)
    s.group([curve([(700, 930), (640, 1000), (730, 1010), (768, 950), (810, 1010), (900, 990), (840, 930)])], rgb("#47708a"), w=8, drop=10)

def bundle(s):
    cloth, dot = rgb("#6d86a3"), rgb("#dfe6ea")
    s.group([curve([(420, 720), (500, 520), (768, 440), (1040, 520), (1120, 720), (1060, 890), (768, 940), (480, 890)])], cloth, drop=60, marks=[([oval(x, y, 24, 24)], dot) for x, y in ((520, 640), (640, 580), (560, 780), (700, 700), (680, 850), (850, 620), (960, 700), (840, 790), (980, 840), (1050, 640))])
    s.group([curve([(720, 480), (560, 330), (440, 330), (470, 440), (640, 510)])], cloth, drop=22); s.group([curve([(816, 480), (980, 320), (1110, 330), (1070, 440), (900, 510)])], cloth, drop=22)
    s.group([curve([(690, 440), (846, 440), (870, 520), (768, 556), (668, 520)])], cloth, drop=18); s.line([(730, 520), (760, 470)], 8); s.line([(810, 520), (786, 466)], 8)
    s.line([(768, 540), (800, 640), (860, 700)], 11, RED); s.group([oval(880, 764, 72, 72)], rgb("#8fc4a4"), w=8, drop=16); s.group([oval(880, 764, 24, 24)], cloth, w=6, dark=0, light=0)

LIVES = {"yaopu": mortar, "biaoju": flag, "shuyuan": bookbox, "shouling": lamp, "huolang": drum, "guer": bundle}
if __name__ == "__main__":
    for name in sys.argv[1:] or LIVES:
        s = Sheet(0, 1, (0, 0)); LIVES[name](s)
        box = s.im.getbbox(); pic = s.im.crop(box); k = 236 / max(pic.size); pic = pic.resize((round(pic.width * k), round(pic.height * k)), Image.LANCZOS)
        out = Image.new("RGBA", (256, 256)); out.alpha_composite(pic, ((256 - pic.width) // 2, (256 - pic.height) // 2)); out.save("assets/art/lives/%s.png" % name, optimize=True); print(name)
