"""Modellarni o'yinga tayyorlaydi: tik turg'izadi, yon tomonlarini o'qlarga to'g'rilaydi, haqiqiy o'lchamga keltiradi,
tagini nolga qo'yadi. GLB o'zgarmaydi - natija models/meta.json (o'yin yuklaganda qo'llaydi).
python3 -I tools/tekisla.py            (hamma model)   |   python3 -I tools/tekisla.py arava qop
buyumlar.json dagi ixtiyoriy kalitlar: h (balandlik, m), tik (false = qiyalikni tuzatma), burish (gradus, old tomonni +Z ga)."""
import json, struct, sys, os, math
import numpy as np
P = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
M = os.path.join(P, "models")
B = json.load(open(os.path.join(P, "manba", "buyumlar.json")))

def verts(path):
    d = open(path, "rb").read()
    assert d[:4] == b"glTF"
    off = 12; js = None; bn = None
    while off < len(d):
        n, t = struct.unpack_from("<II", d, off); c = d[off + 8: off + 8 + n]; off += 8 + n
        if t == 0x4E4F534A: js = json.loads(c)
        elif t == 0x004E4942: bn = c
    out = []
    def mat(nd):
        if "matrix" in nd: return np.array(nd["matrix"], float).reshape(4, 4).T
        m = np.eye(4)
        if "scale" in nd: m = np.diag(list(nd["scale"]) + [1.0])
        if "rotation" in nd:
            x, y, z, w = nd["rotation"]
            r = np.eye(4); r[:3, :3] = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                                        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                                        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
            m = r @ m
        if "translation" in nd:
            t = np.eye(4); t[:3, 3] = nd["translation"]; m = t @ m
        return m
    def walk(i, parent):
        nd = js["nodes"][i]; w = parent @ mat(nd)
        if "mesh" in nd:
            for pr in js["meshes"][nd["mesh"]]["primitives"]:
                a = js["accessors"][pr["attributes"]["POSITION"]]; bv = js["bufferViews"][a["bufferView"]]
                st = bv.get("byteStride", 12); o = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
                raw = np.frombuffer(bn, dtype=np.uint8, count=(a["count"] - 1) * st + 12, offset=o)
                p = np.lib.stride_tricks.as_strided(raw, shape=(a["count"], 12), strides=(st, 1)).copy().view("<f4").reshape(-1, 3).astype(float)
                out.append(p @ w[:3, :3].T + w[:3, 3])
        for c in nd.get("children", []): walk(c, w)
    for r in js["scenes"][js.get("scene", 0)]["nodes"]: walk(r, np.eye(4))
    return np.vstack(out)

def hull_area(p):
    p = np.unique(np.round(p, 4), axis=0)
    if len(p) < 3: return 0.0
    p = p[np.lexsort((p[:, 1], p[:, 0]))]
    def half(pts):
        h = []
        for q in pts:
            while len(h) >= 2 and (h[-1][0] - h[-2][0]) * (q[1] - h[-2][1]) - (h[-1][1] - h[-2][1]) * (q[0] - h[-2][0]) <= 0: h.pop()
            h.append(q)
        return h
    h = half(p)[:-1] + half(p[::-1])[:-1]
    h = np.array(h); x, y = h[:, 0], h[:, 1]
    return 0.5 * abs(np.dot(x, np.roll(y, -1)) - np.dot(y, np.roll(x, -1)))

def rot_to(d):
    """d (pastga yo'nalish) ni -Y ga olib boruvchi eng qisqa burilish matritsasi."""
    d = d / np.linalg.norm(d); t = np.array([0.0, -1.0, 0.0])
    v = np.cross(d, t); c = float(np.dot(d, t))
    if np.linalg.norm(v) < 1e-9: return np.eye(3)
    k = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + k + k @ k / (1 + c)

def support(p, d, eps):
    s = p @ d; near = p[s > np.quantile(s, 0.996) - eps]   # yakka chiqib turgan nuqson hisobga olinmaydi
    if len(near) > 1500: near = near[:: len(near) // 1500]
    r = rot_to(d); q = near @ r.T
    return hull_area(q[:, [0, 2]])

def level(p, tmax=48):
    diag = np.linalg.norm(p.max(0) - p.min(0)); eps = diag * 0.012
    zero = support(p, np.array([0, -1.0, 0]), eps)
    best = (zero, np.array([0, -1.0, 0]), 0.0)
    def scan(tilts, azs):
        nonlocal best
        for t in tilts:
            for a in azs:
                tr = math.radians(t); ar = math.radians(a)
                d = np.array([math.sin(tr) * math.cos(ar), -math.cos(tr), math.sin(tr) * math.sin(ar)])
                s = support(p, d, eps)
                if s > best[0]: best = (s, d, t)
    scan(range(3, tmax + 1, 3), range(0, 360, 15))
    if best[2] > 0:
        d0 = best[1]; t0 = best[2]; a0 = math.degrees(math.atan2(d0[2], d0[0]))
        scan([t0 + x for x in (-2, -1, 0, 1, 2) if t0 + x > 0], [a0 + x for x in range(-12, 13, 3)])
    foot = np.prod((p.max(0) - p.min(0))[[0, 2]])
    if best[2] == 0 or best[0] < zero * 1.25 or best[0] < foot * 0.04:
        return np.eye(3), 0.0
    return rot_to(best[1]), best[2]

def square(p):
    xz = p[:, [0, 2]]
    if len(xz) > 6000: xz = xz[:: len(xz) // 6000]
    best = (1e18, 0.0)
    for deg in np.arange(0, 90, 1.0):
        a = math.radians(deg); c, s = math.cos(a), math.sin(a)
        q = xz @ np.array([[c, -s], [s, c]]).T
        area = np.prod(q.max(0) - q.min(0))
        if area < best[0]: best = (area, deg)
    full = np.prod(xz.max(0) - xz.min(0))
    if best[0] > full * 0.93: return np.eye(3), 0.0   # dumaloq yoki allaqachon to'g'ri
    a = math.radians(best[1]); c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, -s], [0, 1, 0], [s, 0, c]]), best[1]

