"""Gives the men who shared a painted figure a look of their own (assets/art/actors/<id>.png): the clothes in
other colours, and a hat, pelt, cloth or white hair drawn over each of the six poses. Outline and shading
follow the painted sheets. Run from the project root: python tools/art/make_rivals.py [id ...]"""
import colorsys, math, os, sys
from PIL import Image, ImageDraw, ImageFilter

ACTORS = "assets/art/actors/"
K = 4                       # drawn at four times the size
INK = (30, 24, 26)
# In each pose of a sheet (cells of 512): the middle of the head just over the eyes, and its lean in degrees.
HEADS = {
    "rogue": [(290, 140, 0), (260, 164, 5), (258, 196, 10), (275, 150, 3), (315, 172, 6), (268, 178, 6)],
    "cultivator_wanderer_male": [(268, 132, 0), (242, 170, 3), (243, 200, 9), (254, 155, 3), (160, 188, -12), (256, 198, 5)],
    "cultivator_xuanyue_male": [(262, 130, 0), (262, 170, 4), (300, 178, 5), (260, 127, 2), (155, 154, -9), (258, 160, 3)],
    "cultivator_qingyun_male": [(268, 138, 0), (252, 176, 3), (244, 236, 8), (268, 136, 0), (166, 188, -14), (266, 206, 4)],
    "ruin_rogue": [(265, 125, 0), (233, 142, 3), (245, 152, 5), (260, 122, 2), (162, 142, -9), (237, 154, 3)]}

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))

def repaint(im, change):
    """change(h, s, v) -> (h, s, v) or None for each colour, worked out once a colour."""
    seen = {}; data = []
    for r, g, b, a in im.get_flattened_data() if hasattr(im, "get_flattened_data") else im.getdata():
        if a == 0: data.append((r, g, b, a)); continue
        key = (r, g, b)
        if key not in seen:
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255); to = change(h * 360, s, v)
            seen[key] = key if to is None else tuple(int(255 * max(0, min(1, c)) + .5) for c in colorsys.hsv_to_rgb((to[0] % 360) / 360, max(0, min(1, to[1])), max(0, min(1, to[2]))))
        data.append(seen[key] + (a,))
    out = Image.new("RGBA", im.size); out.putdata(data); return out

class Brush:
    """Draws over one pose, in points measured from the head."""
    def __init__(self, x, y, lean):
        self.im = Image.new("RGBA", (512 * K, 512 * K)); self.x, self.y, self.a = x, y, math.radians(lean)
    def at(self, p):
        c, s = math.cos(self.a), math.sin(self.a)
        return ((self.x + p[0] * c - p[1] * s) * K, (self.y + p[0] * s + p[1] * c) * K)
    def smooth(self, pts, n=10):
        out = []
        for i in range(len(pts)):
            p = [pts[(i + k) % len(pts)] for k in (-1, 0, 1, 2)]
            for j in range(n):
                t = j / n
                out.append(tuple(.5 * (2 * p[1][d] + (p[2][d] - p[0][d]) * t + (2 * p[0][d] - 5 * p[1][d] + 4 * p[2][d] - p[3][d]) * t * t + (3 * p[1][d] - p[0][d] - 3 * p[2][d] + p[3][d]) * t ** 3) for d in (0, 1)))
        return out
    def shape(self, pts, colour, shade=None, line=2.4, alpha=255, round_=True):
        """A filled shape; `shade` is a list of darker patches kept inside it."""
        q = [self.at(p) for p in (self.smooth(pts) if round_ else pts)]
        mask = Image.new("L", self.im.size); ImageDraw.Draw(mask).polygon(q, fill=255)
        body = Image.new("RGBA", self.im.size, colour + (alpha,)); d = ImageDraw.Draw(body)
        for patch, tone in shade or []: d.polygon([self.at(p) for p in self.smooth(patch)], fill=tone + (alpha,))
        layer = Image.new("RGBA", self.im.size); layer.paste(body, (0, 0), mask); self.im.alpha_composite(layer)
        if line: ImageDraw.Draw(self.im).line(q + q[:2], fill=INK + (255,), width=int(line * K), joint="curve")
    def line(self, pts, w=1.6, colour=INK):
        ImageDraw.Draw(self.im).line([self.at(p) for p in pts], fill=colour + (255,), width=max(1, int(w * K)), joint="curve")

