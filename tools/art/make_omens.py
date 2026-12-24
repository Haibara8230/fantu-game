"""Draws the early signs of what sleeps under the valley's spring (assets/art/props/<event id>.png): the scale in the
stream, the fish moving house, the drawer at the pharmacy. Same manner and helpers as make_props.py. Run from the
project root: python tools/art/make_omens.py [id ...]"""
import math, random, sys
from PIL import Image
from make_beasts import Sheet, tube, curve, oval, rgb, mix, INK
from make_props import OUT, WOOD, WOOD_D, WOOD_L, GRASS, tuft
from make_chances import ROCK, ROCK_L, ROCK_D, WHITE

RED, RED_L, RED_D = rgb("#c2402f"), rgb("#f08a5a"), rgb("#7d2226")
WATER, WATER_L, WATER_D = rgb("#7fb9bd"), rgb("#d5efec"), rgb("#4f8a93")

def scale(s, x, y, k, a=0.0, w=9):
    """One scale of the great serpent, its point down, k of 1 being two hands wide."""
    c, q = math.cos(a), math.sin(a); f = lambda u, v: (x + (u * c - v * q) * k, y + (u * q + v * c) * k); g = lambda *ps: [f(*p) for p in ps]
    s.group([curve(g((-104, -70), (-60, -112), (0, -122), (60, -112), (104, -70), (92, 20), (46, 96), (0, 136), (-46, 96), (-92, 20)))], RED, w=w, drop=max(4, round(22 * k)),
        marks=[([curve(g((-90, -76), (0, -128), (90, -76), (50, -70), (0, -84), (-50, -70)))], RED_D), ([curve(g((-70, -30), (-40, -60), (-34, 10), (-22, 80), (-52, 40)))], RED_L)])
    for r in (.36, .62, .86): s.line(g((-88 * r, 10), (-52 * r, 70 * r + 14), (0, 118 * r), (52 * r, 70 * r + 14), (88 * r, 10)), max(2, 6 * k), RED_D)
    s.line(g((0, -84), (0, 100)), max(2, 6 * k), RED_D)

def pebble(s, x, y, w, h, tone): s.group([curve([(x - w, y), (x - w * .7, y - h), (x + w * .1, y - h * 1.25), (x + w * .8, y - h * .8), (x + w, y), (x + w * .5, y + h * .4), (x - w * .6, y + h * .4)])], tone, w=8, drop=12)

def fish(s, x, y, k, tone, tilt=0.0):
    c, q = math.cos(tilt), math.sin(tilt); f = lambda u, v: (x + (u * c - v * q) * k, y + (u * q + v * c) * k); g = lambda *ps: [f(*p) for p in ps]
    s.group([curve(g((86, -6), (150, -50), (138, 0), (152, 48)))], mix(tone, INK, .2), w=7, drop=6)
    s.group([curve(g((-20, -40), (24, -74), (60, -30)))], mix(tone, INK, .2), w=6, drop=5)
    s.group([curve(g((-120, 4), (-84, -34), (-10, -48), (70, -24), (102, -2), (66, 26), (-14, 42), (-84, 34)))], tone, w=8, drop=12, marks=[([curve(g((-110, 14), (0, 20), (90, 4), (40, 60), (-80, 60)))], mix(tone, WHITE, .6))])
    s.line(g((-62, -30), (-50, 0), (-62, 28)), 5 * k); s.group([oval(*f(-88, -6), 10 * k, 11 * k)], WHITE, w=5, drop=0, dark=0, light=0); s.group([oval(*f(-90, -5), 4 * k, 5 * k)], INK, w=0, dark=0, light=0)
    s.line(g((-116, 12), (-104, 14), (-98, 9)), 4 * k)

def stream(s, top, low):
    s.group([curve([(60, low - 90), (220, top + 30), (520, top), (980, top + 10), (1330, top + 40), (1480, low - 80), (1340, low), (820, low + 26), (240, low)], n=9)], WATER, drop=26, marks=[([curve([(200, top + 60), (560, top + 20), (900, top + 44), (560, top + 74)])], WATER_L)])

