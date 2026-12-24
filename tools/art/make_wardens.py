"""Draws the sword puppets and the spirits that shared one swordsman's figure (assets/art/battle/<enemy id>.png, two by two:
idle, attack, hit, guard, looking left). One puppet and one spirit are drawn here, each dressed by its line in PUPPETS
or SPIRITS. Same manner as make_beasts.py. Run from the project root: python tools/art/make_wardens.py [id ...]"""
import math, random, sys
from PIL import Image, ImageChops, ImageDraw
from make_beasts import Sheet, tube, curve, oval, rgb, mix, cracks, INK, OUT

STEEL, STEEL_L = rgb("#c3ccd0"), rgb("#eef3f3")

def sword(s, p, a, k=1.0, blade=STEEL, hilt=rgb("#6b5030"), broken=False, w=7):
    """A straight sword held at p, its point at the angle a (degrees)."""
    c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); f = lambda u, v: (p[0] + (u * c - v * q) * k, p[1] + (u * q + v * c) * k)
    if broken: s.group([[f(30, -19), f(190, -17), f(214, 2), f(196, 4), f(208, 17), f(30, 19)]], blade, w=w, drop=10)
    else: s.group([[f(30, -19), f(330, -14), f(376, 0), f(330, 14), f(30, 19)]], blade, w=w, drop=10)
    s.line([f(40, 0), f(120, 0), f(190 if broken else 320, 0)], 5 * k, mix(blade, INK, .3), taper=False)
    s.group([[f(12, -46), f(32, -40), f(32, 40), f(12, 46)]], hilt, w=w, drop=6); s.group([tube([f(14, 0), f(-66, 0)], [12 * k, 12 * k])], mix(hilt, INK, .35), w=w, drop=6); s.group([oval(*f(-76, 0), 15 * k, 15 * k)], hilt, w=w, drop=5)

