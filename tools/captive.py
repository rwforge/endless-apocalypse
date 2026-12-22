# called by captive.mjs: triangles drawn far to near, skin lets some light through
import json, sys
from PIL import Image, ImageDraw
m = json.load(open(sys.argv[1])); I = m["i"]; S = 700; out = Image.new("RGB", (S * len(m["poses"]), S), (0, 0, 0))
for n, v in enumerate(m["poses"]):
    im = Image.new("RGB", (S, S), (20, 6, 4)); d = ImageDraw.Draw(im, "RGBA"); d.ellipse((S * .04, S * .04, S * .96, S * .96), fill=(226, 92, 30, 255)); f = lambda p: (S / 2 + p[0] * S * .46, S / 2 - p[1] * S * .46)
    tri = sorted((I[i:i + 3] for i in range(0, len(I), 3)), key=lambda t: sum(v[k][2] for k in t))
    for t in tri: d.polygon([f(v[k]) for k in t], fill=(26, 6, 6, 205 if v[t[0]][3] == 1 else 255))
    out.paste(im, (S * n, 0))
out.save(sys.argv[1].replace(".json", ".png"))