def spring_scale(s):
    # Red among the grey pebbles, and too big for any fish.
    stream(s, 640, 930)
    for x, y, r in ((420, 780, 90), (1130, 840, 110), (980, 700, 60), (330, 880, 60)): s.line([(x - r, y), (x, y - 9), (x + r, y)], 8, WATER_L)
    for x, y, w, h, t in ((560, 860, 110, 58, ROCK), (1010, 880, 120, 60, ROCK_L), (450, 900, 70, 38, ROCK_L), (1160, 910, 74, 40, ROCK), (900, 930, 90, 40, ROCK_D)): pebble(s, x, y, w, h, t)
    s.glow(770, 640, 260, rgb("#ff9a6a"), 90)
    scale(s, 770, 650, 1.72, -.22, 12)
    for x, y, w, h, t in ((660, 900, 96, 46, ROCK_L), (800, 926, 84, 40, ROCK)): pebble(s, x, y, w, h, t)
    s.line([(560, 800), (640, 826), (700, 816)], 9, WHITE); s.line([(850, 818), (930, 826), (1000, 800)], 9, WHITE)
    for i, x in enumerate((130, 1420, 1330)): tuft(s, x, 950, 80, i)

def spring_fish(s):
    # All of them downstream, and in good order.
    stream(s, 470, 940)
    r = random.Random(5)
    tones = [rgb(c) for c in ("#8fa3a8", "#b9946a", "#6f8a92", "#c9a27a", "#7f9a86")]
    for i, (x, y, k) in enumerate(((1240, 590, .7), (980, 570, .62), (720, 580, .7), (470, 600, .66), (1110, 690, .9), (800, 690, 1.0), (480, 710, .95), (1290, 800, 1.0), (980, 820, 1.2), (620, 840, 1.25), (290, 800, 1.0))):
        fish(s, x, y, k, tones[i % 5], r.uniform(-.07, .07)); s.line([(x + 170 * k, y - 14), (x + 230 * k, y - 6), (x + 290 * k, y - 16)], 6, WATER_L)
    # A crab goes too, and carries what is left of its supper.
    s.group([curve([(790, 944), (800, 900), (850, 884), (900, 900), (910, 944), (850, 958)])], rgb("#c9713f"), w=8, drop=12)
    for d in (-1, 1):
        for j in range(3): s.line([(850 + d * 50, 930 + j * 6), (850 + d * (84 + j * 8), 920 + j * 16), (850 + d * (96 + j * 6), 950 + j * 10)], 7)
        s.group([oval(850 + d * 78, 890, 24, 18)], rgb("#c9713f"), w=7, drop=6); s.group([oval(850 + d * 18, 884, 8, 10)], INK, w=0, dark=0, light=0)
    for i, x in enumerate((70, 1470, 1390)): tuft(s, x, 960, 80, i + 2)

def spring_drawer(s):
    # Seven of them in the lowest drawer, each wider than the one before.
    s.group([[(170, 420), (1370, 420), (1370, 560), (170, 560)]], WOOD_D, drop=16)
    for x in (190, 590, 990): s.group([[(x, 436), (x + 360, 436), (x + 360, 546), (x, 546)]], WOOD, w=8, drop=12); s.group([oval(x + 180, 492, 22, 22)], rgb("#d6b25a"), w=7, drop=5)
    s.group([[(230, 560), (1310, 560), (1450, 830), (90, 830)]], rgb("#4a3527"), w=11, dark=.2, light=0)
    s.group([[(250, 580), (1290, 580), (1400, 806), (140, 806)]], rgb("#d9c7a0"), w=6, dark=.12, light=0, drop=10)
    x = 238
    for i, k in enumerate((.17, .28, .42, .58, .76, .95, 1.1)):
        x += 104 * k; scale(s, x, 730 - k * 36, k, (-.12, .1, -.06, .08, -.1, .05, .1)[i], round(6 + k * 3)); x += 104 * k + 14
    s.group([[(90, 822), (1450, 822), (1440, 954), (100, 954)]], WOOD, drop=22, marks=[([[(90, 822), (1450, 822), (1450, 842), (90, 842)]], WOOD_L)])
    s.group([oval(770, 896, 34, 32)], rgb("#d6b25a"), w=9, drop=8); s.group([oval(770, 896, 13, 12)], INK, w=0, dark=0, light=0)

ALL = {f.__name__: f for f in (spring_scale, spring_fish, spring_drawer)}
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        s = Sheet(); ALL[name](s)
        im = s.im.resize((768, 512), Image.LANCZOS)
        im = im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()); im.save(OUT + name + ".png", optimize=True); print(name, im.size)
