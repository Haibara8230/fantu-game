"""Draws the duel's icons as 64x64 SVG parts (docs/DUEL_REWORK_20261223.md, batch 2): the element backs, one
picture per kind of art and element, one of its own for every named art (arts/own_<id>.svg), and the
opponent's intents (ui/intent/*.svg). Run from the project root: python tools/art/make_duel_icons.py
Flat colours, dark outlines, one light source: the look of the hand-drawn figures. Nothing here is random."""
import math, os

ICONS = "assets/art/icons/"
INTENT = "assets/art/ui/intent/"
# element: (back light, back dark, glow, figure, figure shade, outline)
PAL = {
    "metal": ("#8f7434", "#33260f", "#ffe7a3", "#fff4cf", "#d8b45c", "#2c1f0a"),
    "wood": ("#2f7f4b", "#0f3420", "#b5f09a", "#d9f7bd", "#6dbb62", "#0c2716"),
    "water": ("#2c72ab", "#0d2a49", "#a9e2ff", "#def4ff", "#69b4e2", "#0a203a"),
    "fire": ("#bd4a24", "#45100b", "#ffc877", "#ffe9b0", "#ff9440", "#370b07"),
    "earth": ("#8f673c", "#362111", "#ffdca2", "#f6e0b8", "#c08f56", "#27170a"),
    "none": ("#4e7180", "#182831", "#d5f1f2", "#f0f6f4", "#8fb4b8", "#101d24"),
}

def svg(body):
    return '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">\n%s\n</svg>\n' % body

def write(path, body):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(svg(body))

