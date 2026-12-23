"""Qoya teksturasi (vaqtinchalik, protsedura): python3 tools/tex_qoya.py -> tex/qoya.jpg (uzluksiz takrorlanadi)."""
import os
import numpy as np
from PIL import Image

N = 1024
rng = np.random.default_rng(7)
fx = np.fft.fftfreq(N)[:, None]
fy = np.fft.fftfreq(N)[None, :]
f = np.sqrt(fx * fx + fy * fy)
f[0, 0] = 1.0


def spec(beta, stretch=1.0):
    ff = np.sqrt((fx * stretch) ** 2 + fy * fy)
    ff[0, 0] = 1.0
    a = rng.normal(size=(N, N)) + 1j * rng.normal(size=(N, N))
    x = np.fft.ifft2(a / ff ** beta).real
    return (x - x.min()) / (x.max() - x.min())


base = spec(1.7)
strata = spec(1.9, 0.25)                      # gorizontal qatlamlar
fine = spec(0.9)
crack = 1.0 - np.abs(spec(1.5) * 2.0 - 1.0)   # tizma chiziqlar
crack = np.clip((crack - 0.9) * 10.0, 0, 1)
v = base * 0.5 + strata * 0.3 + fine * 0.2
v = (v - v.min()) / (v.max() - v.min())
v = v * 0.75 + 0.2 - crack * 0.35
warm = spec(1.8)
r = v * (0.95 + warm * 0.12)
g = v * (0.93 + warm * 0.05)
b = v * (0.9 - warm * 0.06)
img = np.clip(np.stack([r, g, b], -1) * 190 + 20, 0, 255).astype(np.uint8)
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tex", "qoya.jpg")
Image.fromarray(img).save(out, quality=92)
print(out)
