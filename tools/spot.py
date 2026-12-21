"""python tools/spot.py <out> <ours> <x,y,w,h> <film frame> <title> : our frame with the spot outlined, the spot enlarged, the film frame beside it"""
import sys; from PIL import Image, ImageDraw
out, ours, box, ref, title = sys.argv[1:6]; x, y, w, h = map(int, box.split(",")); a = Image.open(ours).convert("RGB"); r = Image.open(ref).convert("RGB")
d = ImageDraw.Draw(a); crop = a.crop((x, y, x + w, y + h)); [d.rectangle((x - i, y - i, x + w + i, y + h + i), outline=(255, 255, 255)) for i in range(5)]
W, H = 2400, 640; s = Image.new("RGB", (W, 40 + 1005 + 20 + H), (24, 24, 26)); s.paste(a.resize((W, 1005), Image.LANCZOS), (0, 40))
def fit(im, X, bw):
    k = min(bw / im.width, H / im.height); im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS); s.paste(im, (X + (bw - im.width) // 2, 1065 + (H - im.height) // 2))
fit(crop, 0, W // 2 - 10); fit(r, W // 2 + 10, W // 2 - 10); t = ImageDraw.Draw(s); t.text((12, 14), title + "    (top: ours, spot outlined; below left: the spot enlarged; below right: the film)", fill=(235, 235, 235)); s.save(out)
