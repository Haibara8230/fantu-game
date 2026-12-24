"""The outer office of the sect after dark, its lamps lit (assets/art/scenes/sect_office_night.png), out of the picture of
it by day. Run from the project root: python tools/art/make_night_office.py"""
import random
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter

SCENES = "assets/art/scenes/"
day = Image.open(SCENES + "sect_office.png").convert("RGB"); w, h = day.size
night = ImageEnhance.Color(day).enhance(.62)
night = Image.merge("RGB", [c.point([int(v * k + a) for v in range(256)]) for c, k, a in zip(night.split(), (.27, .35, .52), (4, 8, 20))])
# The sky darker still towards the top, with stars where there was nothing but blue.
sky = Image.new("L", (w, h)); px, src = sky.load(), day.load()
for y in range(0, int(h * .62)):
    for x in range(int(w * .47), w):
        r, g, b = src[x, y]
        if b > 190 and b - r > 38: px[x, y] = 255
sky = sky.filter(ImageFilter.MinFilter(5)); stars = Image.new("RGB", (w, h)); d = ImageDraw.Draw(stars); rng = random.Random(3); at = sky.load()
for i in range(260):
    x, y = rng.randrange(w), rng.randrange(int(h * .165))
    if at[x, y]: k = rng.choice((70, 110, 170, 230)); d.ellipse([x, y, x + (k > 160), y + (k > 160)], fill=(k, k, int(k * .92)))
night = Image.composite(Image.blend(night, Image.new("RGB", (w, h), (16, 26, 54)), .45), night, sky.filter(ImageFilter.GaussianBlur(2))); night = ImageChops.add(night, stars)
# What the lamps reach keeps the colours of the day.
glow = Image.new("L", (w, h)); d = ImageDraw.Draw(glow)
for x, y, r, k in ((1128, 830, 330, 235), (829, 95, 250, 190), (130, 205, 210, 170), (802, 540, 190, 150), (1030, 545, 130, 120), (1492, 650, 120, 120), (560, 800, 330, 120)):
    one = Image.new("L", (w, h)); ImageDraw.Draw(one).ellipse([x - r, y - r, x + r, y + r], fill=k); glow = ImageChops.lighter(glow, one.filter(ImageFilter.GaussianBlur(r * .42)))
warm = Image.merge("RGB", [c.point([min(255, int(v * k)) for v in range(256)]) for c, k in zip(day.split(), (1.02, .82, .56))])
night = Image.composite(warm, night, glow.point([int(v * .8) for v in range(256)]))
flame = Image.new("RGB", (w, h)); d = ImageDraw.Draw(flame)
for x, y, a, b in ((1128, 836, 30, 46), (829, 96, 30, 42), (130, 207, 18, 28), (802, 536, 14, 34), (1030, 548, 11, 18), (1492, 652, 11, 18)): d.ellipse([x - a, y - b, x + a, y + b], fill=(255, 196, 104))
night = ImageChops.screen(night, flame.filter(ImageFilter.GaussianBlur(9))); night = ImageChops.screen(night, flame.filter(ImageFilter.GaussianBlur(46)))
night.save(SCENES + "sect_office_night.png", optimize=True); print(night.size)