def straw_hat(b, straw, dark, light):
    b.shape([(-38, 6), (0, 2), (44, 8), (38, 22), (0, 24), (-34, 18)], (28, 22, 24), line=0, alpha=110)
    b.shape([(-70, 10), (-34, -22), (-4, -54), (4, -54), (36, -20), (72, 13), (36, 15), (0, 12), (-36, 13)], straw, [([(-74, 14), (-36, -18), (-8, -54), (-10, -10), (-22, 18)], dark), ([(12, -44), (30, -20), (52, 0), (28, -8)], light)])
    for x in (-48, -26, -4, 20, 44): b.line([(x * .1, -48), (x, 11)], 1.0, dark)
    b.line([(-44, -8), (0, -12), (46, -6)], 1.0, dark); b.line([(-24, -30), (0, -33), (25, -28)], 1.0, dark)

def veil_hat(b):
    for x0, x1 in ((-62, 64),): b.shape([(x0, 8), (0, 12), (x1, 10), (x1 - 6, 40), (x1 - 14, 64), (30, 58), (4, 70), (-22, 60), (-46, 68), (x0 + 4, 40)], (58, 60, 72), [([(-60, 10), (-34, 12), (-36, 70), (-58, 70)], (42, 43, 54)), ([(8, 12), (20, 12), (16, 72), (2, 72)], (76, 80, 94))], 1.6, 168)
    straw_hat(b, rgb("#4d4a50"), rgb("#36343b"), rgb("#6d6a70"))

def wolf_pelt(b):
    grey, dark, pale = rgb("#8b8378"), rgb("#5d564f"), rgb("#c9c0b0")
    b.shape([(-34, -26), (-52, 4), (-58, 44), (-44, 74), (-34, 56), (-24, 72), (-16, 44), (-18, 10)], grey, [([(-34, -20), (-56, 10), (-58, 60), (-40, 40)], dark)])
    b.shape([(-34, -4), (-32, -30), (-6, -46), (24, -40), (46, -20), (62, -10), (60, 2), (34, 2), (6, -4), (-14, 10)], grey, [([(-34, 0), (-32, -26), (-14, -20), (-14, 14)], dark), ([(28, -10), (60, -8), (60, 6), (30, 6)], pale)])
    for x in (-18, 12): b.shape([(x - 10, -40), (x - 4, -66), (x + 12, -40)], grey, [([(x - 4, -40), (x - 2, -58), (x + 8, -40)], rgb("#5d564f"))], round_=False)
    b.shape([(54, -15), (64, -13), (63, -4), (55, -6)], INK, line=0); b.line([(26, -18), (36, -16)], 2.6)
    for x in (32, 40, 48): b.shape([(x, 0), (x + 5, 0), (x + 2, 8)], rgb("#efe8d6"), line=1.2, round_=False)

def head_cloth(b, cloth, dark):
    b.shape([(-30, 0), (-62, 14), (-74, 34), (-54, 32), (-34, 14)], cloth, [([(-50, 14), (-74, 34), (-50, 34)], dark)]); b.shape([(-30, 2), (-52, 30), (-50, 52), (-36, 36), (-24, 10)], cloth, [([(-44, 24), (-52, 54), (-34, 34)], dark)])
    b.shape([(-34, 6), (-36, -16), (-20, -38), (8, -42), (30, -28), (38, -4), (16, -4), (-10, 2)], cloth, [([(-36, 8), (-36, -14), (-20, -26), (-16, 4)], dark)])
    b.line([(-30, -8), (0, -18), (34, -14)], 1.4); b.line([(-24, -24), (4, -32), (26, -26)], 1.2, dark)

def face_cloth(b, cloth, dark):
    b.shape([(-6, 14), (16, 16), (37, 15), (35, 32), (26, 48), (10, 44), (-8, 34)], cloth, [([(-8, 14), (4, 14), (8, 46), (-10, 36)], dark)]); b.line([(8, 22), (30, 22)], 1.2, dark)

