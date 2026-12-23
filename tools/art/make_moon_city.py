"""The full-moon night at the ferry (events.json tianhe_reflection): the far bank is dark, and in the water
under it lies a walled city with every lamp lit. The mountains are the ferry's own picture (locations/ferry_fullscreen.png)
turned to night; the water, the moon and the city are drawn here. Run from the project root:
python tools/art/make_moon_city.py"""
import math, random
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

W, H, S = 1920, 1080, 2
SHORE = 236                 # where the water begins in the new picture
OUT = "assets/art/scenes/ferry_moon.png"
INK = (22, 34, 62)
rnd = random.Random(15)

def night(im):
    grey = ImageEnhance.Color(im).enhance(0.55)
    deep = ImageChops.multiply(grey, Image.new("RGB", im.size, (92, 116, 176)))
    return ImageEnhance.Contrast(deep).enhance(1.12)

def roof(d, x, y, w, h, fill, tier=1):
    """A hipped roof with turned-up eaves, its ridge at y - h."""
    lift = h * 0.34
    d.polygon([(x - w * .62, y - lift), (x - w * .5, y), (x + w * .5, y), (x + w * .62, y - lift), (x + w * .42, y - h * .42), (x + w * .26, y - h), (x - w * .26, y - h), (x - w * .42, y - h * .42)], fill=fill, outline=INK, width=3 * S // 2)
    d.line([(x - w * .3, y - h), (x + w * .3, y - h)], fill=INK, width=4 * S // 2)

def lamp(glow, d, x, y, r):
    d.ellipse([x - r, y - r * 1.25, x + r, y + r * 1.25], fill=(255, 226, 150, 255))
    ImageDraw.Draw(glow).ellipse([x - r * 4, y - r * 4, x + r * 4, y + r * 4], fill=(255, 196, 96, 120))

def hall(d, glow, x, base, w, h, wall, tile, storeys=1):
    y = base
    for level in range(storeys):
        ww, hh = w * (1 - .2 * level), h * (1 - .14 * level)
        d.rectangle([x - ww / 2, y - hh, x + ww / 2, y], fill=wall, outline=INK, width=S)
        n = max(2, int(ww / (26 * S)))
        for i in range(n):
            wx = x - ww / 2 + ww * (i + .5) / n
            d.rectangle([wx - 5 * S, y - hh * .72, wx + 5 * S, y - hh * .2], fill=(255, 214, 132, 255), outline=INK, width=S)
            ImageDraw.Draw(glow).ellipse([wx - 20 * S, y - hh * .5 - 20 * S, wx + 20 * S, y - hh * .5 + 20 * S], fill=(255, 190, 92, 62))
        roof(d, x, y - hh, ww * 1.12, h * .62, tile)
        y -= hh + h * .5
    return y

def city(w, h):
    """The city upright, its foot at the bottom of the picture."""
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))
    glow = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ground = (h - 74) * S
    far, near, tile, dark = (92, 118, 168, 255), (138, 164, 208, 255), (44, 66, 112, 255), (66, 90, 140, 255)
    # Behind: small houses climbing to the great tower in the middle.
    for x, wide, tall, n in [(150, 84, 44, 2), (262, 70, 40, 3), (1010, 74, 40, 3), (1120, 88, 44, 2), (384, 96, 46, 3), (890, 98, 46, 3)]:
        hall(d, glow, x * S, ground - 40 * S, wide * S, tall * S, far, dark, n)
    top = hall(d, glow, 636 * S, ground - 46 * S, 168 * S, 56 * S, (112, 138, 188, 255), tile, 4)
    d.line([(636 * S, top - 2 * S), (636 * S, top - 46 * S)], fill=INK, width=4 * S)
    lamp(glow, d, 636 * S, top - 34 * S, 5 * S)
    # The wall with its teeth, two corner towers and the gate with its round crest.
    d.rectangle([40 * S, ground - 62 * S, 1232 * S, ground], fill=near, outline=INK, width=2 * S)
    for x in range(40, 1232, 24):
        d.rectangle([x * S, ground - 74 * S, (x + 13) * S, ground - 61 * S], fill=near, outline=INK, width=S)
    for row, y in enumerate((46, 31, 16)):
        d.line([(40 * S, ground - y * S), (1232 * S, ground - y * S)], fill=(108, 134, 182, 255), width=S)
        for x in range(60 + 24 * (row % 2), 1230, 48):
            d.line([(x * S, ground - y * S), (x * S, ground - (y - 15) * S)], fill=(108, 134, 182, 255), width=S)
    for x in (86, 1186):
        d.rectangle([(x - 44) * S, ground - 104 * S, (x + 44) * S, ground], fill=near, outline=INK, width=2 * S)
        hall(d, glow, x * S, ground - 104 * S, 80 * S, 40 * S, far, tile, 2)
    d.rectangle([546 * S, ground - 112 * S, 726 * S, ground], fill=(156, 180, 220, 255), outline=INK, width=2 * S)
    roof(d, 636 * S, ground - 112 * S, 214 * S, 40 * S, tile)
    d.pieslice([594 * S, ground - 82 * S, 678 * S, ground + 6 * S], 180, 360, fill=(30, 44, 82, 255), outline=INK, width=2 * S)
    d.rectangle([594 * S, ground - 40 * S, 678 * S, ground], fill=(30, 44, 82, 255))
    d.ellipse([(636 - 13) * S, ground - 106 * S, (636 + 13) * S, ground - 80 * S], fill=(232, 201, 138, 255), outline=INK, width=2 * S)
    d.ellipse([(636 - 6) * S, ground - 99 * S, (636 + 6) * S, ground - 87 * S], outline=INK, width=2 * S)
    for x in range(140, 1180, 74):
        if abs(x - 636) > 100:
            lamp(glow, d, x * S, ground - 84 * S, 4 * S)
    # The long bridge before the gate, a lamp on every post, and one person halfway over it.
    deck = [(x * S, ground + (30 - 26 * math.sin(math.pi * (x - 180) / 912)) * S) for x in range(180, 1093, 8)]
    d.polygon(deck + [(x, y + 18 * S) for x, y in reversed(deck)], fill=(170, 192, 226, 255), outline=INK, width=2 * S)
    for x in range(232, 1060, 92):
        y = ground + (48 - 26 * math.sin(math.pi * (x - 180) / 912)) * S
        d.rectangle([(x - 6) * S, y, (x + 6) * S, (h - 4) * S], fill=(120, 146, 194, 255), outline=INK, width=S)
    for x in [post for post in range(186, 1093, 46) if abs(post - 468) > 34]:
        y = ground + (30 - 26 * math.sin(math.pi * (x - 180) / 912)) * S
        d.line([(x * S, y), (x * S, y - 15 * S)], fill=INK, width=2 * S)
        lamp(glow, d, x * S, y - 18 * S, 3.4 * S)
    px, py = 468, ground + (30 - 26 * math.sin(math.pi * (468 - 180) / 912)) * S
    d.polygon([((px - 13) * S, py), ((px + 13) * S, py), ((px + 6) * S, py - 38 * S), ((px - 6) * S, py - 38 * S)], fill=(248, 244, 230, 255), outline=INK, width=2 * S)
    d.line([((px + 5) * S, py - 32 * S), ((px + 22) * S, py - 26 * S)], fill=(248, 244, 230, 255), width=5 * S)
    d.ellipse([(px - 7) * S, py - 53 * S, (px + 7) * S, py - 37 * S], fill=(236, 206, 176, 255), outline=INK, width=S)
    d.pieslice([(px - 9) * S, py - 57 * S, (px + 9) * S, py - 38 * S], 170, 370, fill=INK)
    d.line([((px + 22) * S, py - 26 * S), ((px + 22) * S, py - 19 * S)], fill=INK, width=S)
    lamp(glow, d, (px + 22) * S, py - 13 * S, 6 * S)
    glow = glow.filter(ImageFilter.GaussianBlur(9 * S))
    lit = Image.alpha_composite(im, glow)
    return lit.resize((w, h), Image.LANCZOS)

