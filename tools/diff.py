"""python tools/diff.py a.png b.png - largest and mean difference in 8-bit steps"""
import sys, numpy as np
from PIL import Image
a, b = (np.asarray(Image.open(p).convert("RGB"), np.int16) for p in sys.argv[1:3]); d = np.abs(a - b)
print(f"max {d.max()}  mean {d.mean():.4f}  pixels differing {(d.max(2) > 0).mean() * 100:.3f}%")
