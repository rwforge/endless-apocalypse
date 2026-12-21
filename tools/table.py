"""python tools/table.py set-name - luma of the cycle strip against the prompt's table, phase by phase"""
import sys, glob, re, os
from metrics import stats
T = {"dark": (0, 80, .02, .03, .05, .25, 0), "approach": (80, 130, .015, .11, .25, .75, 0), "rain": (130, 180, .10, .30, .84, .98, 6), "burnt": (180, 240, .02, .08, .30, .80, 1)}
rows = sorted((int(re.search(r"_cycle(\d+)", f)[1]), f) for f in glob.glob(f"captures/{sys.argv[1]}/_cycle*.png"))
print("  time phase      p5     p50    p99   white   target p50      target p99")
for t, f in rows:
    n, (a, b, lo, hi, l9, h9, wm) = next((k, v) for k, v in T.items() if v[0] <= t < v[1]); p, w, _ = stats(f)
    m = ("" if lo * .97 <= p[1] <= hi * 1.03 else " p50") + ("" if l9 * .97 <= p[3] <= h9 * 1.03 else " p99") + ("" if w <= wm + .05 else " white") + ("" if p[0] >= .0036 else " p5")
    print(f"{t:5d} {n:9s} {p[0]:.4f} {p[1]:.4f} {p[3]:.4f} {w:5.2f}   {lo:.3f} - {hi:.3f}   {l9:.2f} - {h9:.2f} {'  OUT:' + m if m else ''}")
