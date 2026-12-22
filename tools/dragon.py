import sys, json; from PIL import Image, ImageDraw
m = json.load(open(sys.argv[1])); I = m["i"]; S = 3
def pose(v, w, shade=False):
    h = round(w * .72); im = Image.new("L", (w * S, h * S), 255); d = ImageDraw.Draw(im); xs = v[0::4]; ys = v[1::4]; zs = v[3::4]; cx = (max(xs) + min(xs)) / 2; cy = (max(ys) + min(ys)) / 2; k = w * S / 2.35
    p = [(w * S / 2 + (x - cx) * k, h * S / 2 - (y - cy) * k) for x, y in zip(xs, ys)]; t = [(I[a], I[a + 1], I[a + 2]) for a in range(0, len(I), 3)]
    if shade: t.sort(key=lambda q: -(zs[q[0]] + zs[q[1]] + zs[q[2]])); lo, hi = min(zs), max(zs)
    for a, b, c in t: g = int(40 + 170 * ((zs[a] + zs[b] + zs[c]) / 3 - lo) / (hi - lo + 1e-6)) if shade else 0; d.polygon([p[a], p[b], p[c]], fill=g, outline=max(g - 25, 0) if shade else 0)
    return im.resize((w, h), Image.LANCZOS)
for w in (190, 750):
    t = [pose(v, w) for v in m["poses"]]; s = Image.new("L", (t[0].width * 4 + 30, t[0].height * 2 + 10), 255)
    for i, a in enumerate(t): s.paste(a, ((i % 4) * (a.width + 10), (i // 4) * (a.height + 10)))
    s.save(f"{sys.argv[2]}/poses_{w}.png")
pose(m["poses"][0], 1100, True).save(f"{sys.argv[2]}/shaded.png"); print("drawn")
