"""Where the head is in each standing figure (assets/art/standing): the middle and half the width of it as shares
of the picture's width, the top and the middle as shares of its height. Kept in data/art.json `standing_heads`,
for the marks of feeling beside it (scripts/ui/mood.gd). Prints the lines to paste."""
import glob, math, os
from PIL import Image

def head(path):
    a = Image.open(path).convert("RGBA").getchannel("A").resize((128, 160)); w, h = a.size; px = a.load()
    rows = [[x for x in range(w) if px[x, y] > 60] for y in range(h)]
    top = next(y for y in range(h) if len(rows[y]) > 4)
    near = [x for y in range(top + 4, top + 34) for x in rows[y]]
    middle = sorted(near)[len(near) // 2]; near = [x for x in near if abs(x - middle) < 34]
    middle = sum(near) / len(near); half = 1.75 * math.sqrt(sum((x - middle) ** 2 for x in near) / len(near))
    return round(middle / w, 3), round(half / w, 3), round(top / h, 3), round((top + 26) / h, 3)

if __name__ == "__main__":
    lines = ['    "%s": [%s, %s, %s, %s]' % ((os.path.basename(p)[:-4],) + head(p)) for p in sorted(glob.glob("assets/art/standing/*.png"))]
    print(",\n".join(lines))
