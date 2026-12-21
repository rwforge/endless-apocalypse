"""Shimmer in consecutive frames: size of the second difference in time, which steady motion leaves near zero.
python tools/flicker.py dir -> mean, p99 in 8-bit steps, and a map of where it is"""
import sys, glob, numpy as np
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + "/[0-9]*.png")); a = [np.asarray(Image.open(p).convert("L"), np.float32) for p in f]
d = np.mean([np.abs(a[i - 1] - 2 * a[i] + a[i + 1]) for i in range(1, len(a) - 1)], 0)
print(f"{len(f)} frames  second difference mean {d.mean():.2f}  p99 {np.percentile(d, 99):.2f}  max {d.max():.1f}")
Image.fromarray(np.clip(d * 12, 0, 255).astype(np.uint8)).save(sys.argv[1] + "/flicker.png")