class Pen:
    def __init__(self, element):
        self.light, self.dark, self.glow, self.fill, self.shade, self.line = PAL[element]

    def path(self, d, fill=None, width=2.2, line=None, extra=""):
        return '<path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round" %s/>' % (d, fill or self.fill, line or self.line, width, extra)

    def stroke(self, d, color=None, width=2.4, opacity=1.0):
        return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-opacity="%s" stroke-linejoin="round" stroke-linecap="round"/>' % (d, color or self.fill, width, opacity)

    def ink(self, d, color=None, width=3.0):
        """A line with a dark edge."""
        return self.stroke(d, self.line, width + 3.0) + self.stroke(d, color or self.fill, width)

    def at(self, body, x=32, y=32, turn=0, size=1.0):
        return '<g transform="translate(%.2f %.2f) rotate(%.1f) scale(%.3f)">%s</g>' % (x, y, turn, size, body)

    # --- figures, centred on 0,0, about 40 high ---
    def blade(self):
        """A sword, point up."""
        return (self.path("M0 -25 L4.6 -17 L4.2 8 H-4.2 L-4.6 -17 Z") + self.path("M0 -25 L4.6 -17 L4.2 8 H0 Z", self.shade, 0.01)
                + self.path("M-10 8 H10 L8 12.4 H-8 Z", self.shade) + self.path("M-2.4 12.4 H2.4 V21 H-2.4 Z", self.line, 1.4) + self.path("M-3.4 21 H3.4 L0 25.5 Z", self.shade, 1.6))

    def flame(self):
        return (self.path("M1 -25 C6 -13 17 -8 16 7 C15 18 7 23 0 23 C-9 23 -16 17 -16 6 C-16 -2 -10 -6 -9 -14 C-4 -11 -2 -7 -2 -3 C2 -9 3 -16 1 -25 Z", self.shade)
                + self.path("M1 -6 C3 1 9 4 8 12 C7 17 4 19 0 19 C-5 19 -8 16 -8 11 C-8 6 -4 5 -4 0 C-1 1 0 -2 1 -6 Z", self.fill, 0.01))

    def drop(self):
        return self.path("M0 -22 C8 -9 14 -2 14 7 C14 16 8 21 0 21 C-8 21 -14 16 -14 7 C-14 -2 -8 -9 0 -22 Z", self.shade) + self.stroke("M-8 7 C-8 12 -5 15 -1 16", self.fill, 3)

    def leaf(self):
        return self.path("M0 -24 C13 -14 14 6 0 21 C-14 6 -13 -14 0 -24 Z") + self.path("M0 -24 C13 -14 14 6 0 21 Z", self.shade, 0.01) + self.stroke("M0 -15 V24 M0 -4 L5.5 -9 M0 4 L-5.5 -1 M0 11 L5 6", self.line, 1.7)

    def wave(self):
        return (self.path("M-26 14 C-22 -10 -4 -22 12 -15 C22 -10 23 3 14 6 C17 -1 11 -7 4 -4 C-4 0 -2 10 8 12 C15 14 22 12 27 8 C22 20 8 23 -6 21 C-15 20 -22 18 -26 14 Z")
                + self.path("M-26 14 C-22 -10 -4 -22 12 -15 C-2 -14 -12 -2 -10 8 C-9 14 -4 19 -6 21 C-15 20 -22 18 -26 14 Z", self.shade, 0.01) + self.stroke("M-26 14 C-22 -10 -4 -22 12 -15 C22 -10 23 3 14 6", self.line, 2.2))

    def flake(self, color=None):
        arms = ""
        for k in range(6):
            a = math.radians(60 * k); c, s = math.cos(a), math.sin(a)
            def p(r, w): return "%.1f %.1f" % (c * r - s * w, s * r + c * w)
            arms += "M0 0 L%s M%s L%s L%s " % (p(23, 0), p(20, 6), p(13, 0), p(20, -6))
        return self.ink(arms, color or self.fill, 2.8)

    def rock(self):
        return self.path("M-20 14 L-15 -8 L-3 -19 L13 -14 L21 3 L16 17 L-8 20 Z") + self.path("M-3 -19 L13 -14 L21 3 L4 2 Z", self.shade, 1.6) + self.path("M4 2 L21 3 L16 17 L-8 20 Z", self.shade, 1.6, extra='fill-opacity="0.7"') + self.stroke("M-15 -8 L4 2 L-8 20", self.line, 1.8)

    def spike(self):
        return self.path("M0 -26 L7 -4 L12 -9 L19 20 H-19 L-13 -4 L-7 2 Z") + self.path("M0 -26 L7 -4 L12 -9 L19 20 H2 L-2 2 Z", self.shade, 0.01) + self.stroke("M0 -26 L7 -4 L12 -9 L19 20 H-19 L-13 -4 L-7 2 Z M-2 2 L2 20", self.line, 2)

    def lance(self):
        return self.path("M0 -27 L6.5 -8 L4 20 L0 25 L-4 20 L-6.5 -8 Z") + self.path("M0 -27 L6.5 -8 L4 20 L0 25 Z", self.shade, 0.01) + self.stroke("M0 -27 L6.5 -8 L4 20 L0 25 L-4 20 L-6.5 -8 Z M-6.5 -8 L0 -3 L6.5 -8 M0 -3 V25", self.line, 1.7)

    def shield(self, inside=""):
        return (self.path("M0 -25 C8 -19 16 -18 22 -18 C23 4 16 18 0 26 C-16 18 -23 4 -22 -18 C-16 -18 -8 -19 0 -25 Z") + self.path("M0 -18 C6 -14 11 -12.5 16 -12 C16 4 11 13 0 19 C-11 13 -16 4 -16 -12 C-11 -12.5 -6 -14 0 -18 Z", self.shade, 1.4) + inside)

    def crescent(self):
        return self.path("M-20 20 C4 18 20 2 20 -23 C30 4 14 30 -20 20 Z") + self.path("M-20 20 C10 22 24 4 20 -23 C30 4 14 30 -20 20 Z", self.shade, 0.01) + self.stroke("M-18 8 C-4 6 6 -3 9 -16", self.fill, 2, 0.65)

    def star(self, points=8, outer=25, inner=10, fill=None):
        d = ""
        for k in range(points * 2):
            r = outer if k % 2 == 0 else inner; a = math.pi * k / points - math.pi / 2
            d += "%s%.1f %.1f " % ("M" if k == 0 else "L", r * math.cos(a), r * math.sin(a))
        return self.path(d + "Z", fill or self.fill)

    def eye(self, inside=None):
        return self.path("M-25 0 C-14 -16 14 -16 25 0 C14 16 -14 16 -25 0 Z") + self.path("M-9.5 0 A9.5 9.5 0 1 0 9.5 0 A9.5 9.5 0 1 0 -9.5 0 Z", self.shade, 2) + (inside or '<circle r="3.8" fill="%s"/><circle cx="-3" cy="-3.6" r="2" fill="%s"/>' % (self.line, self.fill))

    def ring(self, r=22, width=3):
        return self.ink("M-%s 0 A%s %s 0 1 0 %s 0 A%s %s 0 1 0 -%s 0" % (r, r, r, r, r, r, r), None, width)

    def spiral(self, arms=2):
        out = ""
        for k in range(arms):
            pts = []
            for i in range(22):
                a = i * 0.24 + math.tau * k / arms; r = 2.5 + i * 1.05
                pts.append("%.1f %.1f" % (r * math.cos(a), r * math.sin(a)))
            out += "M" + " L".join(pts) + " "
        return self.ink(out, None, 3.4)

    def seal(self, mark):
        return self.path("M-20 -20 H20 V20 H-20 Z", self.shade, 2.4) + self.stroke("M-15 -15 H15 V15 H-15 Z", self.line, 1.6) + mark

    def lotus(self):
        out = ""
        for turn, size in ((-62, .8), (62, .8), (-33, .95), (33, .95), (0, 1.05)):
            out += '<g transform="translate(0 16) rotate(%s) scale(%s)">%s</g>' % (turn, size, self.path("M0 0 C-10 -11 -8 -26 0 -35 C8 -26 10 -11 0 0 Z") + self.path("M0 0 C8 -11 7 -25 0 -35 Z", self.shade, 0.01))
        return out

    def vine(self):
        return (self.ink("M-20 22 C-24 2 2 6 0 -8 C-1 -17 -12 -14 -10 -6 M0 -8 C6 -20 18 -18 21 -23", self.shade, 4)
                + "".join(self.at(self.leaf(), x, y, t, .36) for x, y, t in ((-15, 2, -70), (6, 0, 70), (10, -20, -30), (22, -22, 40))))

    def fist(self):
        return self.path("M-17 -10 C-17 -17 -8 -18 -7 -13 C-6 -19 3 -19 3 -13 C5 -18 13 -17 12 -11 C15 -14 20 -11 19 -6 V8 C19 17 12 21 2 21 C-9 21 -17 15 -17 5 Z") + self.stroke("M-7 -13 V-3 M3 -13 V-3 M12 -11 V-2 M-17 2 C-9 -3 -2 2 -5 9", self.line, 1.9)

    def finger(self):
        """A pointing hand, to the right."""
        return self.path("M-22 -7 C-16 -13 -8 -13 -3 -10 H18 C23 -10 23 -3 18 -3 H4 C10 -3 10 4 5 4 C9 5 8 11 3 11 C5 13 3 17 -2 17 H-12 C-18 17 -22 12 -22 6 Z") + self.stroke("M4 -3 H-2 M5 4 H-3 M3 11 H-3", self.line, 1.8)

    def cracks(self):
        return self.ink("M0 0 L6 -12 L3 -20 M0 0 L14 3 L22 -3 M0 0 L5 13 L1 22 M0 0 L-13 6 L-20 2", None, 2)

    def trail(self, y0=-10, y1=10, n=3, x=-26, long=12):
        return "".join(self.stroke("M%s %.1f H%.1f" % (x, y0 + (y1 - y0) * k / max(1, n - 1), x + long - 3 * (k % 2)), self.fill, 2.2, .75) for k in range(n))

    def dots(self, n=6, r=24, size=2.2):
        return "".join('<circle cx="%.1f" cy="%.1f" r="%s" fill="%s"/>' % (r * math.cos(math.tau * k / n + .4), r * math.sin(math.tau * k / n + .4), size, self.fill) for k in range(n))