def old_hair(cell, x, y, reach=50):
    """The black hair about the head turned white."""
    px = cell.load()
    for i in range(int(x - reach), int(x + reach)):
        for j in range(int(y - reach), int(y + 30)):
            r, g, b_, a = px[i, j]
            if a < 20: continue
            h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b_ / 255)
            if j > y + 14 and i < x - 24: continue
            if v < .34 and math.hypot(i - x, j - y) < reach and (v > .13 or s > .3):
                t = int(120 + v * 330); px[i, j] = (t, t, min(255, t + 4), a)

def moustache(b):
    b.line([(6, 32), (12, 28), (19, 29)], 3.0, rgb("#dcdad4")); b.line([(9, 38), (13, 41), (17, 39)], 2.6, rgb("#c9c7c2"))

red = lambda h, s, v: (h < 10 or h > 340) and s > .38 and v < .8
def reds_to(hue, sat=1.0, val=1.0): return lambda h, s, v: (hue, s * sat, v * val) if red(h, s, v) else None
def robe_to(hue, sat, val=1.0): return lambda h, s, v: (hue, sat * (.6 + s), v * val) if (26 < h < 250 and s < .32 and .2 < v < .5) else None

def valley(h, s, v):
    if red(h, s, v): return 36, s * .8, v * 1.02
    if s < .22 and v < .36: return 26, .42, v * 1.35
def treasure(h, s, v):
    if 14 < h < 34 and s > .42 and v < .68: return 262, s * .62, v * .98
    if 14 < h < 34 and .12 < s < .4 and v < .5: return 250, s * .7, v
def grey_man(h, s, v):
    if h < 50 and s > .38 and .35 < v < .72: return 220, .12, v * .62
    if v < .5 and s < .4: return 225, .1, v * .98

def hemp(h, s, v):
    """The white coat turned coarse blue cloth, the skirts under it plain hemp."""
    if 196 <= h < 262 and s >= .03 and v > .2: return 36, .27, min(1, v * 1.25)
    if v > .3 and s < .14 and (26 <= h < 196 or (s >= .03 and h < 26)): return 212, .32, v * (.66 + .1 * max(0, min(1, (v - .4) / .3)))

def bun_cloth(b, cloth, dark):
    """A square of cloth knotted about the topknot."""
    b.shape([(-24, 2), (-21, -11), (-8, -17), (4, -11), (6, 0), (-8, 6)], cloth, [([(-26, 2), (-22, -10), (-15, -14), (-13, 5)], dark)])
    b.shape([(-22, 4), (-44, 12), (-54, 34), (-38, 29), (-18, 12)], cloth, [([(-42, 14), (-54, 36), (-34, 25)], dark)])
    b.line([(-22, -1), (-8, 2), (5, -3)], 1.4)

def hood(b, cloth, dark, light):
    """Pulled forward over hair and brow; the face looks out of its shadow."""
    b.shape([(-10, -4), (2, -20), (20, -22), (32, -8), (30, 6), (14, 8), (-4, 12)], (24, 18, 26), line=0, alpha=190)
    b.shape([(-36, 56), (-46, 40), (-42, 12), (-42, -14), (-30, -38), (-8, -50), (14, -46), (30, -30), (38, -8), (33, -5), (22, -17), (6, -20), (-7, -8), (-10, 14), (-6, 34), (6, 50), (-14, 60)], cloth,
        [([(-40, 60), (-50, 36), (-46, -10), (-32, -34), (-28, 0), (-24, 40)], dark), ([(2, -50), (22, -42), (36, -18), (18, -32)], light)], 2.0)
    b.line([(-8, -46), (-20, -22), (-20, 10), (-28, 44)], 1.3, dark); b.line([(24, -34), (8, -30), (-10, -14)], 1.1, dark)

def dyed(hue, sat, val, trim, trim_sat=1.0, trim_val=1.0):
    """The black robe in a colour, its red trim in another."""
    def change(h, s, v):
        if red(h, s, v): return trim, s * trim_sat, v * trim_val
        if s < .22 and v < .4: return hue, sat, v * val
    return change

