"""Give the pool portraits that were painted on a sky-blue ground the grey-green ground of all the others.

The robes of a sect's disciples are recoloured by their blue (assets/shaders/robe.gdshader), so no blue may be
left behind the figure. Run once; a portrait whose ground is already grey-green is left alone.
"""
import colorsys
import glob
import sys
from collections import deque
from PIL import Image, ImageFilter

GROUND = (103, 124, 117)


def corner(image):
    w, _ = image.size
    spots = [image.getpixel((x, y)) for x in (4, 12, w - 13, w - 5) for y in (4, 12, 24)]
    return tuple(sorted(c[i] for c in spots)[len(spots) // 2] for i in range(3))


def even(path):
    image = Image.open(path).convert("RGB")
    base = corner(image)
    hue, sat, _ = colorsys.rgb_to_hsv(*[v / 255 for v in base])
    if not (0.50 < hue < 0.70 and sat > 0.22):
        return False
    w, h = image.size
    px = image.load()

    def near(at, wide):
        return sum(abs(a - b) for a, b in zip(px[at], base)) < wide

    # The ground that touches the edges, and the pockets of the same colour among the hair.
    mask = Image.new("L", (w, h), 0)
    mp = mask.load()
    queue = deque()
    for x in range(w):
        for y in (0, h - 1):
            if near((x, y), 60) and y == 0:
                mp[x, y] = 255
                queue.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if near((x, y), 60 if y < h // 2 else 36) and not mp[x, y]:
                mp[x, y] = 255
                queue.append((x, y))
    while queue:
        x, y = queue.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not mp[nx, ny] and near((nx, ny), 66):
                mp[nx, ny] = 255
                queue.append((nx, ny))
    # A disciple's own trimmings are blue too: below the shoulders only the others are searched.
    for y in range(int(h * 0.62) if "disciple_" in path else h):
        for x in range(w):
            if not mp[x, y] and near((x, y), 34):
                mp[x, y] = 255
    grown = mask.filter(ImageFilter.MaxFilter(5))
    gp = grown.load()
    for y in range(h):
        for x in range(w):
            if not gp[x, y]:
                continue
            c = px[x, y]
            if mp[x, y]:
                px[x, y] = tuple(max(0, min(255, GROUND[i] + (c[i] - base[i]))) for i in range(3))
                continue
            # The soft rim: as far as it is the ground's blue, it becomes the new ground's.
            r, g, b = c
            blue = max(0.0, min(1.0, (b - r) / max(1, base[2] - base[0])))
            px[x, y] = tuple(max(0, min(255, int(c[i] + (GROUND[i] - base[i]) * blue))) for i in range(3))
    image.save(path)
    return True


if __name__ == "__main__":
    done = [f for f in sorted(glob.glob((sys.argv[1] if len(sys.argv) > 1 else "assets/local/portraits/pool") + "/*/*.png")) if even(f)]
    print("\n".join(done), len(done))
