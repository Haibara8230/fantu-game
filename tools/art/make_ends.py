"""Draws what became of 百草门's six (assets/art/props/<event id>.png): the slope with its new boundary stone, the old
gate that somebody keeps dusting. Same manner and helpers as make_props.py. Run from the project root:
python tools/art/make_ends.py [id ...]"""
import sys
from PIL import Image
from make_beasts import Sheet, tube, curve, oval, rgb, mix, INK
from make_props import OUT, WOOD, WOOD_D, WOOD_L, GRASS, GOLD, tuft, hat_man, words, herb, basket, stone

SKIN, HAIR, GREY, BLADE = rgb("#f0c8a2"), rgb("#33292b"), rgb("#9aa7a6"), rgb("#a9b4ba")

def bed(s, y, x0, x1, n, seed):
    """A row of the slope: the ridge of earth, and what grows on it."""
    s.group([curve([(x0 - 30, y + 26), (x0, y - 8), ((x0 + x1) / 2, y - 18), (x1, y - 8), (x1 + 30, y + 26), ((x0 + x1) / 2, y + 40)])], rgb("#7b5b41"), w=8, drop=14)
    for i in range(n): herb(s, x0 + (x1 - x0) * (i + .5) / n, y - 4, 30, (GRASS, rgb("#8fae5a"))[(i + seed) % 2])

def hoeing(s, x, y, k, flip, beard=False):
    hat_man(s, x, y, k, GREY, flip, beard)
    f = lambda p: (x + p[0] * k * flip, y + p[1] * k)
    s.group([tube([f((-40, -128)), f((-92, -92)), f((-214, 2))], [9 * k, 9 * k, 9 * k])], WOOD_L, w=7, drop=5)
    s.group([curve([f((-204, -12)), f((-236, -6)), f((-246, 40)), f((-222, 34)), f((-196, 8))])], BLADE, w=7, drop=7)

def baicao_slope(s):
    # Six in the same grey, each at a row, and the one who has straightened up without a hat.
    s.group([curve([(250, 966), (290, 700), (400, 520), (640, 470), (960, 452), (1240, 468), (1400, 530), (1470, 720), (1490, 966), (900, 976)], n=9)], rgb("#93a564"), w=9, drop=40)
    bed(s, 560, 420, 1360, 9, 0)
    hoeing(s, 590, 556, .74, 1); hoeing(s, 830, 552, .74, 1); hoeing(s, 1230, 556, .74, -1, True)
    bed(s, 730, 380, 1410, 9, 1)
    hoeing(s, 720, 726, .92, 1); hoeing(s, 1220, 722, .92, -1)
    # She stands: the hoe upright beside her, the back of a hand to her brow.
    x, y = 1010, 760
    s.group([tube([(x + 118, 412), (x + 104, y + 34)], [12, 12])], WOOD_L, w=8)
    s.group([curve([(x + 108, 420), (x + 160, 404), (x + 196, 446), (x + 150, 444), (x + 116, 446)])], BLADE, w=8, drop=8)
    s.group([curve([(x - 86, y + 30), (x - 74, y - 130), (x - 58, y - 236), (x, y - 262), (x + 58, y - 236), (x + 72, y - 130), (x + 92, y + 30), (x, y + 44)])], GREY, drop=30,
        marks=[([[(x - 100, y - 124), (x + 100, y - 124), (x + 100, y - 100), (x - 100, y - 100)]], rgb("#4f8576")), ([[(x - 8, y - 270), (x + 8, y - 270), (x + 8, y - 124), (x - 8, y - 124)]], rgb("#4f8576"))])
    s.group([curve([(x - 52, y - 262), (x - 60, y - 330), (x, y - 372), (x + 60, y - 330), (x + 52, y - 262), (x, y - 238)])], SKIN, drop=12)
    s.group([curve([(x - 66, y - 300), (x - 60, y - 366), (x, y - 396), (x + 62, y - 366), (x + 66, y - 296), (x + 40, y - 338), (x - 34, y - 340)])], HAIR, drop=10); s.group([oval(x + 8, y - 404, 30, 25)], HAIR, w=8)
    for d in (-1, 1): s.line([(x + d * 22 - 10, y - 298), (x + d * 22, y - 303), (x + d * 22 + 10, y - 297)], 6)
    s.line([(x - 10, y - 268), (x, y - 263), (x + 12, y - 268)], 5)
    s.group([tube([(x - 58, y - 218), (x - 124, y - 262), (x - 62, y - 330)], [27, 23, 17])], GREY, drop=10); s.group([oval(x - 48, y - 338, 19, 17)], SKIN, w=7)
    s.group([tube([(x + 58, y - 216), (x + 96, y - 166), (x + 112, y - 190)], [27, 21, 16])], GREY, drop=10); s.group([oval(x + 114, y - 200, 18, 18)], SKIN, w=7)
    bed(s, 900, 330, 1440, 9, 0); basket(s, 1370, 930, .8)
    s.group([curve([(70, 956), (84, 470), (120, 410), (210, 392), (292, 416), (318, 480), (330, 940), (318, 966), (200, 970), (82, 966)], n=9)], rgb("#a3aba6"), drop=40)
    for i, c in enumerate("青云药场"): words(s, c, 200, 500 + i * 112, 100, rgb("#8f2f28"))
    for i, x in enumerate((60, 340, 250)): tuft(s, x, 966, 66, i)

