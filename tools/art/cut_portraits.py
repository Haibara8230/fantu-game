"""Cuts the painted half figures (assets/art/portraits) out of their plain ground into assets/art/standing, so
that people can stand in a scene. The ground is taken from the border inward: only what is connected to the
edge and close to its colour goes, so the same green in a robe stays. A picture whose border is no plain
ground is left alone. Run from the project root: python tools/art/cut_portraits.py [id ...]"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

SRC, OUT = "assets/art/portraits/", "assets/art/standing/"
NEAR = 17
# Robes nearly the ground's own colour want a closer look.
CLOSER = {"wounded": 9}
# Ground seen between locks of hair, shut off from the border: anything this near its colour goes too, down
# to that share of the picture's height and across to that share of its width.
POCKETS = {"mei_sanniang": (34, 1, 1), "wen_zhaoxue": (13, 1, 1), "bai_tinglan": (20, .72, .33)}

def cut(path, near=NEAR, pocket=None):
    im = Image.open(path).convert("RGB")
    w, h = im.size
    top = [im.getpixel((x, y)) for x in range(0, w, 8) for y in (2, 10)]
    ground = tuple(sorted(c[i] for c in top)[len(top) // 2] for i in range(3))
    if sum(max(abs(a - b) for a, b in zip(c, ground)) < 30 for c in top) < len(top) * .7:
        return None
    # 255 where the colour is the ground's.
    apart = ImageChops.difference(im.filter(ImageFilter.MedianFilter(3)), Image.new("RGB", im.size, ground))
    r, g, b = apart.split()
    far = ImageChops.lighter(ImageChops.lighter(r, g), b)
    # A robe as dark as the ground is told from it by its hue: how much bluer than green it is.
    red, green, blue = im.filter(ImageFilter.MedianFilter(3)).split()
    hue = ImageChops.subtract(blue, green, 1, 128)
    off = hue.point(lambda v: min(255, int(abs(v - 128 - (ground[2] - ground[1])) * 1.9)))
    far = ImageChops.lighter(far, off)
    like = far.point(lambda v: 255 if v < near else 0)
    field = Image.new("L", (w + 2, h + 2), 0)
    field.paste(like, (1, 1))
    ImageDraw.Draw(field).rectangle([0, 0, w + 1, h + 1], outline=255)
    # The bottom edge is where the figure is cut off, not a way in.
    ImageDraw.Draw(field).line([(0, h + 1), (w + 1, h + 1)], fill=0)
    ImageDraw.floodfill(field, (0, 0), 128)
    mask = field.crop((1, 1, w + 1, h + 1)).point(lambda v: 0 if v == 128 else 255)
    if pocket:
        holes = far.point(lambda v: 255 if v < pocket[0] else 0).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(5))
        holes.paste(0, (0, int(h * pocket[1]), w, h))
        holes.paste(0, (int(w * pocket[2]), 0, w, h))
        mask = ImageChops.subtract(mask, holes)
    mask = mask.filter(ImageFilter.MinFilter(5)).filter(ImageFilter.GaussianBlur(.8))
    out = im.convert("RGBA")
    out.putalpha(mask)
    return out

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or sorted(f[:-4] for f in os.listdir(SRC) if f.endswith(".png"))
    left = []
    for name in names:
        figure = cut(SRC + name + ".png", CLOSER.get(name, NEAR), POCKETS.get(name))
        if figure is None:
            left.append(name)
        else:
            figure.save(OUT + name + ".png", optimize=True)
    print("cut %d, left %d: %s" % (len(names) - len(left), len(left), " ".join(left)))
