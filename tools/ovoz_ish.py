"""Ish tovushlarini sintez qiladi (asboblar, vazifa belgilari): python3 tools/ovoz_ish.py -> audio/*.wav
Keyin: godot --headless --path . --import"""
import os
import numpy as np
from scipy import signal
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(77)
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "audio")


def t(d): return np.arange(int(d * SR)) / SR
def noise(d): return rng.uniform(-1, 1, int(d * SR))
def bp(x, lo, hi, o=2): return signal.sosfilt(signal.butter(o, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band", output="sos"), x)
def lp(x, f, o=2): return signal.sosfilt(signal.butter(o, f / (SR / 2), "low", output="sos"), x)
def hp(x, f, o=2): return signal.sosfilt(signal.butter(o, f / (SR / 2), "high", output="sos"), x)


def fade(x, a=0.004, r=0.02):
    n1, n2 = max(int(a * SR), 1), max(int(r * SR), 1)
    x = x.copy()
    x[:n1] *= np.linspace(0, 1, n1)
    x[-n2:] *= np.linspace(1, 0, n2)
    return x


def seamless(x, xf=0.5):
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
    x = lp(noise(d), f, 2)
    x = (x - x.min()) / max(x.max() - x.min(), 1e-9)
    return x


# zanjirli arra: ikki taktli motor (arrasimon to'lqin) + zanjir shovqini
d = 3.0
tt = t(d)
f0 = 92.0 * (1.0 + 0.03 * np.sin(2 * np.pi * 0.7 * tt) + 0.02 * (slow(d, 3.0) - 0.5))
ph = 2 * np.pi * np.cumsum(f0) / SR
motor = signal.sawtooth(ph) * 0.6 + signal.sawtooth(ph * 2.01) * 0.3 + np.sign(np.sin(ph * 0.5)) * 0.2
motor = lp(motor, 2600) + bp(motor, 600, 1800) * 0.6
chain = bp(noise(d), 1800, 7500) * (0.55 + 0.45 * np.abs(np.sin(ph * 0.5)))
save("arra", seamless(motor * 0.9 + chain * 0.5, 0.4), 0.7)

# puflagich: elektr motor + havo oqimi
d = 3.0
tt = t(d)
whoosh = bp(noise(d), 350, 3800) * (0.8 + 0.2 * slow(d, 2.0)) + hp(noise(d), 5000) * 0.25
hum = np.sin(2 * np.pi * 310 * tt) * 0.12 + np.sin(2 * np.pi * 622 * tt) * 0.06
save("puflagich", seamless(whoosh + hum, 0.5), 0.6)

# bosimli suv: shiddatli shivir + nasos
d = 3.0
tt = t(d)
hiss = hp(noise(d), 2400) * (0.85 + 0.15 * slow(d, 6.0)) + bp(noise(d), 700, 2400) * 0.5
pump = np.sin(2 * np.pi * 58 * tt) * 0.2 + signal.sawtooth(2 * np.pi * 116 * tt) * 0.08
save("purkagich", seamless(hiss + lp(pump, 500), 0.5), 0.6)

# o'roq: havoni kesish va zarba
for i in range(1, 4):
    d = 0.22
    sw = bp(noise(d), 1200 + 300 * i, 6000) * np.sin(np.pi * t(d) / d) ** 2
    save("silkit%d" % i, fade(sw, 0.01, 0.05), 0.45)
    d = 0.3
    tt = t(d)
    crack = bp(noise(d), 900, 5200) * np.exp(-tt * 28) + np.sin(2 * np.pi * (150 - 20 * i) * tt) * np.exp(-tt * 22) * 0.7
    snaps = np.zeros_like(tt)
    for k in range(5):
        p = int(rng.uniform(0.02, 0.2) * SR)
        n = int(0.012 * SR)
        snaps[p:p + n] += bp(noise(0.012), 2500, 9000)[:n] * np.exp(-np.arange(n) / (0.003 * SR)) * rng.uniform(0.4, 1.0)
    save("chop%d" % i, fade(crack + snaps * 0.7, 0.001, 0.05), 0.7)

# o't yulish: ildiz uzilishi
for i in range(1, 4):
    d = 0.26
    tt = t(d)
    rip = bp(noise(d), 700, 3600) * np.clip(tt / 0.12, 0, 1) * np.exp(-np.clip(tt - 0.13, 0, 1) * 30)
    pop = np.sin(2 * np.pi * (210 + 25 * i) * tt * (1 - tt * 1.2)) * np.exp(-np.clip(tt - 0.12, 0, 1) * 45) * (tt > 0.12)
    save("yul%d" % i, fade(rip * 0.8 + pop * 0.6, 0.004, 0.04), 0.6)

# g'o'la: ko'tarish va tashlash
d = 0.45
tt = t(d)
thud = np.sin(2 * np.pi * 78 * tt * (1 - tt * 0.5)) * np.exp(-tt * 13) + bp(noise(d), 200, 1400) * np.exp(-tt * 30) * 0.6
knock = np.sin(2 * np.pi * 420 * tt) * np.exp(-tt * 60) * 0.35
save("gola", fade(thud + knock, 0.001, 0.08), 0.75)

# kran: zanglagan g'ildirak g'ijirlashi
d = 2.4
tt = t(d)
f = 620 + 180 * np.sin(2 * np.pi * 1.3 * tt) + 90 * slow(d, 9.0)
sq = np.sin(2 * np.pi * np.cumsum(f) / SR) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 2.6 * tt)))
sq = sq + bp(noise(d), 1500, 4200) * 0.25 * np.abs(np.sin(2 * np.pi * 2.6 * tt))
save("kran", fade(lp(sq, 4200), 0.05, 0.3), 0.45)

# darvoza g'ijirlashi (ochilganda)
d = 1.6
tt = t(d)
f = 240 + 120 * tt / d + 40 * slow(d, 14.0)
cr = signal.sawtooth(2 * np.pi * np.cumsum(f) / SR) * (0.4 + 0.6 * slow(d, 18.0))
save("darvoza", fade(bp(cr, 300, 2600), 0.08, 0.4), 0.5)


def pluck(freq, d=1.6, bright=0.5):
    """Karplus-Strong: tor chertish (akustik gitara tembri)."""
    n = int(SR / freq)
    buf = rng.uniform(-1, 1, n)
    buf = lp(buf, 2500 + 5000 * bright)
    out = np.zeros(int(d * SR))
    for i in range(len(out)):
        out[i] = buf[i % n]
        buf[i % n] = 0.996 * 0.5 * (buf[i % n] + buf[(i + 1) % n])
    return out


def tune(notes, step, d=2.2, tail=1.8):
    total = np.zeros(int((step * len(notes) + d + tail) * SR))
    for i, fr in enumerate(notes):
        for f in (fr if isinstance(fr, tuple) else (fr,)):
            p = pluck(f, d)
            a = int(i * step * SR)
            total[a:a + len(p)] += p * 0.8
    return fade(total, 0.002, tail * 0.8)


A3, C4, D4, E4, G4, A4, C5, D5, E5, G5 = 220.0, 261.63, 293.66, 329.63, 392.0, 440.0, 523.25, 587.33, 659.25, 783.99
save("bajarildi", tune([E4, G4, C5], 0.13, 1.4, 0.8), 0.55)                       # bitta vazifa
save("zona", tune([C4, E4, G4, C5, E5, (G4, C5, E5), G5, (C4, G4, C5, E5)], 0.26, 2.6, 2.4), 0.6)   # hudud tiklandi
save("olindi", tune([A4, D5], 0.1, 1.0, 0.6), 0.45)                              # yangi asbob
