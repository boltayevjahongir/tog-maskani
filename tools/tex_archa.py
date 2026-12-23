"""Archa shoxi teksturasi (shaffof fonli): python3 tools/tex_archa.py -> tex/archa_shox.png
Shox pastdan (tana) yuqoriga (uch) qarab chiziladi."""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

S = 2048
random.seed(5)
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dr = ImageDraw.Draw(img)


def needles(x0, y0, x1, y1, n_len, dens, shade):
    d = math.hypot(x1 - x0, y1 - y0)
    if d < 1:
        return
    ux, uy = (x1 - x0) / d, (y1 - y0) / d
    k = int(d / dens)
    for i in range(k + 1):
        t = i / max(k, 1)
        px, py = x0 + ux * d * t, y0 + uy * d * t
        for side in (-1, 1):
            a = math.atan2(uy, ux) + side * math.radians(random.uniform(32, 62))
            ln = n_len * random.uniform(0.7, 1.15) * (1.0 - t * 0.35)
            g = random.uniform(0.75, 1.2) * shade
            col = (int(34 * g), int(74 * g), int(36 * g), 255)
            if random.random() < 0.18:
                col = (int(62 * g), int(104 * g), int(48 * g), 255)
            dr.line([px, py, px + math.cos(a) * ln, py + math.sin(a) * ln], fill=col, width=random.choice([5, 6, 7]))


def twig(x0, y0, ang, length, depth, shade):
    x1 = x0 + math.cos(ang) * length
    y1 = y0 + math.sin(ang) * length
    needles(x0, y0, x1, y1, 46 if depth == 0 else 40 if depth == 1 else 34, 7, shade)
    dr.line([x0, y0, x1, y1], fill=(58, 40, 26, 255), width=[16, 10, 6][depth])
    if depth >= 2:
        return
    steps = int(length / (120 if depth == 0 else 95))
    for i in range(1, steps + 1):
        t = i / (steps + 1)
        bx, by = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        prof = (1.0 - t) ** 0.75 * min(1.0, t * 5.0 + 0.3)
        for side in (-1, 1):
            if depth == 1 and (i + (side > 0)) % 2:
                continue
            a = ang + side * math.radians(random.uniform(38, 56))
            ln = (880 if depth == 0 else 330) * prof * random.uniform(0.8, 1.1)
            twig(bx, by, a, ln, depth + 1, shade * random.uniform(0.85, 1.08))


twig(S / 2, S - 30, -math.pi / 2, S - 110, 0, 1.0)
img = img.resize((512, 512), Image.LANCZOS)
# shaffof piksellarga yashil rang berish (chetda qora hoshiya chiqmasin)
bg = Image.new("RGBA", (512, 512), (36, 72, 36, 0))
blur = img.filter(ImageFilter.GaussianBlur(6))
rgb = Image.composite(img, Image.merge("RGBA", (*blur.split()[:3], Image.new("L", (512, 512), 255))), img.split()[3])
r, g, b, _ = rgb.split()
br, bgc, bb, _ = bg.split()
a = img.split()[3]
solid = blur.split()[3].point(lambda v: 255 if v > 4 else 0)
r = Image.composite(r, br, solid)
g = Image.composite(g, bgc, solid)
b = Image.composite(b, bb, solid)
out = Image.merge("RGBA", (r, g, b, a))
p = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tex", "archa_shox.png")
out.save(p)
prev = Image.new("RGB", (512, 512), (150, 170, 190))
prev.paste(out, (0, 0), out)
prev.save("/private/tmp/claude-501/s/386373749467/scratchpad/tog/archa_shox_korish.jpg")
print(p, "qoplangan: %.0f%%" % (sum(1 for v in a.getdata() if v > 100) / (512 * 512) * 100))
