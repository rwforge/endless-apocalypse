import sys, glob, numpy as np
from metrics import LUT
from PIL import Image
f = sorted(glob.glob(sys.argv[1] + "/*.png")); L = [LUT[np.asarray(Image.open(p).convert("RGB"))] @ np.array([.2126, .7152, .0722]) for p in f]
m = np.array([np.median(x) for x in L]); r = max((m[j] / m[max(0, j - 12):j + 1].min(), j) for j in range(len(m)))
# a flash: a quarter of the frame rises by a tenth of full brightness and falls again (the usual safety definition)
a = np.array([x.reshape(-1)[::7] for x in L]); up = np.array([((a[j] - a[max(0, j - 8)]) > .1).mean() for j in range(len(a))])
print(f"from {float(sys.argv[2]):.0f} s: {len(f)} frames, median {m.min():.4f} to {m.max():.4f}, largest rise in 0.5 s x{r[0]:.2f} at {float(sys.argv[2]) + r[1] / 24:.1f} s, largest area rising by 0.1 at once {up.max() * 100:.1f}% (a flash starts at 25%)")
