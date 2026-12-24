"""The beaten foe of the 胜负已分 choice (assets/art/props/beaten_<actor>.png): the duel figure's struck pose, down on
the ground — the feet gone under the robe, whose hem spreads there, the sword's point in the earth.
Run from the project root: python tools/art/make_beaten.py [actor ...]"""
import sys
from PIL import Image, ImageChops, ImageDraw, ImageFilter
OUT = "assets/art/props/beaten_%s.png"
STRUCK = 4
# Where the knee lies, from the top of the figure; the robe under it is laid out on the ground.
KNEE = .72

def beaten(name):
    sheet = Image.open("assets/art/actors/%s.png" % name).convert("RGBA"); w, h = sheet.width // 3, sheet.height // 2
    pose = sheet.crop((STRUCK % 3 * w, STRUCK // 3 * h, STRUCK % 3 * w + w, STRUCK // 3 * h + h)); pose = pose.crop(pose.getbbox())
    pose = pose.resize((pose.width * 2, pose.height * 2), Image.LANCZOS); w, h = pose.size; knee = int(h * KNEE)
    # Below the knee the cloth is folded flat: the same picture, pressed into a sixth of its height.
    flat = pose.crop((0, knee, w, int(h * .9))); flat = flat.resize((w, max(2, flat.height // 3)), Image.LANCZOS)
    im = Image.new("RGBA", (w, knee + flat.height + 12)); im.alpha_composite(pose.crop((0, 0, w, knee)), (0, 0)); im.alpha_composite(flat, (0, knee))
    # An ink line under it all, as round the rest of the figure.
    a = im.getchannel("A").point(lambda v: 255 if v > 90 else 0); line = ImageChops.subtract(ImageChops.offset(a, 0, 5), a)
    ImageDraw.Draw(line).rectangle((0, 0, w, knee - 4), fill=0)
    ink = Image.new("RGBA", im.size, (28, 26, 30, 255)); ink.putalpha(line.filter(ImageFilter.GaussianBlur(.8))); ink.alpha_composite(im); im = ink
    im = im.crop(im.getbbox()); im.save(OUT % name, optimize=True); print(name, im.size)

for actor in sys.argv[1:] or ("rogue", "zhui_bing"): beaten(actor)