def main():
    src = Image.open("assets/art/locations/ferry_fullscreen.png").convert("RGB").resize((W, H), Image.LANCZOS)
    # The ferry's water begins at 455 of 1080; all above it moves up to the new shore.
    old = 455
    pic = Image.new("RGB", (W, H))
    pic.paste(night(src.crop((0, old - SHORE, W, old))), (0, 0))
    # Water: deep below, paler toward the far bank.
    water = Image.new("RGB", (1, H - SHORE))
    for y in range(H - SHORE):
        t = min(1, y / 520) ** .7
        water.putpixel((0, y), tuple(int(a + (b - a) * t) for a, b in zip((74, 104, 160), (20, 34, 70))))
    pic.paste(water.resize((W, H - SHORE)), (0, SHORE))
    # The mountains' own reflection, faint.
    hills = pic.crop((0, 40, W, SHORE)).transpose(Image.FLIP_TOP_BOTTOM).resize((W, 250), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2))
    fade = Image.new("L", (1, 250))
    for y in range(250):
        fade.putpixel((0, y), int(120 * (1 - y / 250)))
    pic.paste(hills, (0, SHORE), fade.resize((W, 250)))
    # The city, upside down, stirred by the ripples and thinning with depth.
    cw, ch = 1272, 470
    turned = city(cw, ch).transpose(Image.FLIP_TOP_BOTTOM)
    stirred = Image.new("RGBA", (cw + 80, ch), (0, 0, 0, 0))
    for y in range(ch):
        sway = math.sin(y * .12) * (.6 + y * .005) + math.sin(y * .043 + 1.3) * (1 + y * .012)
        stirred.paste(turned.crop((0, y, cw, y + 1)), (40 + int(round(sway)), y))
    veil = Image.new("L", (cw + 80, ch), 0)
    vd = ImageDraw.Draw(veil)
    for y in range(ch):
        vd.line([(0, y), (cw + 80, y)], fill=int(238 - 70 * y / ch))
    for _ in range(150):                                   # ripples break it into strips
        y = rnd.randint(4, ch)
        x, long = rnd.randint(-60, cw), rnd.randint(60, 300)
        vd.line([(x, y), (x + long, y)], fill=rnd.randint(60, 130), width=rnd.choice([1, 1, 2, 3]))
    stirred.putalpha(ImageChops.multiply(stirred.getchannel("A"), veil))
    left = 86
    pic.paste(stirred, (left, SHORE + 4), stirred)
    d = ImageDraw.Draw(pic, "RGBA")
    # The moon over the bank, and its broken track on the water beside the city.
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    hd.ellipse([1560 - 130, 84 - 130, 1560 + 130, 84 + 130], fill=(226, 236, 255, 90))
    pic.paste(halo.filter(ImageFilter.GaussianBlur(38)), (0, 0), halo.filter(ImageFilter.GaussianBlur(38)))
    d.ellipse([1560 - 44, 84 - 44, 1560 + 44, 84 + 44], fill=(250, 246, 226, 255), outline=(206, 214, 226, 255), width=2)
    for i in range(46):
        y = SHORE + 8 + i * 9
        half = (14 + i * 1.7) * rnd.uniform(.35, 1)
        x = 1560 + rnd.uniform(-1, 1) * (4 + i * .7)
        d.line([(x - half, y), (x + half, y)], fill=(240, 240, 226, max(30, 190 - i * 3)), width=3)
    # Long pale ripples over everything, and the line of the far bank.
    for _ in range(90):
        y = SHORE + int(rnd.random() ** 1.4 * (H - SHORE))
        x, long = rnd.randint(-100, W), rnd.randint(50, 260) * (1 + (y - SHORE) / 500)
        d.line([(x, y), (x + long, y)], fill=(176, 204, 240, rnd.randint(16, 56)), width=rnd.choice([1, 2, 2]))
    d.line([(0, SHORE), (W, SHORE)], fill=(196, 216, 244, 120), width=2)
    pic.save(OUT, optimize=True)

if __name__ == "__main__":
    main()
