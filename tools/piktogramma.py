"""Inventar, do'kon va maslahatlar uchun piktogrammalar: python3 tools/piktogramma.py -> tex/raw/ic_*.png (8787), tex/ic_*.png (256 px).
502 qaytsa qayta urinilmaydi (umumiy qoida)."""
import json, os, subprocess, sys, concurrent.futures as cf
API = "http://127.0.0.1:8787/generate"
STYLE = (" Video game inventory icon: one single object, centred, filling about 80% of a square frame, three-quarter view, stylized realism with hand-painted but realistic materials, "
         "warm soft key light and a subtle golden rim light, crisp readable silhouette, plain solid very dark brown background (#17110c), no text, no border, no frame, no extra objects.")
P = {
 "machete": "A machete with a long broad steel blade and a riveted dark wooden handle, placed diagonally.",
 "arra": "A petrol chainsaw with an orange and grey housing, black handles and a long guide bar with chain, placed diagonally.",
 "purkagich": "A pressure washer spray gun: black and yellow pistol grip with a long stainless steel lance spraying a narrow fan of water from its brass nozzle, placed diagonally.",
 "qaragay": "A thick fallen pine trunk with rough reddish bark and a few broken branches with green needles, lying across a forest trail.",
 "darvoza": "A rough granite stone archway with an ornate rusty wrought-iron double gate half covered in green ivy.",
 "mox": "A square grey cobblestone paving tile half covered with thick bright green moss.",
 "begona_ot": "A clump of tall wild weeds and a dandelion with roots and a little soil, freshly pulled out of the ground.",
 "tikan": "A tangled thorny bramble bush with dark canes, a few reddish leaves and dried blackberries.",
 "barg": "A small heap of red, orange and yellow fallen autumn leaves.",
 "kran": "An old rusty cast-iron water valve with a large red round handwheel on a short pipe.",
 "gola": "Two freshly cut pine log sections stacked, rough bark and pale yellow cut ends with growth rings.",
}
def gen(n):
    out = "tex/raw/ic_%s.png" % n
    if os.path.exists(out) and os.path.getsize(out) > 50000: return n, "bor"
    r = subprocess.run(["curl", "-s", "--max-time", "310", "-o", out, "-w", "%{http_code}", "-H", "Content-Type: application/json",
                        "-d", json.dumps({"prompt": P[n] + STYLE}), API], capture_output=True, text=True)
    if r.stdout.strip() != "200":
        try: os.remove(out)
        except OSError: pass
    return n, r.stdout.strip()
names = sys.argv[1:] or list(P)
with cf.ThreadPoolExecutor(10) as ex:
    for n, c in ex.map(gen, names): print(n, c, flush=True)
from PIL import Image
for n in P:
    src = "tex/raw/ic_%s.png" % n
    if os.path.exists(src):
        Image.open(src).convert("RGB").resize((256, 256), Image.LANCZOS).save("tex/ic_%s.png" % n)