def tinted(hue, sat, val, trim, trim_sat, trim_val=1.0):
    """Brown stuff in one colour, its lighter hems in another; skin, bandages and steel are let be."""
    def change(h, s, v):
        if h < 50 and s > .38 and .35 < v < .74: return trim, trim_sat, v * trim_val
        if v < .56 and s < .42: return hue, sat, v * val
        if h < 40 and s > .38 and v <= .35: return hue, sat, v * val
    return change

def coat(hue, sat, val, skirt, skirt_sat, skirt_val):
    """The white coat and the blue skirts under it, each in another colour."""
    def change(h, s, v):
        if 196 <= h < 262 and s >= .03 and v > .2: return skirt, skirt_sat, v * skirt_val
        if v > .3 and s < .14 and h >= 26: return hue, sat, v * val
    return change

def mask(b, ground, dark, paint):
    """A mask from the night market: the face behind it is nobody's business."""
    b.shape([(-4, -12), (14, -20), (34, -14), (42, 4), (38, 26), (26, 44), (8, 46), (-6, 26)], ground, [([(-8, -14), (8, -18), (6, 48), (-10, 30)], dark)], 2.2)
    b.shape([(14, 0), (22, -5), (30, 0), (22, 5)], INK, line=0); b.line([(12, -9), (22, -14), (33, -8)], 2.6, paint); b.line([(38, 0), (41, 12), (34, 15)], 1.6)
    b.line([(14, 32), (24, 27), (34, 31)], 2.6, paint); b.line([(12, 10), (16, 22)], 2.2, paint); b.line([(-6, 4), (-28, 0)], 2.0)

def helmet(b, metal, dark, plume):
    b.shape([(4, -46), (-12, -78), (-46, -84), (-72, -58), (-48, -62), (-22, -52)], plume, line=2.2)
    b.shape([(-34, 40), (-40, 0), (-32, -30), (-6, -50), (22, -44), (40, -22), (44, -6), (22, -10), (4, -6), (-2, 18), (-8, 42)], metal, [([(-40, 44), (-44, -4), (-32, -30), (-20, -10), (-18, 40)], dark)], 2.4)
    b.line([(-30, -14), (2, -24), (40, -14)], 1.6, dark); b.shape([(0, -46), (4, -62), (10, -46)], metal, line=2.0, round_=False)

