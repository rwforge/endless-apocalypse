import sys, json; from PIL import Image, ImageDraw
m = json.load(open(sys.argv[1])); I = m["i"]; S = 3
def pose(v, w):
    h = round(w * .72); im = Image.new("L", (w * S, h * S), 255); d = ImageDraw.Draw(im); xs = v[0::3]; ys = v[1::3]; cx = (max(xs) + min(xs)) / 2; cy = (max(ys) + min(ys)) / 2; k = w * S / 2.35
    p = [(w * S / 2 + (x - cx) * k, h * S / 2 - (y - cy) * k) for x, y in zip(xs, ys)]
    for a in range(0, len(I), 3): d.polygon([p[I[a]], p[I[a + 1]], p[I[a + 2]]], fill=0, outline=0)
    return im.resize((w, h), Image.LANCZOS)
for w in (190, 750):
    t = [pose(v, w) for v in m["poses"]]; s = Image.new("L", (t[0].width * 4 + 30, t[0].height * 2 + 10), 255)
    for i, a in enumerate(t): s.paste(a, ((i % 4) * (a.width + 10), (i // 4) * (a.height + 10)))
    s.save(f"{sys.argv[2]}/poses_{w}.png")
print("drawn")
