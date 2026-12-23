"""Eski yog'och taxta teksturasi (vaqtinchalik, protsedura): python3 tools/tex_yogoch.py -> tex/yogoch.jpg"""
import os
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(3)
fx = np.fft.fftfreq(N)[:, None]
fy = np.fft.fftfreq(N)[None, :]


def spec(beta, sx=1.0, sy=1.0):
    ff = np.sqrt((fx * sx) ** 2 + (fy * sy) ** 2)
    ff[0, 0] = 1.0
    a = rng.normal(size=(N, N)) + 1j * rng.normal(size=(N, N))
    x = np.fft.ifft2(a / ff ** beta).real
    return (x - x.min()) / (x.max() - x.min())


grain = spec(1.3, 14.0, 0.6)          # tolalar gorizontal cho'zilgan
broad = spec(2.0, 3.0, 1.0)
fine = spec(0.6, 6.0, 0.8)
v = grain * 0.55 + broad * 0.3 + fine * 0.15
v = (v - v.min()) / (v.max() - v.min())
lines = np.clip((np.abs(np.sin(grain * 38.0)) - 0.9) * 8.0, 0, 1)
v = v * 0.7 + 0.25 - lines * 0.22
grey = spec(1.8)
r = v * (0.62 + grey * 0.1)
g = v * (0.5 + grey * 0.1)
b = v * (0.4 + grey * 0.13)
img = np.clip(np.stack([r, g, b], -1) * 255 + 12, 0, 255).astype(np.uint8)
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tex", "yogoch.jpg")
Image.fromarray(img).save(out, quality=92)
print(out)
