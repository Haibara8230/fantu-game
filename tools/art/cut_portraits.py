"""Cuts the painted half figures (assets/art/portraits) out of their plain ground into assets/art/standing, so
that people can stand in a scene. The ground is taken from the border inward: only what is connected to the
edge and close to its colour goes, so the same green in a robe stays. A picture whose border is no plain
ground is left alone. Run from the project root: python tools/art/cut_portraits.py [id ...]"""
import math, os, sys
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

def hem(im):
    """A sleeve that runs off the picture's side ends there in a straight cut: it gets an edge of its own, drawn
    in a little and inked like the rest of the outline."""
    w, h = im.size
    k = w / 512
    alpha = im.getchannel("A").load()
    for side in (0, 1):
        at = (lambda d: d) if side == 0 else (lambda d: w - 1 - d)
        runs = []
        for y in (y for y in range(h) if alpha[at(1), y] > 150):
            if runs and y - runs[-1][1] <= int(6 * k):
                runs[-1][1] = y
            else:
                runs.append([y, y])
        for y0, y1 in runs:
            if y1 - y0 < 26 * k:
                continue
            low = y1 >= h - 3
            def inset(y):
                ease = min((y - y0) / (34 * k), 1, 1 if low else (y1 - y) / (34 * k))
                return k * (1 + 9 * math.sqrt(max(0, ease)) + 2.4 * math.sin((y - y0) / max(1, y1 - y0) * 5.2 + side))
            ys = list(range(max(0, y0 - 1), y1 + 2, 3))
            if ys[-1] < y1 + 1:
                ys.append(y1 + 1)
            line = [(inset(y) if side == 0 else w - 1 - inset(y), y) for y in ys]
            out = -4 if side == 0 else w + 4
            keep = Image.new("L", (w * 2, h * 2), 255)
            ImageDraw.Draw(keep).polygon([(out * 2, line[0][1] * 2)] + [(x * 2, y * 2) for x, y in line] + [(out * 2, line[-1][1] * 2)], fill=0)
            ink = Image.new("L", (w * 2, h * 2), 0)
            nudge = 1.1 * k if side == 0 else -1.1 * k
            ImageDraw.Draw(ink).line([((x + nudge) * 2, y * 2) for x, y in line], fill=235, width=max(3, int(4.2 * k)), joint="curve")
            mask = im.getchannel("A")
            inked = im.convert("RGB")
            inked.paste((40, 34, 36), (0, 0), ImageChops.multiply(ink.resize((w, h), Image.LANCZOS), mask))
            im = inked.convert("RGBA")
            im.putalpha(ImageChops.multiply(mask, keep.resize((w, h), Image.LANCZOS)))
    return im

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    names = sys.argv[1:] or sorted(f[:-4] for f in os.listdir(SRC) if f.endswith(".png"))
    left = []
    for name in names:
        figure = cut(SRC + name + ".png", CLOSER.get(name, NEAR), POCKETS.get(name))
        if figure is None:
            left.append(name)
        else:
            hem(figure).save(OUT + name + ".png", optimize=True)
    print("cut %d, left %d: %s" % (len(names) - len(left), len(left), " ".join(left)))
