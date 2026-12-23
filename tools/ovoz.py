"""Tabiat tovushlarini sintez qiladi (tayyor yozuv ishlatilmaydi): python3 tools/ovoz.py -> audio/*.wav
Keyin: godot --headless --path . --import"""
import os
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(21)
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")
os.makedirs(OUT, exist_ok=True)


def t(d): return np.arange(int(d * SR)) / SR
def noise(d): return rng.uniform(-1, 1, int(d * SR))
def bp(x, lo, hi, o=2): return signal.sosfilt(signal.butter(o, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band", output="sos"), x)
def lp(x, f, o=2): return signal.sosfilt(signal.butter(o, f / (SR / 2), "low", output="sos"), x)
def hp(x, f, o=2): return signal.sosfilt(signal.butter(o, f / (SR / 2), "high", output="sos"), x)


def fade(x, a=0.004, r=0.02):
    n1, n2 = int(a * SR), int(r * SR)
    x = x.copy()
    x[:n1] *= np.linspace(0, 1, n1)
    x[-n2:] *= np.linspace(1, 0, n2)
    return x


def seamless(x, xf=1.0):
    n = int(round(xf * SR))
    w = np.linspace(0, 1, n)
    out = x[:len(x) - n].copy()
    out[:n] = x[:n] * w + x[-n:] * (1 - w)
    return out


def save(name, x, peak=0.8):
    x = x / max(np.abs(x).max(), 1e-9) * peak
    wavfile.write(os.path.join(OUT, name + ".wav"), SR, (x * 32767).astype(np.int16))
    print("%-11s %.2f s" % (name, len(x) / SR))


def slow(d, f):
    """0..1 oralig'ida sekin o'zgaruvchi tasodifiy egri."""
    x = lp(noise(d), f, 2)
    return (x - x.min()) / (x.max() - x.min())


# --- shamol: daraxt tepalarida shovullash, to'lqin-to'lqin ---
d = 24.0
gust = slow(d, 0.25) ** 1.6
low = lp(noise(d), 380) * (0.35 + gust * 0.5)
mid = bp(noise(d), 500, 2600) * (0.08 + gust * 0.42)
high = bp(noise(d), 3000, 9000) * (gust ** 2) * 0.16          # ignabarg shitirlashi
save("shamol", seamless(low * 0.9 + mid + high, 2.0), 0.7)

# --- irmoq: shildirash + mayda pufakchalar ---
d = 14.0
x = bp(noise(d), 700, 5200) * (0.5 + 0.5 * slow(d, 6.0)) * 0.5 + bp(noise(d), 180, 700) * 0.3
tt = t(d)
for _ in range(900):
    c = rng.uniform(0, d - 0.1)
    f0 = rng.uniform(500, 2600)
    ln = rng.uniform(0.012, 0.05)
    n = int(ln * SR)
    i = int(c * SR)
    k = np.arange(n) / SR
    blip = np.sin(2 * np.pi * (f0 + rng.uniform(300, 1400) * k / ln) * k) * np.exp(-k / (ln * 0.35))
    x[i:i + n] += blip * rng.uniform(0.05, 0.22)
save("irmoq", seamless(x, 1.5), 0.75)

# --- chirildoqlar (tun) ---
d = 10.0
tt = t(d)
x = np.zeros(len(tt))
for f0, rate, ph in [(4300, 14.0, 0.0), (4750, 17.0, 1.3), (3900, 11.0, 2.2), (5200, 19.0, 0.7)]:
    trill = (np.sin(2 * np.pi * rate * tt + ph) > 0.2).astype(float)
    trill = lp(trill, 60)
    phrase = (np.sin(2 * np.pi * (0.3 + rate * 0.01) * tt + ph * 2) > -0.3).astype(float)
    phrase = lp(phrase, 8)
    x += np.sin(2 * np.pi * f0 * tt) * trill * phrase * rng.uniform(0.4, 1.0)
x += bp(noise(d), 200, 900) * 0.08
save("chirildoq", seamless(x, 1.0), 0.5)


# --- qushlar ---
def chirp(f0, f1, d, vib=0.0, vr=30.0):
    k = t(d)
    f = f0 + (f1 - f0) * (k / d) + vib * np.sin(2 * np.pi * vr * k)
    ph = 2 * np.pi * np.cumsum(f) / SR
    env = np.sin(np.pi * k / d) ** 0.7
    return (np.sin(ph) + 0.25 * np.sin(2 * ph)) * env


def song(notes, gap=0.05):
    parts = []
    for n in notes:
        parts.append(fade(chirp(*n), 0.003, 0.01))
        parts.append(np.zeros(int(gap * rng.uniform(0.6, 1.6) * SR)))
    x = np.concatenate(parts)
    # o'rmon aks-sadosi
    dl = int(0.11 * SR)
    y = np.concatenate([x, np.zeros(dl * 3)])
    y[dl:dl + len(x)] += x * 0.22
    y[dl * 2:dl * 2 + len(x)] += x * 0.09
    return y


save("qush1", song([(3200, 4400, 0.09), (4400, 3000, 0.08), (3300, 4600, 0.1), (4600, 3100, 0.12)]), 0.6)
save("qush2", song([(2500, 2500, 0.16, 180, 26)] * 3 + [(2500, 3400, 0.22, 120, 30)], 0.09), 0.55)
save("qush3", song([(5200, 6100, 0.045)] * 7, 0.035), 0.5)
save("qush4", song([(1900, 2300, 0.22), (2300, 1700, 0.3)], 0.12), 0.55)
save("qush5", song([(3800, 3000, 0.07), (3000, 3900, 0.07), (3900, 2800, 0.07), (4200, 4200, 0.2, 260, 38)], 0.04), 0.55)
save("qush6", song([(2900, 3600, 0.12, 90, 22), (3600, 2700, 0.14), (2700, 3300, 0.18, 120, 28)], 0.07), 0.55)

# boyqush
k = t(0.42)
hoot = np.sin(2 * np.pi * 330 * k + 0.6 * np.sin(2 * np.pi * 5 * k)) * np.sin(np.pi * k / 0.42) ** 1.5
x = np.concatenate([fade(hoot), np.zeros(int(0.18 * SR)), fade(hoot * 0.8), np.zeros(int(0.1 * SR)), fade(hoot[: len(hoot) // 2] * 0.7), np.zeros(int(0.5 * SR))])
save("boyqush", lp(x, 900), 0.6)


# --- qadamlar ---
def step(lo, hi, d, grains, thud=0.0, thud_f=90.0):
    x = bp(noise(d), lo, hi)
    env = np.zeros(len(x))
    k = t(d)
    for _ in range(grains):
        c = rng.uniform(0, d * 0.6)
        w = rng.uniform(0.006, 0.03)
        env += rng.uniform(0.4, 1.0) * np.exp(-((k - c) / w) ** 2)
    x = x * env * np.exp(-k / (d * 0.45))
    if thud > 0:
        x += thud * np.sin(2 * np.pi * thud_f * k) * np.exp(-k / 0.035)
    return fade(x, 0.002, 0.03)


for i in range(1, 4):
    save("maysa%d" % i, step(900, 5200, 0.2, 6, 0.35, 80), 0.5)
    save("shagal%d" % i, step(1400, 8000, 0.24, 16, 0.25, 110), 0.6)
    save("tosh%d" % i, step(500, 2400, 0.11, 3, 0.8, 150), 0.55)
    save("barg%d" % i, step(2200, 10000, 0.3, 22, 0.15, 80), 0.6)
    k = t(0.42)
    splash = bp(noise(0.42), 400, 4500) * np.exp(-k / 0.11) + 0.4 * np.sin(2 * np.pi * (300 - 380 * k) * k) * np.exp(-k / 0.05)
    save("suv%d" % i, fade(splash, 0.003, 0.05), 0.6)
