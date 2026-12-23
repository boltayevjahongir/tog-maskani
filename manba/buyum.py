"""Buyum rasmlari (3D model uchun): python3 buyum.py [nom ...]. buyumlar.json dan o'qiydi, 8787 chizadi (10 tagacha parallel).
502 chiqsa qayta urinmang (limit) - Chrome'dagi Gemini orqali chizdiriladi."""
import json, subprocess, sys, os, concurrent.futures as cf
API = "http://127.0.0.1:8787/generate"
ONE = (" Single isolated game asset, the whole object fully visible and centred with margin around it, three-quarter view from the front-left and slightly above, "
       "realistic modern 3D video game prop with natural proportions and photorealistic weathered materials (Unreal Engine 5 quality), "
       "flat even soft studio lighting, no cast shadow, no ground, no plants around it, plain solid light grey background, no text, no people.")
os.chdir(os.path.dirname(os.path.abspath(__file__)))
B = json.load(open("buyumlar.json"))
def gen(name):
    out = "buyum/%s_bitta.png" % name
    if os.path.exists(out) and os.path.getsize(out) > 50000: return out, "bor"
    r = subprocess.run(["curl", "-s", "--max-time", "310", "-o", out, "-w", "%{http_code}", "-H", "Content-Type: application/json",
                        "-d", json.dumps({"prompt": B[name]["d"] + ONE}), API], capture_output=True, text=True)
    if r.stdout.strip() != "200":
        try: os.remove(out)
        except OSError: pass
    return out, r.stdout.strip()
todo = sys.argv[1:] or list(B)
with cf.ThreadPoolExecutor(10) as ex:
    for o, c in ex.map(gen, todo): print(o, c, flush=True)
