"""Luma of captures as reference/README.md defines it: python tools/metrics.py a.png [b.png ...]"""
import sys, numpy as np
from PIL import Image
LUT = np.where(np.arange(256) / 255 <= 0.04045, np.arange(256) / 255 / 12.92, ((np.arange(256) / 255 + 0.055) / 1.055) ** 2.4)
def stats(path):
    a = np.asarray(Image.open(path).convert("RGB")); l = LUT[a] @ np.array([0.2126, 0.7152, 0.0722])
    p = np.percentile(l, [5, 50, 95, 99]); dark = a[l <= p[0]].mean(0)
    return p, (a.min(2) >= 245).mean() * 100, dark
if __name__ == "__main__":
    for f in sys.argv[1:]:
        p, w, d = stats(f)
        print(f"{f.replace(chr(92), '/').split('/')[-1]:34s} p5 {p[0]:.4f}  p50 {p[1]:.4f}  p95 {p[2]:.4f}  p99 {p[3]:.4f}  white {w:.2f}%  darkest rgb {d.round().astype(int).tolist()}")