# --- 剑傀 ---------------------------------------------------------------------------------------------------------
def puppet(pose, metal, far, limb, cloth, core, head="round", back=0, rust=None, ring=False, wrapped=False, blank=False):
    s = {"idle": Sheet(), "attack": Sheet(-8, .92, (60, 0)), "hit": Sheet(12, .92, (0, 0)), "guard": Sheet(0, (1.02, .96))}[pose]
    metal, far, limb, cloth, core = (rgb(c) for c in (metal, far, limb, cloth, core)); light = mix(core, (255, 255, 255), .72); blade = mix(cloth, metal, .3) if wrapped else STEEL
    s.glow(780, 460, 270, core, 40)
    if ring:
        d = ImageDraw.Draw(s.im)
        for r, w, step in ((372, 12, 60), (318, 6, 45)):
            for a in range(0, 360, step): x, y = s.t((780, 440)); d.arc([x - r, y - r, x + r, y + r], a, a + step - 14, fill=core + (235,), width=w)
    for i in range(back): sword(s, (900 + i * 46, 420 - i * 10), -52 - i * 15 if i % 2 else -74 + i * 6, .92, mix(STEEL, metal, .35), broken=i % 3 == 1)
    arms = {"idle": ([(620, 400), (520, 540), (500, 690)], [(930, 400), (1030, 540), (1020, 690)]), "attack": ([(620, 390), (450, 370), (300, 420)], [(930, 400), (1070, 470), (1160, 570)]),
        "hit": ([(620, 400), (490, 330), (430, 210)], [(930, 400), (1080, 350), (1170, 250)]), "guard": ([(620, 410), (500, 520), (610, 610)], [(930, 410), (1000, 560), (820, 640)])}[pose]
    def member(p, colour, w):
        for a, b in ((p[0], p[1]), (p[1], p[2])): s.group([tube([a, b], [w, w * .8])], colour, w=8); s.group([oval((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, w * 1.02, w * .7)], metal, w=7, drop=10)
        for q in p[:2]: s.group([oval(q[0], q[1], w * .9, w * .9)], far, w=8, dark=.4); s.group([oval(q[0], q[1], w * .3, w * .3)], INK, w=0, dark=0, light=0)
        if len(p) > 2 and p[2][1] < 860: s.group([oval(p[2][0], p[2][1], w * .82, w * .82)], limb, w=8, drop=10)
    member(arms[1], far, 38)
    for x0, y0, x1, x2, tone, w in ((860, 640, 900, 890, far, 46), (700, 640, 670, 650, limb, 50)):
        member([(x0, y0), (x1, 770), (x2, 900)], tone, w); s.group([[(x2 - 80, 944), (x2 - 44, 892), (x2 + 46, 892), (x2 + 60, 944)]], metal, drop=16)
    # Skirts of plate over cloth.
    s.group([[(636, 600), (924, 600), (966, 760), (900, 738), (850, 784), (780, 740), (706, 786), (664, 736), (606, 758)]], cloth, drop=20)
    for x in (640, 736, 832): s.group([[(x, 604), (x + 88, 604), (x + 96, 690), (x + 46, 716), (x - 6, 690)]], metal, w=7, drop=14)
    chest = curve([(610, 350), (760, 310), (940, 350), (956, 460), (890, 612), (770, 636), (664, 612), (600, 460)])
    s.group([chest], metal, drop=44, marks=[([tube([(600, 560), (780, 588), (960, 550)], [15, 15, 15])], far), ([tube([(690, 330), (650, 440), (690, 560)], [7, 7, 7]), tube([(870, 330), (916, 440), (870, 560)], [7, 7, 7])], far)])
    if rust:
        r = random.Random(7)
        for i in range(9): x, y = r.uniform(650, 900), r.uniform(370, 590); s.group([curve([(x - r.uniform(14, 34), y), (x, y - r.uniform(10, 24)), (x + r.uniform(14, 34), y + 4), (x + 6, y + r.uniform(12, 26))])], rgb(rust), w=0, dark=.1, light=0)
        cracks(s, 860, 430, 5, INK, 3, 100)
    s.glow(770, 470, 90, core, 200); s.group([oval(770, 470, 48, 48)], light, w=9, dark=.15)
    if blank: s.group([oval(770, 470, 30, 30)], mix(core, (255, 255, 255), .4), w=0, dark=0, light=0); s.line([(752, 486), (776, 456), (790, 450)], 7, (255, 255, 255))
    else: s.group([[(770, 434), (780, 462), (776, 506), (764, 506), (760, 462)]], core, w=0, dark=0, light=0)
    for x, d in ((612, -1), (936, 1)): s.group([curve([(x - 74, 402), (x - 50, 336), (x + 10, 318), (x + 64, 348), (x + 72, 410), (x, 392)])], metal, drop=16)
    hx, hy = 752, 212 + (32 if pose == "guard" else 0)
    s.group([tube([(hx + 26, hy + 110), (hx + 24, hy + 60)], [34, 32])], far)
    skull = [(hx - 88, hy - 14), (hx - 58, hy - 88), (hx + 30, hy - 104), (hx + 96, hy - 50), (hx + 92, hy + 40), (hx + 34, hy + 92), (hx - 44, hy + 84), (hx - 84, hy + 40)]
    s.group([curve(skull)], rgb("#f3f0e8") if blank else metal, drop=26)
    if blank:
        # Nothing on it: one sees there what one brings along.
        s.line([(hx + 34, hy - 96), (hx + 20, hy - 20), (hx + 36, hy + 80)], 5, mix(core, INK, .3)); s.glow(hx - 26, hy + 2, 50, core, 90)
        if pose == "hit": cracks(s, hx - 20, hy, 3, INK, 4, 70)
    else:
        s.group([[(hx - 90, hy - 26), (hx + 34, hy - 34), (hx + 30, hy + 12), (hx - 86, hy + 16)]], INK, w=6, dark=0, light=0)
        if pose == "hit": s.line([(hx - 60, hy - 8), (hx - 30, hy - 4), (hx, hy - 12)], 8, core)
        else:
            for x in (hx - 56, hx - 2): s.glow(x, hy - 8, 34, core, 220); s.group([oval(x, hy - 8, 15, 8)], light, w=0, dark=0, light=0)
        for i in range(3): s.line([(hx - 60 + i * 26, hy + 42), (hx - 60 + i * 26, hy + 72)], 7, mix(metal, INK, .55), taper=False)
        s.line([(hx + 40, hy - 100), (hx + 50, hy - 10), (hx + 38, hy + 88)], 6, far)
    if head == "crest": s.group([curve([(hx - 40, hy - 92), (hx - 10, hy - 184), (hx + 70, hy - 196), (hx + 150, hy - 130), (hx + 90, hy - 128), (hx + 50, hy - 84)])], cloth, drop=14)
    if head == "plumes":
        s.group([[(hx - 34, hy - 96), (hx - 20, hy - 146), (hx + 14, hy - 122), (hx + 40, hy - 150), (hx + 72, hy - 92)]], rgb("#f1dc94"), w=8, drop=8)
    if head == "plumes":
        for k, x in enumerate((hx + 6, hx + 44)):
            q = [(x, hy - 110), (x + 34, hy - 176 - k * 8), (x + 130, hy - 190 + k * 18), (x + 230, hy - 96 + k * 40)]
            s.group([tube(q, [8, 13, 13, 3])], cloth, w=7, drop=6)
            for t in (.35, .5, .65, .8): u = q[1][0] + (q[3][0] - q[1][0]) * t; v = q[1][1] + (q[3][1] - q[1][1]) * t * t; s.group([oval(u, v - 6, 7, 5)], rgb("#f1dc94"), w=0, dark=0, light=0)
    if head == "spike": s.group([[(hx - 10, hy - 98), (hx + 14, hy - 206), (hx + 42, hy - 98)]], metal, drop=10); s.group([oval(hx + 16, hy - 100, 36, 13)], far, w=7, drop=5)
    if head == "wraps":
        for y in (-70, -44, 34, 62): s.line([(hx - 84, hy + y + 8), (hx, hy + y), (hx + 90, hy + y + 12)], 20, cloth, taper=False)
        s.group([tube([(hx + 86, hy + 20), (hx + 160, hy + 40), (hx + 200, hy + 110)], [15, 12, 5])], cloth, w=7, drop=8)
    hand = arms[0][2]; aim = {"idle": 126, "attack": 176, "hit": -168, "guard": -112}[pose]
    sword(s, hand, aim, 1.02, blade, metal)
    if wrapped:
        c, q = math.cos(math.radians(aim)), math.sin(math.radians(aim))
        for u in range(60, 330, 42): s.line([(hand[0] + c * u - q * 20, hand[1] + q * u + c * 20), (hand[0] + c * (u + 26) + q * 20, hand[1] + q * (u + 26) - c * 20)], 7, mix(cloth, INK, .45), taper=False)
    member(arms[0], limb, 43)
    if pose == "attack": s.line([(60, 250), (24, 420), (90, 600)], 20, light); s.line([(130, 300), (104, 420), (150, 540)], 10, core)
    if pose == "hit":
        for x, y in ((470, 520), (560, 250), (1040, 560), (980, 240)): s.group([[(x, y - 20), (x + 20, y), (x + 4, y + 18), (x - 16, y + 4)]], metal, w=6, drop=5)
    return s.im

PUPPETS = {
    "jianya_bronze": dict(metal="#b0834a", far="#6e4c2e", limb="#8b5f3a", cloth="#5f7a6a", core="#f0a63c"),
    "jianya_silver": dict(metal="#b9c4cc", far="#66737f", limb="#8794a0", cloth="#3f5f8c", core="#6cc0f2", head="crest"),
    "jianya_gold": dict(metal="#dcae4c", far="#8c6526", limb="#b2843a", cloth="#8c2f38", core="#ff6a4a", head="plumes"),
    "jian_kui": dict(metal="#8d6a5c", far="#543c3a", limb="#6d4d46", cloth="#a2546a", core="#ff8f7a", head="spike", rust="#c06a3c", back=1),
    "wanjian_kui": dict(metal="#6f7a80", far="#3f484f", limb="#55606a", cloth="#4a4a5c", core="#a9d5e6", head="spike", back=5),
    "cangfeng_kui": dict(metal="#7a6f64", far="#453d3a", limb="#5a504a", cloth="#cdbd9c", core="#e8d08a", head="wraps", wrapped=True),
    "wuxiang_kui": dict(metal="#dfe3e0", far="#9aa5a8", limb="#c2cbca", cloth="#6a7f94", core="#9fd8e6", blank=True),
    "zhenji_kui": dict(metal="#6f8f86", far="#3e5650", limb="#557069", cloth="#39506a", core="#5fe3c8", head="spike", ring=True)}

# --- 剑灵、阴魂 -----------------------------------------------------------------------------------------------------
def spirit(pose, robe, trim, skin, fire, hair="#2b3242", head="hair", swords=0, arm="sword", ring=False, beard=False, weeds=False, armour=None, hollow=False, thin=.94):
    s = {"idle": Sheet(), "attack": Sheet(-10, .93, (50, 0)), "hit": Sheet(13, .92, (20, 0)), "guard": Sheet(0, (1.02, .96))}[pose]
    robe, trim, skin, fire, hair = (rgb(c) for c in (robe, trim, skin, fire, hair)); dark = mix(robe, INK, .38); pale = mix(fire, (255, 255, 255), .7); ghost = mix(STEEL, fire, .4)
    s.glow(770, 520, 380, fire, 46)
    if ring:
        d = ImageDraw.Draw(s.im)
        for r, w, step in ((390, 11, 45), (330, 6, 30)):
            for a in range(0, 360, step): x, y = s.t((770, 460)); d.arc([x - r, y - r, x + r, y + r], a, a + step - 12, fill=fire + (230,), width=w)
    # Swords that follow of themselves.
    for i in range(swords):
        a = -90 + (i - (swords - 1) / 2) * (24 if pose != "attack" else 9); base = (840 + math.cos(math.radians(a)) * 190, 400 + math.sin(math.radians(a)) * 150)
        if pose == "attack": base = (560 + (i % 2) * 120, 200 + i * 86); a = 176
        s.glow(base[0], base[1], 60, fire, 90); sword(s, base, a, .62, ghost, mix(fire, INK, .35), broken=hollow and i % 2 == 0)
    hands = {"idle": ((540, 590), (990, 640)), "attack": ((350, 410), (640, 560)), "hit": ((470, 300), (1080, 330)), "guard": ((600, 520), (740, 600))}[pose]
    def sleeve(shoulder, hand, colour, sway):
        mid = ((shoulder[0] + hand[0]) / 2 + sway, (shoulder[1] + hand[1]) / 2 + 34); x, y = hand
        s.group([tube([shoulder, mid, hand], [54, 62, 44]), curve([(mid[0] - 56, mid[1] + 6), (x - 34, y), (x + 36, y + 8), (x + 46, y + 110), (x + 14, y + 180), (x - 6, y + 132), (x - 34, y + 196), (mid[0] + 30, mid[1] + 130)])], colour, marks=[([curve([(x - 52, y - 40), (x - 18, y - 36), (x + 10, y + 100), (x - 30, y + 204), (x - 66, y + 110)])], trim)])
        if armour: s.group([curve([(shoulder[0] - 70, shoulder[1] + 24), (shoulder[0] - 46, shoulder[1] - 50), (shoulder[0] + 24, shoulder[1] - 56), (shoulder[0] + 66, shoulder[1] + 14), (shoulder[0], shoulder[1] + 44)])], rgb(armour), drop=14)
    def fist(q): s.group([oval(q[0], q[1], 27, 24)], skin, w=7, drop=8)
    sleeve((900, 420), hands[1], dark, 34)
    if pose != "guard": fist(hands[1])
    s.group([curve([(640, 390), (770, 340), (900, 390), (936, 560), (960, 730), (1010, 880), (930, 852), (890, 960), (820, 868), (760, 984), (700, 866), (620, 950), (610, 850), (540, 880), (600, 720), (616, 550)])], robe, drop=46,
        marks=[([[(712, 340), (764, 356), (700, 640), (650, 620)]], trim), ([[(780, 356), (828, 344), (740, 640), (694, 640)]], mix(trim, (255, 255, 255), .45))])
    if armour:
        plate = rgb(armour)
        s.group([curve([(646, 396), (770, 356), (896, 396), (912, 520), (880, 600), (770, 620), (656, 600), (628, 510)])], plate, drop=26, marks=[([[(620, 440 + i * 46), (920, 440 + i * 46), (920, 450 + i * 46), (620, 450 + i * 46)]], mix(plate, INK, .4)) for i in range(4)] + [([[(650 + i * 46, 380), (658 + i * 46, 380), (658 + i * 46, 620), (650 + i * 46, 620)]], mix(plate, INK, .4)) for i in range(6)])
        for x in (640, 730, 820): s.group([[(x, 640), (x + 82, 636), (x + 90, 760), (x + 40, 786), (x - 6, 762)]], plate, w=7, drop=12)
    s.group([[(612, 600), (942, 590), (948, 642), (608, 654)]], mix(trim, INK, .5), drop=12); s.group([oval(706, 624, 25, 25)], pale, w=7, drop=8)
    for q in (((690, 690), (672, 780), (690, 880)), ((820, 690), (838, 780), (822, 870)), ((890, 690), (912, 780), (930, 840))):
        if not armour: s.line(list(q), 7, dark)
    hx, hy = 762, 238 + (26 if pose == "guard" else 0)
    if head in ("hair", "crown", "weeds"):
        for k, sway in ((0, 0), (1, 34), (2, 66)): s.group([tube([(hx + 50, hy - 50 + k * 26), (hx + 140 + sway, hy + 6 + k * 46), (hx + 190 + sway, hy - 24 + k * 78)], [30, 21, 4])], hair, w=7)
    s.group([tube([(hx + 12, hy + 128), (hx + 10, hy + 76)], [30, 28])], mix(skin, INK, .25))
    if hollow: s.group([curve([(hx - 78, hy - 30), (hx - 36, hy - 88), (hx + 46, hy - 88), (hx + 84, hy - 26), (hx + 60, hy + 60), (hx + 10, hy + 104), (hx - 50, hy + 74)])], rgb("#1f2230"), dark=0, light=0)
    else: s.group([curve([(hx - 88, hy - 34), (hx - 40, hy - 94), (hx + 48, hy - 94), (hx + 88, hy - 30), (hx + 72, hy + 46), (hx + 18, hy + 108), (hx - 28, hy + 104), (hx - 72, hy + 44)])], skin, drop=26)
    if head in ("hair", "crown"):
        s.group([curve([(hx - 94, hy - 16), (hx - 88, hy - 84), (hx - 20, hy - 126), (hx + 66, hy - 116), (hx + 112, hy - 50), (hx + 104, hy + 40), (hx + 74, hy + 60), (hx + 66, hy - 20), (hx + 10, hy - 62), (hx - 50, hy - 56)])], hair, drop=14)
        s.group([oval(hx + 26, hy - 138, 36, 32)], hair, w=8, drop=8)
    if head == "crown": s.line([(hx - 44, hy - 150), (hx + 28, hy - 156), (hx + 104, hy - 164)], 13, trim, taper=False); s.group([curve([(hx - 16, hy - 118), (hx - 18, hy - 172), (hx + 10, hy - 204), (hx + 48, hy - 204), (hx + 72, hy - 170), (hx + 70, hy - 118)], n=6)], pale, w=8, drop=12, marks=[([[(hx + 20, hy - 210), (hx + 34, hy - 210), (hx + 34, hy - 110), (hx + 20, hy - 110)]], mix(fire, INK, .2))])
    if head == "weeds":
        s.group([curve([(hx - 92, hy + 10), (hx - 96, hy - 70), (hx - 30, hy - 118), (hx + 60, hy - 114), (hx + 108, hy - 40), (hx + 112, hy + 100), (hx + 74, hy + 60), (hx + 60, hy - 10), (hx + 6, hy - 30), (hx - 30, hy + 4), (hx - 56, hy - 34), (hx - 70, hy + 60)])], hair, drop=14)
        for i, x in enumerate((-70, -20, 60, 104)): s.group([tube([(hx + x, hy - 40), (hx + x - 14, hy + 40), (hx + x + 6, hy + 110 + i * 14)], [9, 8, 3])], rgb("#5f8a58"), w=6, drop=5)
    if head == "hood": s.group([curve([(hx - 70, hy - 46), (hx - 50, hy - 116), (hx + 20, hy - 146), (hx + 104, hy - 96), (hx + 136, hy + 20), (hx + 110, hy + 130), (hx + 60, hy + 120), (hx + 78, hy + 20), (hx + 44, hy - 58), (hx - 20, hy - 70)])], robe, drop=20)
    if head == "helm":
        s.group([curve([(hx - 96, hy - 20), (hx - 80, hy - 90), (hx, hy - 132), (hx + 80, hy - 96), (hx + 104, hy - 20), (hx + 96, hy + 70), (hx + 62, hy + 74), (hx + 60, hy - 20), (hx, hy - 34)])], rgb(armour or "#7d8790"), drop=18)
        s.group([[(hx - 8, hy - 126), (hx + 2, hy - 176), (hx + 16, hy - 126)]], rgb(armour or "#7d8790"), w=8, drop=6); s.group([curve([(hx + 2, hy - 170), (hx + 60, hy - 226), (hx + 150, hy - 196), (hx + 196, hy - 120), (hx + 120, hy - 150), (hx + 60, hy - 150)])], trim, drop=12)
        s.line([(hx - 92, hy - 26), (hx, hy - 42), (hx + 62, hy - 26)], 12, mix(rgb(armour or "#7d8790"), INK, .4), taper=False)
    for x in (hx - 50, hx + 10):
        if pose == "hit": s.line([(x - 20, hy - 6), (x + 2, hy + 8), (x + 22, hy - 8)], 9, pale if hollow else INK)
        else: s.glow(x, hy, 36, fire, 190); s.group([curve([(x - 24, hy + 2), (x, hy - 14), (x + 24, hy + 4), (x + 2, hy + 14)])], pale, w=5, dark=0, light=0)
    if not hollow:
        s.line([(hx - 40, hy + 62), (hx - 14, hy + 58), (hx + 12, hy + 66)], 7) if pose not in ("attack", "hit") else s.group([oval(hx - 14, hy + 64, 20, 22 if pose == "attack" else 13)], INK, w=0, dark=0, light=0)
    if beard:
        for k in (-2, -1, 0, 1, 2): s.line([(hx - 8 + k * 13, hy + 90), (hx - 14 + k * 20, hy + 160), (hx - 2 + k * 13, hy + 240 - abs(k) * 30)], 11, hair)
    aim = {"idle": 118, "attack": 178, "hit": -166, "guard": -116}[pose]; hand = hands[0]
    if arm == "sword": sword(s, hand, aim, 1.0, ghost, mix(fire, INK, .4))
    elif arm == "spear":
        a = {"idle": -92, "attack": 174, "hit": -160, "guard": -118}[pose]; c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); f = lambda u, v: (hand[0] + u * c - v * q, hand[1] + u * q + v * c)
        s.group([tube([f(-280, 0), f(250, 0)], [11, 10])], rgb("#5a4438"), w=7, drop=6); s.group([[f(240, -12), f(270, -32), f(390, 0), f(270, 32), f(240, 12)]], ghost, w=7, drop=8); s.group([curve([f(236, 0), f(210, 40), f(170, 60), f(196, 16)])], trim, w=6, drop=6)
    elif arm == "claw":
        for k in (-1, 0, 1): s.group([tube([(hand[0] - 8, hand[1] + k * 12), (hand[0] - 62, hand[1] + k * 28 + 10)], [10, 4])], skin, w=6, drop=5)
    elif arm == "fire":
        x, y = hand[0] - 50, hand[1] - 60; s.glow(x, y, 120, fire, 170); s.group([curve([(x, y - 100), (x + 28, y - 40), (x + 40, y + 6), (x, y + 38), (x - 40, y + 6), (x - 18, y - 30)])], fire, w=7, drop=8); s.group([curve([(x + 3, y - 44), (x + 17, y), (x, y + 22), (x - 17, y + 2)])], pale, w=0, dark=0, light=0)
    sleeve((668, 424), hand, robe, 10); fist(hand)
    if pose == "attack":
        for k in (0, 1): s.line([(260, 260 + k * 60), (110, 330 + k * 60), (50, 470 + k * 60)], 15 - k * 5, pale if k == 0 else fire)
    if weeds:
        for x, y in ((600, 700), (720, 780), (870, 700), (560, 640)): s.group([tube([(x, y), (x + 18, y + 60), (x - 6, y + 130)], [9, 8, 3])], rgb("#5f8a58"), w=6, drop=5)
        for x, y in ((520, 860), (960, 820), (660, 960), (1040, 700)): s.group([curve([(x, y - 22), (x + 12, y + 4), (x, y + 16), (x - 12, y + 4)])], rgb("#a9d8dc"), w=5, drop=4)
    for x, y, r in ((560, 930, 15), (1040, 800, 12), (1080, 700, 8), (640, 1000, 10), (940, 990, 13)): s.glow(x, y, r * 4, fire, 150); s.group([oval(x, y, r, r)], pale, w=0, dark=0, light=0)
    im, h = s.im, s.im.height; top = int(255 * thin)
    fade = Image.new("L", (1, h)); fade.putdata([int(top if y < h * .6 else top - (top - 32) * min(1, (y / h - .6) / .34)) for y in range(h)])
    im.putalpha(ImageChops.multiply(im.getchannel("A"), fade.resize(im.size))); return im

