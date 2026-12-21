"""python tools/cycle.py <recording.mp4> <scene seconds a frame> : brightness by phase and the two flash rules, over a whole recorded cycle"""
import subprocess, sys, numpy as np
from metrics import LUT
W, H = 430, 180; dt = float(sys.argv[2])
p = subprocess.Popen(["ffmpeg", "-loglevel", "error", "-i", sys.argv[1], "-vf", f"scale={W}:{H}:flags=area", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
L = []
while True:
    b = p.stdout.read(W * H * 3)
    if len(b) < W * H * 3: break
    L.append((LUT[np.frombuffer(b, np.uint8).reshape(-1, 3)] @ np.array([.2126, .7152, .0722])).astype(np.float32))
L = np.array(L); t = np.arange(len(L)) * dt; q = np.percentile(L, [5, 50, 99], axis=1); left = L.reshape(len(L), H, W)[:, :, :W // 4]
for n, a, b in [("dark", 0, 80), ("approach", 80, 130), ("rain", 130, 180), ("burnt", 180, 240)]:
    s = (t >= a) & (t < b); r = lambda v: "%.3f / %.3f / %.3f" % tuple(np.percentile(v[s], [5, 50, 95]))
    print(f"{n:9} median luma {r(q[1])}   99th percentile {r(q[2])}   darkest 5% {q[0][s].min():.4f}")
k = max(1, round(.5 / dt)); m = q[1]; rise = max((m[j] / m[max(0, j - k):j + 1].min(), t[j]) for j in range(len(m)))
j = max(1, round(.33 / dt)); area = [((L[i] - L[i - j]) > .1).mean() for i in range(j, len(L))]; i = int(np.argmax(area))
print(f"largest rise of the median within 0.5 s: x{rise[0]:.2f} at {rise[1]:.1f} s (allowed x2)"); print(f"largest area brightening by 0.1 within a third of a second: {area[i] * 100:.1f}% at {t[i + j]:.1f} s (a flash starts at 25%)")
d = np.abs(np.diff(L.reshape(len(L), H, W), axis=0)).mean(axis=(0, 1)); c = [d[W // 4 * i:W // 4 * (i + 1)].mean() for i in range(4)]
print("movement by quarter of the frame, left to right: " + " ".join(f"{x / c[0]:.2f}" for x in c) + " (left is 1)")