def back(element):
    p = PAL[element]
    defs = '<defs><radialGradient id="bg%s" cx=".5" cy=".42" r=".72"><stop offset="0" stop-color="%s"/><stop offset=".55" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient></defs>' % (element, p[2], p[0], p[1])
    return defs + '<rect x="2" y="2" width="60" height="60" rx="5" fill="%s"/><rect x="2" y="2" width="60" height="60" rx="5" fill="url(#bg%s)" fill-opacity=".8"/><path d="M2 46 Q32 36 62 46 V57 Q62 62 57 62 H7 Q2 62 2 57 Z" fill="%s" fill-opacity=".45"/>' % (p[1], element, p[1])

def element_mark(q, element, size):
    return q.at({"metal": q.blade, "wood": q.leaf, "water": q.drop, "fire": q.flame, "earth": q.rock}[element](), 0, 0, 40 if element == "metal" else 0, size)

def kinds(element):
    q = Pen(element)
    unit = {"metal": q.blade, "wood": q.leaf, "water": q.drop, "fire": q.flame, "earth": q.rock, "none": q.rock}[element]
    lean = {"metal": 45, "wood": 50, "water": 0, "fire": 0, "earth": 0, "none": 0}[element]
    bolt = {"metal": q.at(q.blade(), 34, 31, 45, 1.02), "wood": q.at(q.vine(), 32, 32), "water": q.at(q.wave(), 32, 32, 0, 1.0), "fire": q.at(q.flame(), 32, 33, 0, 1.0), "earth": q.at(q.fist(), 33, 32, 0, 1.1), "none": q.at(q.rock(), 38, 30, 0, .85) + q.at(q.trail(-12, 14, 4, -26, 14), 34, 34)}[element]
    burst = {"metal": q.at(q.crescent(), 30, 32), "wood": q.at(q.leaf(), 26, 34, -24, .95) + q.at(q.leaf(), 39, 32, 28, 1.05), "water": q.at(q.lance(), 32, 32, 35, 1.05), "fire": q.at(q.star(10, 27, 15, q.shade), 32, 32) + q.at(q.star(8, 15, 8), 32, 32), "earth": q.at(q.spike(), 32, 34, 0, 1.05), "none": q.at(q.star(6), 32, 32)}[element]
    three = "".join(q.at(unit(), x, y, lean, .62) for x, y in ((20, 24), (44, 24), (32, 42)))
    return {"bolt": bolt, "burst": burst, "barrage": three, "mend": q.at(q.lotus(), 32, 34, 0, .95), "ward": q.at(q.shield(element_mark(q, element, .5) if element != "none" else q.stroke("M-8 0 H8 M0 -8 V8", q.line, 3)), 32, 32), "focus": q.at(q.spiral(), 32, 32) if element == "none" else q.at(q.seal(element_mark(q, element, .56)), 32, 32)}