RIVALS = {
    "mo_xiu": ("cultivator_xuanyue_male", tinted(292, .34, .8, 334, .5, .8), lambda b, c, x, y: hood(b, rgb("#3a2440"), rgb("#26172b"), rgb("#573762"))),
    "mo_jiang": ("ruin_rogue", tinted(350, .5, .95, 356, .62, .72), lambda b, c, x, y: helmet(b, rgb("#4a4048"), rgb("#2c262d"), rgb("#b8362f"))),
    "kuang_hu": ("cultivator_wanderer_male", robe_to(30, .42, 1.0), lambda b, c, x, y: head_cloth(b, rgb("#8a4f3a"), rgb("#613526"))),
    "xiao_hunter": ("rogue", dyed(252, .3, 1.25, 46, .72, 1.25), lambda b, c, x, y: veil_hat(b)),
    "jiao_killer": ("rogue", dyed(16, .42, 1.2, 8, .3, .6), lambda b, c, x, y: mask(b, rgb("#e6e0d2"), rgb("#b9b1a0"), rgb("#8f2f26"))),
    "wanjian_robber": ("cultivator_qingyun_male", coat(210, .1, .62, 28, .28, .72), lambda b, c, x, y: (head_cloth(b, rgb("#5f5a54"), rgb("#413d39")), face_cloth(b, rgb("#5f5a54"), rgb("#413d39")))),
    "guishi_tail": ("cultivator_xuanyue_male", tinted(204, .24, .95, 196, .3, .7), lambda b, c, x, y: mask(b, rgb("#c9d3cf"), rgb("#97a39f"), rgb("#2f5f6a"))),
    "guishi_guard": ("ruin_rogue", tinted(24, .3, .7, 18, .55, .62), lambda b, c, x, y: mask(b, rgb("#a8382f"), rgb("#74231f"), rgb("#f0d48a"))),
    "guishi_avenger": ("cultivator_wanderer_male", robe_to(268, .26, .92), lambda b, c, x, y: mask(b, rgb("#efe6cf"), rgb("#bfb497"), rgb("#4a4a5c"))),
    "canyu_robbers": ("cultivator_qingyun_male", coat(150, .3, .5, 160, .34, .6), lambda b, c, x, y: (hood(b, rgb("#33503f"), rgb("#22372b"), rgb("#4b705a")), face_cloth(b, rgb("#22372b"), rgb("#17261d")))),
    "guishou": ("ruin_rogue", tinted(188, .34, .82, 176, .4, .62), lambda b, c, x, y: hood(b, rgb("#24393c"), rgb("#16262a"), rgb("#39585b"))),
    "ying_qi": ("rogue", dyed(228, .2, .72, 224, .16, .55), lambda b, c, x, y: hood(b, rgb("#1f2230"), rgb("#141621"), rgb("#343a50"))),
    "shui_fei": ("rogue", dyed(204, .46, 1.45, 34, .5, 1.25), lambda b, c, x, y: head_cloth(b, rgb("#c7b48a"), rgb("#97845d"))),
    "mo_tan": ("rogue", dyed(272, .34, 1.05, 286, .7, .95), lambda b, c, x, y: hood(b, rgb("#2f2838"), rgb("#1f1a27"), rgb("#4b3f5b"))),
    "xuesha_tu": ("rogue", dyed(354, .66, 1.75, 42, .78, 1.2), lambda b, c, x, y: hood(b, rgb("#6c2024"), rgb("#4a1418"), rgb("#8d2f32"))),
    "disciple": ("cultivator_qingyun_male", hemp, lambda b, c, x, y: bun_cloth(b, rgb("#7d8fa6"), rgb("#566679"))),
    "zhui_bing": ("rogue", reds_to(212, .82, .95), lambda b, c, x, y: straw_hat(b, rgb("#5a5148"), rgb("#3f3833"), rgb("#7b7064"))),
    "guzhong_jie": ("rogue", valley, lambda b, c, x, y: wolf_pelt(b)),
    "chixia_robber": ("rogue", reds_to(158, .62, .86), lambda b, c, x, y: head_cloth(b, rgb("#4d7a63"), rgb("#365848"))),
    "caiyao_jie": ("cultivator_wanderer_male", robe_to(88, .42, 1.05), lambda b, c, x, y: straw_hat(b, rgb("#d2ad66"), rgb("#a37f45"), rgb("#ecd196"))),
    "pei_sanhui": ("cultivator_wanderer_male", robe_to(24, .34, .82), lambda b, c, x, y: (old_hair(c, x, y), head_cloth(b, rgb("#4a3a34"), rgb("#33282a")), moustache(b))),
    "hengdeng_han": ("rogue", reds_to(38, .74, .92), lambda b, c, x, y: head_cloth(b, rgb("#b9a27a"), rgb("#8d7754"))),
    "daobao_san": ("ruin_rogue", treasure, lambda b, c, x, y: (head_cloth(b, rgb("#4a4560"), rgb("#332f45")), face_cloth(b, rgb("#4a4560"), rgb("#332f45")))),
    "huiyi_ren": ("cultivator_xuanyue_male", grey_man, lambda b, c, x, y: veil_hat(b))}

def make(name):
    base, change, dress = RIVALS[name]
    sheet = repaint(Image.open(ACTORS + base + ".png").convert("RGBA"), change); out = Image.new("RGBA", sheet.size)
    for i, (x, y, lean) in enumerate(HEADS[base]):
        box = (512 * (i % 3), 512 * (i // 3)); cell = sheet.crop(box + (box[0] + 512, box[1] + 512)); b = Brush(x, y, lean)
        dress(b, cell, x, y); cell.alpha_composite(b.im.resize((512, 512), Image.LANCZOS)); out.paste(cell, box)
    return out

if __name__ == "__main__":
    for name in sys.argv[1:] or RIVALS: make(name).save(ACTORS + name + ".png", optimize=True); print(name)
