import sys, glob, numpy as np
from PIL import Image
a = np.stack([np.asarray(Image.open(f).convert("RGB")).astype(np.float32).mean(axis=2) for f in sorted(glob.glob(sys.argv[1] + "/*.png"))])
s = np.abs(np.diff(a, axis=0)).mean(axis=0) # mean change from frame to frame, in levels of 255; the dither alone gives about 0.6
Image.fromarray(np.clip(s * 18, 0, 255).astype(np.uint8)).resize((1720, 720), Image.BOX).save(sys.argv[2])
def r(n, m): print(f"{n:24} mean {m.mean():.2f}  p95 {np.percentile(m, 95):.2f}  p99 {np.percentile(m, 99):.2f}  over 6 levels {(m > 6).mean() * 100:.2f}%")
r("whole frame", s)
for b in sys.argv[3:]: x, y, w, h = map(int, b.split(",")); r(b, s[y:y + h, x:x + w])
