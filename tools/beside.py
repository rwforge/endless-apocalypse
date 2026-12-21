"""python tools/beside.py out.png ours.png reference.png - ours on top at full width, the reference below at the same width scale, captions outside the pictures"""
import sys
from PIL import Image, ImageDraw, ImageFont
out, ours, ref = sys.argv[1:4]; W = 1720
a = Image.open(ours).convert("RGB"); b = Image.open(ref).convert("RGB")
a = a.resize((W, round(a.height * W / a.width)), Image.LANCZOS); b = b.resize((round(b.width * 720 / b.height), 720), Image.LANCZOS)
pad = 34
s = Image.new("RGB", (W, a.height + b.height + pad * 2), (24, 24, 26)); 
def text(x, y, t):  # the built-in bitmap font, doubled: TrueType draws boxes on this machine
    c = Image.new("RGB", (len(t) * 6 + 4, 12), (24, 24, 26)); ImageDraw.Draw(c).text((0, 0), t, fill=(205, 205, 205), font=ImageFont.load_default())
    s.paste(c.resize((c.width * 2, c.height * 2), Image.NEAREST), (x, y))
text(8, 5, "ours"); s.paste(a, (0, pad))
text(8, pad + a.height + 5, "film frame"); s.paste(b, ((W - b.width) // 2, pad * 2 + a.height))
s.save(out)
