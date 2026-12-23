"""Two places entered from the road (scenes.json storm_smith, river_niche): the broken temple on 松风岭 where
somebody holds a sword up to the thunder, and the stone niche at the foot of the steps under the stream of
落霞谷. All of it is drawn here; what matters keeps to the upper half, over the scroll. Run from the project
root: python tools/art/make_shelters.py [temple|niche]"""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter

W, H, S = 1920, 1080, 2
INK = (22, 26, 36, 255)

def px(points):
    return [(x * S, y * S) for x, y in points]

def curve(points, steps=14):
    """A smooth closed outline through the points (Catmull-Rom)."""
    out, n = [], len(points)
    for i in range(n):
        a, b, c, d = points[i - 1], points[i], points[(i + 1) % n], points[(i + 2) % n]
        for k in range(steps):
            t = k / steps
            out.append(tuple(.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    return out

class Sheet:
    def __init__(self, top, bottom, seed):
        small = Image.new("RGB", (1, H))
        for y in range(H):
            t = y / H
            small.putpixel((0, y), tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
        self.im = small.resize((W * S, H * S)).convert("RGBA")
        self.rnd = random.Random(seed)

    @property
    def d(self):
        return ImageDraw.Draw(self.im)

    def poly(self, points, fill, width=4, round_=False, ink=INK):
        line = px(curve(points) if round_ else points)
        self.d.polygon(line, fill=fill)
        if width:
            self.d.line(line + line[:2], fill=ink, width=width * S, joint="curve")

    def line(self, points, fill=INK, width=3):
        self.d.line(px(points), fill=fill, width=width * S, joint="curve")

    def glow(self, points, colour, blur):
        lay = Image.new("RGBA", self.im.size, colour[:3] + (0,))
        ImageDraw.Draw(lay).polygon(px(points), fill=colour)
        self.im.alpha_composite(lay.filter(ImageFilter.GaussianBlur(blur * S)))

    def disc(self, x, y, rx, ry, colour, blur):
        self.glow([(x + rx * math.cos(math.tau * i / 40), y + ry * math.sin(math.tau * i / 40)) for i in range(40)], colour, blur)

    def oval(self, x, y, rx, ry, fill, width=4):
        box = [(x - rx) * S, (y - ry) * S, (x + rx) * S, (y + ry) * S]
        self.d.ellipse(box, fill=fill, outline=INK if width else None, width=width * S)

    def save(self, name):
        self.im.convert("RGB").resize((W, H), Image.LANCZOS).save("assets/art/scenes/%s.png" % name, optimize=True)

def temple():
    s = Sheet((52, 60, 80), (34, 36, 50), 7); r = s.rnd
    # The back wall: plaster over boards, stained, fallen away low down.
    s.poly([(0, 150), (W, 150), (W, 640), (0, 640)], (92, 92, 104, 255), 0)
    for x in range(-40, W, 150):
        s.line([(x, 150), (x + r.randint(-4, 4), 640)], (72, 74, 88, 255), 3)
    for x, y, w, h in [(250, 520, 210, 110), (1480, 470, 240, 130), (1180, 560, 170, 80), (640, 560, 150, 70)]:
        s.poly([(x + w * .5 * math.cos(a) * r.uniform(.8, 1.1), y + h * .5 * math.sin(a) * r.uniform(.8, 1.1)) for a in [math.tau * i / 9 for i in range(9)]], (70, 58, 54, 255), 3, True)
        for k in range(3):
            s.line([(x - w * .32, y - h * .2 + k * h * .2), (x + w * .32, y - h * .2 + k * h * .2)], (48, 40, 42, 255), 2)
    # The hole in the roof and the sky in it.
    hole = [(770, -20), (742, 40), (790, 70), (776, 118), (850, 104), (902, 150), (964, 122), (1040, 146), (1070, 98), (1142, 112), (1126, 50), (1176, -20)]
    s.poly([(-20, -20), (W + 20, -20), (W + 20, 170), (-20, 170)], (46, 40, 46, 255), 0)
    for x in range(-60, W + 60, 96):
        s.poly([(x, -20), (x + 60, -20), (x + 48, 168), (x - 6, 168)], (62, 52, 54, 255), 3)
    s.poly([(-20, 150), (W + 20, 150), (W + 20, 192), (-20, 192)], (92, 58, 50, 255), 4)
    s.poly(hole, (128, 152, 190, 255), 5)
    s.glow([(800, -20), (1140, -20), (1100, 60), (850, 60)], (222, 236, 255, 190), 26)
    for a, b in [((740, 60), (842, 186)), ((1150, 40), (1088, 190)), ((910, 150), (884, 214))]:
        w = 13
        s.poly([(a[0] - w, a[1]), (a[0] + w, a[1] - 6), (b[0] + w, b[1] - 8), (b[0] - 3, b[1] + 8), (b[0] - w, b[1] - 4)], (112, 74, 56, 255), 4)
    # The light that falls through it.
    s.glow([(780, 80), (1130, 80), (1330, 640), (590, 640)], (196, 220, 255, 96), 30)
    # The floor, and the altar that has lost its god.
    s.poly([(-20, 610), (W + 20, 610), (W + 20, H + 20), (-20, H + 20)], (58, 54, 60, 255), 5)
    for k in range(9):
        x = -200 + k * 290
        s.line([(960 + (x - 960) * .62, 612), (x, H)], (44, 42, 50, 255), 3)
    for y in (668, 760, 900):
        s.line([(0, y), (W, y)], (44, 42, 50, 255), 3)
    s.poly([(220, 470), (560, 470), (590, 620), (190, 620)], (110, 98, 96, 255), 5)
    s.poly([(196, 440), (584, 440), (596, 474), (184, 474)], (138, 124, 116, 255), 5)
    # What is left of the thunder god: the skirt of the statue, one hand with its drum hammer.
    s.poly([(296, 440), (306, 344), (340, 282), (372, 296), (394, 270), (426, 300), (456, 290), (478, 352), (490, 440)], (150, 92, 74, 255), 5)
    for a, b in [((340, 330), (330, 438)), ((392, 312), (392, 438)), ((446, 336), (456, 438))]:
        s.line([a, b], (104, 60, 54, 255), 4)
    s.poly([(306, 372), (482, 372), (484, 396), (304, 396)], (190, 150, 84, 255), 4)
    s.poly([(474, 360), (528, 330), (546, 352), (486, 392)], (150, 92, 74, 255), 5)
    s.line([(530, 372), (566, 296)], INK, 17); s.line([(530, 372), (566, 296)], (120, 82, 58, 255), 9)
    s.oval(570, 284, 30, 22, (176, 142, 84, 255), 5)
    for x, y, w in [(168, 612, 46), (610, 616, 34), (660, 632, 22)]:
        s.poly([(x - w, y + 8), (x - w * .5, y - w * .6), (x + w * .4, y - w * .5), (x + w, y + 8)], (150, 92, 74, 255), 4, True)
    # Pillars, their paint gone in places.
    for x in (84, 1330, 1800):
        s.poly([(x - 36, 188), (x + 36, 188), (x + 38, 640), (x - 38, 640)], (142, 62, 54, 255), 5)
        s.poly([(x + 10, 192), (x + 33, 192), (x + 35, 636), (x + 10, 636)], (108, 46, 46, 255), 0)
        s.poly([(x - 52, 626), (x + 52, 626), (x + 60, 666), (x - 60, 666)], (120, 116, 120, 255), 5)
        s.poly([(x - 30, 330 + x % 90), (x - 6, 320 + x % 90), (x + 2, 392 + x % 90), (x - 26, 410 + x % 90)], (170, 150, 132, 255), 3)
    # A line hung with finished blades, and the fire to dry by.
    s.line([(1330, 330), (1560, 352), (1800, 326)], (70, 56, 50, 255), 5)
    for x, n in [(1420, 118), (1500, 96), (1600, 130), (1690, 104)]:
        y = 345
        s.line([(x, y - 4), (x, y + 20)], (184, 164, 120, 255), 3)
        s.poly([(x - 7, y + 20), (x + 7, y + 20), (x + 7, y + 44), (x - 7, y + 44)], (92, 62, 52, 255), 3)
        s.poly([(x - 17, y + 44), (x + 17, y + 44), (x + 14, y + 52), (x - 14, y + 52)], (184, 148, 80, 255), 3)
        s.poly([(x - 8, y + 52), (x + 8, y + 52), (x + 6, y + 44 + n), (x, y + 60 + n), (x - 6, y + 44 + n)], (196, 214, 226, 255), 3)
        s.line([(x + 1, y + 56), (x + 1, y + 44 + n)], (120, 146, 170, 255), 2)
    s.disc(1560, 560, 250, 150, (255, 156, 70, 110), 46)
    s.poly([(1450, 560), (1670, 560), (1636, 640), (1484, 640)], (66, 62, 72, 255), 5)
    s.oval(1560, 560, 110, 24, (44, 36, 40, 255), 5)
    for x, h, w, c in [(1560, 150, 74, (232, 108, 50, 255)), (1512, 96, 46, (240, 134, 56, 255)), (1612, 104, 46, (240, 134, 56, 255)), (1562, 92, 40, (254, 208, 104, 255))]:
        s.poly([(x - w * .5, 562), (x - w * .52, 562 - h * .4), (x - w * .1, 562 - h * .62), (x + w * .04, 562 - h), (x + w * .36, 562 - h * .5), (x + w * .5, 562 - h * .2), (x + w * .42, 564)], c, 4 if c[2] < 100 else 0, True)
    # The one who stands on the millstone, back to the door, sleeve burnt short, sword up.
    s.oval(950, 616, 176, 40, (122, 122, 130, 255), 5)
    s.poly([(774, 616), (1126, 616), (1118, 662), (782, 662)], (92, 92, 102, 255), 5)
    s.oval(950, 612, 170, 34, (140, 142, 150, 255), 4)
    for q in range(8):
        a = math.tau * q / 8
        s.line([(950 + 60 * math.cos(a), 612 + 12 * math.sin(a)), (950 + 150 * math.cos(a), 612 + 30 * math.sin(a))], (66, 66, 78, 255), 5)
    robe, dark, trim = (66, 88, 108, 255), (46, 62, 84, 255), (206, 170, 94, 255)
    for x in (916, 984):
        s.poly([(x - 24, 596), (x + 22, 596), (x + 26, 622), (x - 30, 622)], (40, 36, 44, 255), 4, True)
    s.poly([(880, 398), (1020, 398), (1048, 520), (1062, 604), (1008, 594), (984, 610), (950, 596), (914, 610), (890, 594), (838, 604), (856, 520)], robe, 5)
    s.poly([(980, 402), (1018, 402), (1044, 520), (1058, 600), (1010, 590), (996, 500)], dark, 0)
    for a, b in [((916, 470), (904, 596)), ((956, 480), (952, 590)), ((994, 470), (1006, 590))]:
        s.line([a, b], (34, 46, 66, 255), 4)
    s.poly([(884, 350), (916, 318), (984, 318), (1018, 350), (1022, 446), (878, 446)], robe, 5)
    s.poly([(876, 432), (1024, 432), (1026, 462), (874, 462)], (96, 60, 52, 255), 4)
    s.poly([(936, 460), (962, 460), (968, 540), (950, 552), (932, 540)], (96, 60, 52, 255), 4)
    # The left arm holds the sleeve back; the right goes up with the sword.
    s.poly([(890, 342), (858, 380), (846, 436), (884, 452), (904, 404)], robe, 5, True)
    s.poly([(990, 326), (1034, 256), (1072, 270), (1030, 372)], robe, 5, True)
    s.poly([(1030, 262), (1042, 236), (1060, 246), (1078, 256), (1072, 280)], (58, 46, 48, 255), 4)
    s.poly([(1044, 244), (1058, 186), (1080, 192), (1074, 258)], (222, 182, 148, 255), 5)
    s.oval(1070, 178, 18, 17, (222, 182, 148, 255), 5)
    s.poly([(1066, 196), (1036, 156), (1048, 146), (1080, 186)], (92, 62, 52, 255), 4)
    s.poly([(1018, 166), (1056, 132), (1063, 140), (1025, 174)], trim, 4)
    # Hair stood on end by the thunder, a knot that has come half undone.
    s.poly([(926, 322), (930, 300), (974, 300), (978, 322)], (222, 182, 148, 255), 4)
    hair = [(908, 292), (886, 262), (904, 258), (892, 224), (916, 232), (918, 196), (940, 218), (956, 186), (968, 216), (992, 200), (988, 232), (1012, 232), (996, 260), (1012, 276), (990, 294), (976, 314), (926, 314)]
    s.poly(hair, (44, 40, 52, 255), 5)
    s.poly([(934, 238), (966, 236), (970, 252), (932, 254)], (164, 72, 60, 255), 4)
    for a, b in [((924, 270), (930, 300)), ((950, 266), (950, 302)), ((974, 268), (970, 298))]:
        s.line([a, b], (84, 80, 98, 255), 3)
    # The blade and the bolt that has come down to it.
    blade = [(1032, 156), (1046, 144), (972, 48), (952, 30), (958, 56)]
    s.glow([(1010, 170), (1066, 130), (980, 10), (930, 40)], (206, 232, 255, 230), 22)
    s.poly(blade, (240, 250, 255, 255), 4)
    bolt = [(846, -30), (888, 2), (872, 10), (950, 32), (922, 2), (940, -4), (910, -30)]
    s.glow(bolt, (190, 222, 255, 255), 14)
    s.poly(bolt, (232, 244, 255, 255), 4, ink=(84, 126, 190, 255))
    for path in ([(972, 60), (900, 92), (912, 116), (846, 150)], [(1064, 150), (1120, 176), (1110, 200), (1176, 236)], [(1066, 260), (1112, 330), (1090, 352), (1130, 430)], [(880, 450), (820, 500), (836, 524), (790, 580)]):
        s.line(path, (90, 134, 200, 255), 8); s.line(path, (234, 246, 255, 255), 4)
    # Rain in the light, scorched rings on the floor.
    lay = Image.new("RGBA", s.im.size, (0, 0, 0, 0)); g = ImageDraw.Draw(lay)
    for _ in range(90):
        y = r.uniform(60, 600); x = r.uniform(790 - y * .25, 1120 + y * .28); n = r.uniform(18, 46)
        g.line(px([(x, y), (x - n * .2, y + n)]), fill=(222, 236, 255, r.randint(90, 180)), width=2 * S)
    s.im.alpha_composite(lay)
    for x, y, w in [(720, 690, 70), (1190, 700, 86), (980, 724, 60)]:
        s.oval(x, y, w, w * .22, (38, 34, 42, 255), 0)
        s.oval(x, y, w * .6, w * .12, (62, 54, 58, 255), 0)
    s.save("ridge_temple")

def niche():
    s = Sheet((58, 82, 88), (24, 40, 50), 11); r = s.rnd
    # The hollow: rock behind rock, the nearest dark.
    s.poly([(0, 0), (W, 0), (W, 700), (0, 700)], (82, 108, 110, 255), 0)
    for _ in range(26):
        x, y, w, h = r.uniform(0, W), r.uniform(20, 560), r.uniform(120, 300), r.uniform(60, 150)
        pts = [(x + w * .5 * math.cos(math.tau * i / 7) * r.uniform(.75, 1.1), y + h * .5 * math.sin(math.tau * i / 7) * r.uniform(.75, 1.1)) for i in range(7)]
        s.poly(pts, r.choice([(76, 100, 104, 255), (90, 116, 116, 255), (70, 94, 100, 255)]), 2, ink=(60, 82, 88, 255))
    s.glow([(1180, -20), (1400, -20), (1130, 620), (760, 620)], (226, 246, 222, 120), 36)
    # The arch cut into it, a worn ring over the lintel.
    s.poly([(660, 610), (660, 260), (690, 176), (760, 116), (960, 86), (1160, 116), (1230, 176), (1260, 260), (1260, 610)], (120, 142, 136, 255), 6)
    s.poly([(736, 610), (736, 292), (764, 226), (824, 184), (960, 164), (1096, 184), (1156, 226), (1184, 292), (1184, 610)], (36, 56, 64, 255), 6)
    for a, b in [((690, 330), (736, 336)), ((668, 430), (736, 430)), ((668, 520), (736, 516)), ((1184, 336), (1252, 330)), ((1184, 430), (1258, 430)), ((1184, 516), (1258, 520)), ((820, 184), (790, 122)), ((1100, 184), (1130, 122))]:
        s.line([a, b], (70, 92, 94, 255), 4)
    ring = (74, 98, 98, 255)
    s.d.arc([(924) * S, 98 * S, 996 * S, 156 * S], 150, 395, fill=ring, width=6 * S)
    s.line([(936, 140), (936, 124), (948, 124), (948, 116), (960, 116), (960, 124), (974, 124), (974, 138)], ring, 5)
    # Within: a stone table under silt, the empty censer, what lies at its foot.
    s.disc(960, 400, 180, 150, (150, 196, 178, 74), 40)
    s.poly([(800, 470), (1120, 470), (1146, 520), (774, 520)], (134, 150, 142, 255), 5)
    s.poly([(792, 520), (1128, 520), (1118, 614), (802, 614)], (96, 116, 114, 255), 5)
    bronze, dull = (104, 132, 108, 255), (72, 98, 86, 255)
    for x in (912, 960, 1008):
        s.poly([(x - 11, 446), (x + 11, 446), (x + 7, 486), (x - 7, 486)], dull, 4)
    s.poly([(880, 372), (1040, 372), (1036, 424), (1006, 456), (914, 456), (884, 424)], bronze, 5)
    s.poly([(990, 376), (1036, 376), (1032, 422), (1004, 452), (978, 452)], dull, 0)
    s.poly([(866, 356), (1054, 356), (1054, 378), (866, 378)], (126, 152, 122, 255), 5)
    s.oval(960, 356, 94, 15, (40, 52, 50, 255), 5)
    for m in (-1, 1):
        x = 960 + m * 96
        s.poly([(x - 9, 354), (x - 9, 300), (x + 9, 300), (x + 9, 354)], (126, 152, 122, 255), 4)
        s.poly([(x - 16, 288), (x + 16, 288), (x + 16, 304), (x - 16, 304)], bronze, 4)
    s.line([(906, 404), (930, 392), (950, 408), (972, 392), (994, 408), (1016, 394)], (58, 80, 72, 255), 5)
    # Silt over half of it, running out toward the water.
    s.poly([(610, 640), (680, 590), (772, 566), (850, 540), (900, 512), (990, 516), (1050, 552), (1130, 560), (1230, 600), (1330, 640), (1330, 700), (610, 700)], (128, 118, 92, 255), 5, True)
    s.poly([(700, 606), (800, 574), (900, 534), (980, 532), (1030, 560), (930, 580), (800, 604)], (150, 140, 108, 255), 0, True)
    for x, y, a in [(1064, 536, .2), (1096, 552, -.3), (1036, 552, .5)]:
        c, q = math.cos(a), math.sin(a)
        s.poly([(x + u * c - v * q, y + u * q + v * c) for u, v in [(-16, -4), (-6, -14), (10, -12), (18, 0), (8, 12), (-10, 10)]], (166, 220, 206, 255), 4)
        s.line([(x - 5, y - 9), (x + 2, y + 1), (x + 12, y - 2)], (232, 250, 242, 255), 2)
    s.poly([(884, 520), (946, 502), (952, 518), (890, 537)], (196, 214, 178, 255), 4)
    for k in (.3, .52, .74):
        s.line([(886 + 62 * k, 522 - 18 * k), (890 + 62 * k, 535 - 18 * k)], (118, 142, 116, 255), 3)
    # The steps coming up out of the stream on the left, green with moss.
    for k in range(6):
        x0, y0 = 40 + k * 96, 700 - k * 26
        s.poly([(x0 - 60, y0 - 34), (x0 + 220, y0 - 34), (x0 + 250, y0 + 2), (x0 - 90, y0 + 2)], (128, 150, 138, 255), 5)
        s.poly([(x0 - 90, y0 + 2), (x0 + 250, y0 + 2), (x0 + 250, y0 + 40), (x0 - 90, y0 + 40)], (78, 102, 100, 255), 5)
        s.poly([(x0 - 50, y0 - 32), (x0 + 40, y0 - 33), (x0 + 80, y0 - 18), (x0 + 10, y0 - 6), (x0 - 70, y0 - 10)], (92, 136, 92, 255), 0, True)
    s.poly([(-20, 652), (260, 640), (520, 668), (760, 700), (1100, 690), (1500, 672), (W + 20, 690), (W + 20, H + 20), (-20, H + 20)], (52, 106, 116, 255), 5)
    for _ in range(26):
        x, y, w = r.uniform(0, W), r.uniform(700, 1040), r.uniform(60, 200)
        s.line([(x, y), (x + w * .5, y - 5), (x + w, y)], (134, 184, 182, 160), 2)
    # The nearest rock on both sides, roots hanging, one small shrimp that lives here.
    for m, base in ((1, 0), (-1, W)):
        s.poly([(base - m * 30, -30), (base + m * 330, -30), (base + m * 270, 70), (base + m * 300, 160), (base + m * 190, 260), (base + m * 210, 380), (base + m * 120, 470), (base + m * 90, 600), (base - m * 30, 640)], (40, 60, 68, 255), 6)
        s.poly([(base - m * 30, -30), (base + m * 200, -30), (base + m * 150, 90), (base + m * 170, 190), (base + m * 70, 300), (base - m * 30, 420)], (52, 74, 80, 255), 0)
    for x, n in [(420, 170), (468, 110), (1450, 200), (1500, 130), (1392, 90)]:
        line = [(x + 10 * math.sin(k * .9 + x), k * n / 8 - 6) for k in range(9)]
        s.line(line, INK, 9); s.line(line, (112, 98, 72, 255), 5)
    for _ in range(34):
        x, y = r.uniform(800, 1330), r.uniform(60, 560)
        s.oval(x, y, 3, 3, (226, 244, 214, 255), 0)
    s.save("wild_niche")

for name in (sys.argv[1:] or ["temple", "niche"]):
    {"temple": temple, "niche": niche}[name]()