def own():
    m, w, a, f, e, n = (Pen(k) for k in ("metal", "wood", "water", "fire", "earth", "none"))
    I = {}
    I["qi_strike"] = kinds("none")["bolt"]
    I["qi_shield"] = kinds("none")["ward"]
    I["qi_gather"] = n.at(n.spiral(3), 32, 32)
    I["qi_break"] = n.at(n.star(8, 15, 6), 50, 26) + n.at(n.finger(), 27, 31, -6, 1.0) + n.at(n.cracks(), 51, 27, 0, .5)
    I["sword_rain"] = "".join(m.at(m.blade(), x, y, 180, s) for x, y, s in ((16, 26, .7), (48, 26, .7), (32, 34, 1.0)))
    I["sword_arc"] = kinds("metal")["burst"]
    I["fire"] = f.at(f.flame(), 20, 38, -10, .62) + f.at(f.flame(), 44, 38, 10, .62) + f.at(f.flame(), 32, 29, 0, 1.0)
    I["fire_burst"] = kinds("fire")["burst"]
    I["leaf_blade"] = "".join(w.at(w.leaf(), x, y, t, .72) for x, y, t in ((19, 40, -58), (46, 40, 58), (32, 26, 0)))
    I["ice_lance"] = kinds("water")["burst"]
    I["water_heal"] = a.at(a.drop(), 32, 30, 0, 1.0) + a.stroke("M14 52 Q23 47 32 52 T50 52", a.fill, 2.6)
    I["rock_spire"] = e.at(e.spike(), 18, 40, -8, .62) + e.at(e.spike(), 46, 40, 8, .62) + e.at(e.spike(), 32, 31, 0, 1.0)
    I["spear_thrust"] = m.at(m.ink("M0 26 V-8", m.shade, 3.4) + m.path("M0 -29 L7 -13 L0 -7 L-7 -13 Z") + m.path("M-6 -6 H6 L3 0 H-3 Z", "#c5452f", 1.6), 32, 32, 45, 1.05)
    I["hammer_smash"] = e.at(e.ink("M0 26 V-8", e.shade, 4) + e.path("M-19 -23 H19 V-5 H-19 Z") + e.path("M-19 -14 H19 V-5 H-19 Z", e.shade, .01) + e.stroke("M-12 -23 V-5 M12 -23 V-5", e.line, 1.8), 31, 32, 32, 1.0)
    I["whip_lash"] = w.at(w.ink("M-20 22 L-10 11 C6 -4 -20 -16 -2 -22 C16 -27 24 -8 12 0 C2 7 12 16 23 12", w.fill, 3.6), 32, 32)
    I["cangfeng_jue"] = m.at(m.blade(), 32, 31, 45, .98) + m.at(m.path("M-7 -8 H7 L5 22 H-5 Z", m.shade, 2.2) + m.stroke("M-6 0 H6 M-5.4 13 H5.4", m.line, 1.6), 39, 25, 45, .8)
    for k, el in (("seal_metal", "metal"), ("seal_water", "water"), ("seal_wood", "wood"), ("seal_fire", "fire"), ("seal_earth", "earth")):
        I[k] = kinds(el)["focus"]
    I["sword_qi_raise"] = m.at(m.blade(), 32, 33, 0, .95) + m.stroke("M14 46 V28 M20 50 V38 M50 46 V28 M44 50 V38", m.fill, 2.6, .8)
    I["sword_qi_array"] = "".join(m.at(m.blade(), 32 + 19 * math.sin(math.tau * k / 6), 32 - 19 * math.cos(math.tau * k / 6), 60 * k, .46) for k in range(6)) + m.at(m.ring(7, 2.4), 32, 32)
    I["sword_qi_ride"] = m.at(m.blade(), 33, 26, 82, 1.0) + m.at(m.path("M-20 6 C-24 -2 -14 -7 -9 -3 C-7 -11 6 -11 8 -3 C15 -6 22 1 17 6 Z"), 31, 46, 0, .95)
    I["sword_qi_all"] = "".join(m.at(m.at(m.blade(), 0, -20, 0, .74), 32, 52, t, 1) for t in (-60, 60, -30, 30, 0))
    I["flame_kindle"] = f.at(f.flame(), 32, 38, 0, .66) + f.at(f.star(4, 9, 3), 45, 17) + f.at(f.star(4, 6, 2), 19, 19)
    I["flame_feed"] = f.at(f.flame(), 32, 25, 0, .82) + f.ink("M12 52 L50 43 M14 43 L52 52", f.shade, 5)
    I["flame_burst"] = f.at(f.star(9, 28, 14, f.shade), 32, 32) + f.at(f.flame(), 32, 32, 0, .62)
    I["flame_veil"] = f.at(f.shield(f.at(f.flame(), 0, 0, 0, .56)), 32, 32)
    I["frost_seed"] = a.at(a.flake(), 32, 32, 0, .98)
    I["frost_tide"] = a.at(a.wave(), 32, 38, 0, .95) + a.at(a.flake(), 45, 17, 15, .42) + a.at(a.flake(), 20, 15, 0, .3)
    I["frost_still"] = a.at(a.star(6, 27, 13, a.shade), 32, 32, 0, 1) + a.at(a.flake(), 32, 32, 30, .6)
    I["frost_armor"] = a.at(a.shield(a.at(a.flake(), 0, 0, 0, .5)), 32, 32)
    skull = '<circle cx="-4.6" cy="5" r="3" fill="%s"/><circle cx="4.6" cy="5" r="3" fill="%s"/>' % (w.line, w.line)
    I["poison_sow"] = w.at(w.drop() + skull + w.stroke("M-3.6 13 H3.6", w.line, 2), 32, 32)
    I["poison_vine"] = w.at(w.vine(), 32, 32, 0, 1.05)
    I["poison_draw"] = w.at(w.drop() + skull, 32, 22, 0, .68) + w.ink("M32 40 V55 M24 48 L32 56 L40 48", w.fill, 3)
    I["poison_drain"] = w.at(w.drop() + skull, 32, 41, 0, .66) + w.ink("M32 25 V9 M24 16 L32 8 L40 16", w.fill, 3)
    I["mind_gather"] = n.at(n.eye(), 32, 34, 0, .9) + n.stroke("M32 14 V7 M18 17 L14 11 M46 17 L50 11", n.fill, 2.6)
    I["mind_choke"] = n.at(n.eye(), 32, 32, 0, .74) + n.at(n.ring(23, 2.6), 32, 32)
    I["mind_break"] = n.at(n.eye(), 32, 32, 0, 1.0) + n.ink("M44 8 L34 24 L40 31 L26 56", n.shade, 3)
    I["mind_seal"] = n.at(n.eye(), 32, 32, 0, 1.0) + n.ink("M14 50 L50 14", "#e0694c", 4)
    for k, extra in (("sea_draw", n.ink("M32 8 V26 M25 20 L32 27 L39 20", n.fill, 2.8)), ("sea_store", n.at(n.ring(24, 2.4), 32, 32)), ("sea_pierce", n.at(n.lance(), 34, 26, 90, .8)), ("sea_flood", n.stroke("M10 16 H26 M36 12 H54 M18 9 H28", n.fill, 2.4, .8))):
        size = {"sea_draw": .8, "sea_store": .66, "sea_pierce": .72, "sea_flood": 1.05}[k]
        I[k] = n.at(n.wave(), 32, {"sea_draw": 43, "sea_store": 33, "sea_pierce": 44, "sea_flood": 37}[k], 0, size) + extra
    sand = e.dots(9, 22, 2.4)
    I["dust_shed"] = e.at(e.shield(), 32, 32, 0, .74) + e.at(sand, 32, 32, 0, 1.15)
    I["dust_scatter"] = e.at(e.rock(), 20, 32, 0, .6) + "".join('<circle cx="%d" cy="%d" r="%s" fill="%s" stroke="%s" stroke-width="1"/>' % (x, y, r, e.fill, e.line) for x, y, r in ((40, 20, 4), (48, 30, 3.4), (40, 36, 3.6), (52, 42, 3), (44, 48, 3.4), (54, 20, 2.6)))
    I["dust_return"] = e.at(e.spiral(2), 32, 32) + e.at(e.rock(), 32, 32, 0, .34)
    I["dust_burst"] = e.at(e.star(9, 28, 15, e.shade), 32, 32) + e.at(e.rock(), 32, 32, 0, .6)
    I["dust_condense"] = e.at(e.rock(), 32, 32, 0, .78) + e.at(sand, 32, 32, 0, 1.2)
    return I

