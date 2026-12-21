"""python tools/ask.py out.png picture.png x,y,w,h ref.png x,y,w,h - the picture with a spot outlined, that spot enlarged, and a reference spot beside it"""
import sys
from PIL import Image, ImageDraw
out, pic, box, ref, rbox = sys.argv[1:6]; x, y, w, h = map(int, box.split(",")); rx, ry, rw, rh = map(int, rbox.split(","))
a = Image.open(pic).convert("RGB"); W = 1720; k = W / a.width; s = Image.new("RGB", (W, round(a.height * k) + 6 + 570), (24, 24, 26))
s.paste(a.resize((W, round(a.height * k)), Image.LANCZOS), (0, 0)); ImageDraw.Draw(s).rectangle([x * k, y * k, (x + w) * k, (y + h) * k], outline=(120, 220, 255), width=3)
Y = round(a.height * k) + 6
s.paste(a.crop((x, y, x + w, y + h)).resize((857, 570), Image.LANCZOS), (0, Y)); s.paste(Image.open(ref).convert("RGB").crop((rx, ry, rx + rw, ry + rh)).resize((857, 570), Image.LANCZOS), (863, Y)); s.save(out)