def roty(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])

mp = os.path.join(M, "meta.json")
meta = json.load(open(mp)) if os.path.exists(mp) else {}
names = sys.argv[1:] or sorted(f[:-4] for f in os.listdir(M) if f.endswith(".glb"))
for n in names:
    key = n[:-3] if n.endswith("_mv") else n
    cfg = B.get(key, {})
    p = verts(os.path.join(M, n + ".glb"))
    if cfg.get("oq"):   # ingichka uzun asbob: asosiy o'qini tik qilamiz
        best = (0.0, None)   # eng uzun yo'nalish (uchlar zichligiga bog'liq emas)
        for el in range(0, 91, 2):
            for az in range(0, 360, 4 if el < 80 else 30):
                e, a2 = math.radians(el), math.radians(az)
                d = np.array([math.cos(e) * math.cos(a2), math.sin(e), math.cos(e) * math.sin(a2)])
                pr = p @ d; ext = pr.max() - pr.min()
                if ext > best[0]: best = (ext, d)
        ax = best[1]
        if (p @ ax)[np.argsort(p @ ax)[: len(p) // 20]].std() < 1e-9: pass
        # og'ir (keng) uchi pastda bo'lsin: o'q bo'ylab ikki uchdagi ko'ndalang kenglikni solishtiramiz
        pr = p @ ax; lo = p[pr < pr.min() + (pr.max() - pr.min()) * 0.2]; hi = p[pr > pr.max() - (pr.max() - pr.min()) * 0.2]
        def wid(q): 
            q2 = q - np.outer(q @ ax, ax); return np.linalg.norm(q2.max(0) - q2.min(0))
        if wid(hi) > wid(lo): ax = -ax
        if cfg.get("teskari"): ax = -ax
        r1 = rot_to(-ax); tilt = math.degrees(math.acos(min(1.0, ax[1])))
    elif cfg.get("boyi"):   # aylanma jism (tuvak): simmetriya o'qi tik, tor uchi pastda
        c0 = p - p.mean(0); w, v = np.linalg.eigh(c0.T @ c0)
        k = 2 if cfg.get("boyi") == "uzun" else min(range(3), key=lambda a: abs(math.log(w[(a + 1) % 3] / w[(a + 2) % 3])))
        up = v[:, k]
        t = c0 @ up; rad = np.linalg.norm(c0 - np.outer(t, up), axis=1)
        lo = rad[t < np.quantile(t, 0.15)].max(); hi = rad[t > np.quantile(t, 0.85)].max()
        if (lo > hi) != bool(cfg.get("teskari")): up = -up
        r1 = rot_to(-up); tilt = math.degrees(math.acos(max(-1.0, min(1.0, up[1]))))
    elif cfg.get("yassi"):   # yassi buyum (gulzor, ko'prik): eng yupqa o'qi tik bo'lsin
        c0 = p - p.mean(0); w, v = np.linalg.eigh(c0.T @ c0); up = v[:, 0]
        if up[1] < 0: up = -up
        r1 = rot_to(-up); tilt = math.degrees(math.acos(min(1.0, up[1])))
    else:
        r1, tilt = level(p, int(cfg.get("qiya_max", 48))) if cfg.get("tik", True) else (np.eye(3), 0.0)
    p1 = p @ r1.T
    r2, yaw = square(p1)
    r3 = roty(cfg.get("burish", 0))
    R = r3 @ r2 @ r1
    q = p @ R.T
    size = q.max(0) - q.min(0)
    s = float(cfg.get("h", 1.0)) / size[1]
    o = -np.array([(q[:, 0].max() + q[:, 0].min()) / 2, np.quantile(q[:, 1], cfg.get("tag", 0.003)), (q[:, 2].max() + q[:, 2].min()) / 2]) * s
    meta[n] = {"r": [round(float(x), 6) for x in R.flatten()], "s": round(s, 5), "o": [round(float(x), 4) for x in o],
               "size": [round(float(x) * s, 2) for x in size], "g": cfg.get("g", "")}
    print("%-18s qiyalik %4.1f°, burilish %4.1f°, o'lcham %5.2f x %5.2f x %5.2f m" % (n, tilt, yaw, *meta[n]["size"]))
json.dump(meta, open(mp, "w"), indent=0)