def baicao_door(s):
    # The gate and its board without a speck on it, grass to the knee, and half a head behind the well.
    for x in (170, 950): s.group([tube([(x, 300), (x, 950)], [30, 32])], rgb("#7d4438"), drop=14); s.group([[(x - 52, 920), (x + 52, 920), (x + 60, 966), (x - 60, 966)]], rgb("#9aa19c"), drop=10)
    s.group([[(200, 470), (920, 470), (920, 950), (200, 950)]], rgb("#3a2b28"), drop=0, dark=0, light=0)
    s.group([[(200, 470), (548, 470), (548, 950), (200, 950)]], rgb("#8d5a43"), marks=[([[(200 + i * 87, 470), (206 + i * 87, 470), (206 + i * 87, 950), (200 + i * 87, 950)]], rgb("#6e4433")) for i in range(1, 4)])
    # The other leaf stands a hand's breadth open.
    s.group([[(610, 480), (920, 470), (920, 950), (610, 938)]], rgb("#8d5a43"), marks=[([[(610 + i * 78, 470), (616 + i * 78, 470), (616 + i * 78, 950), (610 + i * 78, 950)]], rgb("#6e4433")) for i in range(1, 4)])
    for x in (508, 652): s.group([oval(x, 720, 22, 24)], GOLD, w=7, drop=5); s.line(oval(x, 748, 17, 21), 7, rgb("#8a6d3c"))
    s.group([[(110, 300), (1010, 300), (1010, 356), (110, 356)]], WOOD_D, drop=12)
    s.group([curve([(30, 300), (110, 214), (240, 168), (560, 150), (880, 168), (1010, 214), (1090, 300), (1000, 290), (560, 268), (120, 290)], n=9)], rgb("#5f6b70"), drop=26, marks=[([[(150 + i * 92, 130), (158 + i * 92, 130), (150 + i * 92 + (i - 4) * 10, 320), (142 + i * 92 + (i - 4) * 10, 320)]], rgb("#48525a")) for i in range(10)])
    s.group([[(300, 344), (820, 344), (834, 462), (286, 462)]], rgb("#4b3a34"), drop=14, marks=[([[(300, 344), (820, 344), (822, 354), (298, 354)]], GOLD), ([[(288, 448), (832, 448), (834, 462), (286, 462)]], GOLD)])
    for c, x in zip("百草门", (400, 560, 720)): words(s, c, x, 402, 88, rgb("#f0d27e"))
    # What a board looks like that is wiped every few days.
    for x, y in ((312, 330), (838, 368)): s.line([(x - 22, y), (x + 22, y)], 6, rgb("#fff6d8"), taper=True); s.line([(x, y - 24), (x, y + 24)], 6, rgb("#fff6d8"), taper=True)
    # Behind the well.
    x, y = 1250, 612
    s.group([curve([(x - 74, y + 60), (x - 84, y - 20), (x - 60, y - 84), (x, y - 108), (x + 60, y - 84), (x + 84, y - 20), (x + 74, y + 60)])], SKIN, drop=12)
    s.group([curve([(x - 92, y + 6), (x - 86, y - 88), (x, y - 138), (x + 86, y - 88), (x + 92, y + 6), (x + 58, y - 54), (x, y - 36), (x - 52, y - 58)])], HAIR, drop=12); s.group([oval(x, y - 148, 38, 34)], HAIR, w=8, drop=8)
    for d in (-1, 1): s.group([oval(x + d * 32, y + 4, 11, 15)], INK, w=0, dark=0, light=0); s.line([(x + d * 32 - 16, y - 24 - d * 2), (x + d * 32 + 16, y - 24 + d * 2)], 6)
    s.group([curve([(1040, 700), (1052, 900), (1110, 956), (1260, 972), (1410, 956), (1468, 900), (1480, 700)], n=8)], rgb("#7e8784"), drop=40, marks=[([[(1030, 806), (1490, 806), (1490, 815), (1030, 815)]], rgb("#5f6866"))] + [([[(q, a), (q + 9, a), (q + 9, b), (q, b)]], rgb("#5f6866")) for q, a, b in ((1140, 690, 806), (1330, 690, 806), (1220, 806, 980), (1410, 806, 980))])
    s.group([oval(1260, 694, 230, 48)], rgb("#a5ada8"), drop=14); s.group([oval(1260, 692, 180, 30)], rgb("#16293a"), w=8, dark=0, light=0)
    for d in (-1, 1): s.group([oval(x + d * 100, 658, 24, 17)], SKIN, w=7, drop=5)
    for i, q in enumerate((60, 150, 260, 360, 470, 600, 730, 850, 990, 1080, 1180, 1330, 1460)): tuft(s, q, 976, 118 + (i * 37) % 50, i, (GRASS, rgb("#8fae5a"))[i % 2], 8)

ALL = {f.__name__: f for f in (baicao_slope, baicao_door)}
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        s = Sheet(); ALL[name](s)
        im = s.im.resize((768, 512), Image.LANCZOS)
        im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()); im.save(OUT + name + ".png", optimize=True); print(name, im.size)
