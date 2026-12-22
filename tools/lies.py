import json, sys; from PIL import Image, ImageDraw
m = json.load(open("captures/dragon/lies.json")); v = m["v"]; I = m["i"]; S = 1000; im = Image.new("L", (S, S), 255); d = ImageDraw.Draw(im); f = lambda p: (S / 2 + p[0] * S * .42, S / 2 - p[1] * S * .42); z = [p[2] for p in v]; lo, hi = min(z), max(z)
t = sorted((tuple(I[a:a + 3]) for a in range(0, len(I), 3)), key=lambda q: -sum(z[i] for i in q)); d.ellipse((S * .08, S * .08, S * .92, S * .92), fill=225, outline=0)
for q in t: g = int(30 + 150 * (sum(z[i] for i in q) / 3 - lo) / (hi - lo)); d.polygon([f(v[i]) for i in q], fill=g, outline=max(g - 22, 0))
e = f(m["eye"]); d.ellipse((e[0] - 14, e[1] - 14, e[0] + 14, e[1] + 14), outline=255, width=3); im.save("captures/dragon/lies.png")