SPIRITS = {
    "jian_ling": dict(robe="#6f9fc0", trim="#cfe6ee", skin="#d9ecef", fire="#7fd0ff", hair="#4a6a8c", swords=1),
    "jianling_head": dict(robe="#3f6fa8", trim="#e2edf4", skin="#dcebf2", fire="#5fb8ff", hair="#26406a", head="crown", swords=5),
    "jianya_spirit": dict(robe="#5d8f7a", trim="#e4efdc", skin="#dcead9", fire="#8df0b8", hair="#e4ebe2", beard=True, swords=2),
    "jianzhong_yi": dict(robe="#565a72", trim="#8f94ab", skin="#9aa0b8", fire="#b9a6ff", head="hood", swords=5, hollow=True),
    "wanjian_ling": dict(robe="#d8bf7a", trim="#fff4d2", skin="#f7ecd2", fire="#ffd66a", hair="#8a6a34", head="crown", swords=3),
    "gu_jiangling": dict(robe="#6a3a40", trim="#c04a42", skin="#c9c2b8", fire="#ff8a5c", head="helm", arm="spear", armour="#8a7448"),
    "yin_bing": dict(robe="#46524e", trim="#7a4a44", skin="#a9bda8", fire="#9fe38a", head="helm", arm="spear", armour="#5c6a68"),
    "zhenshu_ling": dict(robe="#54488c", trim="#d6cdf4", skin="#d9d3ee", fire="#a78bff", hair="#e6e2f2", beard=True, ring=True, arm="fire"),
    "can_nian": dict(robe="#5f6f68", trim="#c8c4a4", skin="#c9d2bf", fire="#d8e07a", hair="#c9ccc2", beard=True, arm="fire", thin=.84),
    "shui_gui": dict(robe="#3f6660", trim="#7f9a86", skin="#9dbfae", fire="#6fe0c0", hair="#20332f", head="weeds", arm="claw", weeds=True)}

ALL = {**{k: (puppet, v) for k, v in PUPPETS.items()}, **{k: (spirit, v) for k, v in SPIRITS.items()}}
if __name__ == "__main__":
    for name in sys.argv[1:] or ALL:
        draw, looks = ALL[name]; sheet = Image.new("RGBA", (1536, 1024))
        for i, pose in enumerate(("idle", "attack", "hit", "guard")): sheet.paste(draw(pose, **looks).resize((768, 512), Image.LANCZOS), ((i % 2) * 768, (i // 2) * 512))
        sheet.save(OUT + name + ".png", optimize=True); print(name, flush=True)