def intents():
    """The opponent's intents: a round badge whose colour says what answers it."""
    def badge(light, dark, body):
        return ('<defs><radialGradient id="g" cx=".5" cy=".38" r=".7"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></radialGradient></defs><circle cx="32" cy="32" r="29" fill="url(#g)" stroke="#1b1712" stroke-width="3"/><circle cx="32" cy="32" r="26.4" fill="none" stroke="#e9cf8e" stroke-width="1.8"/>' % (light, dark)) + body
    m, f, e, a, w, n = (Pen(k) for k in ("metal", "fire", "earth", "water", "wood", "none"))
    red, gold, blue, green, grey = ("#e0654a", "#6b1a12"), ("#e9a53c", "#7a3f0d"), ("#5d9cc4", "#17364f"), ("#69b77a", "#174227"), ("#8a9390", "#2b3331")
    claw = "".join(m.path("M%d 14 C%d 26 %d 40 %d 50 C%d 38 %d 26 %d 14 Z" % (x, x + 7, x + 3, x - 8, x - 3, x + 1, x - 4), m.fill, 2) for x in (24, 36, 48))
    return {
        "attack": badge(*red, m.at(m.blade(), 33, 31, 45, .82)),
        "flurry": badge(*red, claw),
        "charge": badge(*gold, f.at(f.star(8, 22, 11, f.shade), 32, 32) + m.at(m.blade(), 32, 32, 0, .74)),
        "landing": badge("#ff7a4a", "#8a1208", f.at(f.star(8, 25, 12, f.shade), 32, 32) + m.at(m.blade(), 32, 32, 180, .84)),
        "guard": badge(*blue, a.at(a.shield(), 32, 33, 0, .74)),
        "focus": badge(*gold, m.ink("M20 30 L32 18 L44 30 M20 42 L32 30 L44 42", m.fill, 4)),
        "heal": badge(*green, w.at(w.lotus(), 32, 35, 0, .72)),
        "summon": badge(*gold, "".join('<ellipse cx="%s" cy="%s" rx="%s" ry="%s" fill="#fff4cf" stroke="#2c1f0a" stroke-width="2"/>' % v for v in ((32, 40, 10, 8), (18, 30, 4.4, 6), (27, 21, 4.4, 6.4), (38, 21, 4.4, 6.4), (47, 30, 4.4, 6)))),
        "spirit": badge(*blue, n.at(n.spiral(2), 32, 32, 0, .74)),
        "broken": badge(*grey, n.at(n.shield(), 32, 33, 0, .66) + n.ink("M36 10 L28 28 L37 34 L27 55", "#e0694c", 3.4)),
        "staggered": badge("#b98be0", "#3c1d5c", n.at(n.spiral(2), 32, 38, 0, .56) + n.at(n.star(5, 6, 2.6, "#ffe08a"), 17, 19) + n.at(n.star(5, 7.5, 3, "#ffe08a"), 32, 13) + n.at(n.star(5, 6, 2.6, "#ffe08a"), 47, 19)),
        "rest": badge(*grey, n.ink("M18 32 H22 M31 32 H33 M42 32 H46", n.fill, 5)),
    }

if __name__ == "__main__":
    for element in PAL:
        write(ICONS + "backs/%s.svg" % element, back(element))
        for kind, body in kinds(element).items():
            write(ICONS + "arts/%s_%s.svg" % (kind, element), body)
    figures = own()
    for art_id, body in figures.items():
        write(ICONS + "arts/own_%s.svg" % art_id, body)
    marks = intents()
    for name, body in marks.items():
        write(INTENT + name + ".svg", body)
    print("icons: %d arts of their own, %d intents" % (len(figures), len(marks)))
