"""python tools/pops.py <recording.mp4> <scene seconds a frame> : places that jump from one frame to the next while the frames before and after are calm"""
import subprocess, sys, numpy as np
W, H, B = 860, 360, 20; dt = float(sys.argv[2])
p = subprocess.Popen(["ffmpeg", "-loglevel", "error", "-i", sys.argv[1], "-vf", f"scale={W}:{H}:flags=area,format=gray", "-f", "rawvideo", "-"], stdout=subprocess.PIPE)
prev = None; D = []
while True:
    b = p.stdout.read(W * H)
    if len(b) < W * H: break
    f = np.frombuffer(b, np.uint8).reshape(H, W).astype(np.float32); f = f.reshape(H // B, B, W // B, B).mean(axis=(1, 3))
    if prev is not None: D.append(np.abs(f - prev))
    prev = f
D = np.array(D); n = np.maximum(np.maximum(D[:-2], D[2:]), 0.4); J = D[1:-1] / n * (D[1:-1] > 4.0)
seen = []
for k in np.argsort(J.ravel())[::-1]:
    i, y, x = np.unravel_index(k, J.shape); v = J[i, y, x]
    if v < 3 or len(seen) >= 12: break
    if any(abs(i - a) < 3 and abs(y - b) < 4 and abs(x - c) < 4 for a, b, c in seen): continue
    seen.append((i, y, x)); print(f"{(i + 2) * dt:7.2f} s  at {(x + .5) * B / W:.2f}, {(y + .5) * B / H:.2f} of the frame: {D[i + 1, y, x]:.1f} levels, {v:.1f} times its neighbours in time")
print(f"{len(seen)} jumps")
