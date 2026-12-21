"""python tools/crop.py out.png w h img1:x,y,w,h[:label] ... - tiles crops, each scaled to w x h (nearest when enlarged)"""
import sys
from PIL import Image, ImageDraw
out, w, h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); cells = []
for a in sys.argv[4:]:
    p = a.split("|"); im = Image.open(p[0]).convert("RGB")
    if len(p) > 1 and p[1]:
        x, y, cw, ch = map(int, p[1].split(",")); im = im.crop((x, y, x + cw, y + ch))
    k = min(w / im.width, h / im.height); im = im.resize((round(im.width * k), round(im.height * k)), Image.NEAREST if k > 1 else Image.LANCZOS)
    c = Image.new("RGB", (w, h)); c.paste(im, ((w - im.width) // 2, (h - im.height) // 2))
    if len(p) > 2: ImageDraw.Draw(c).text((8, 6), p[2], fill=(255, 255, 255))
    cells.append(c)
import math
n = len(cells); cols = 1 if n == 1 else 2 if n <= 8 else 3; rows = math.ceil(n / cols)
s = Image.new("RGB", (cols * w + (cols - 1) * 6, rows * h + (rows - 1) * 6), (60, 60, 60))
for i, c in enumerate(cells): s.paste(c, ((i % cols) * (w + 6), (i // cols) * (h + 6)))
s.save(out)
