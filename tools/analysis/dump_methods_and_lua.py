import json, os, re

BASE = os.path.dirname(os.path.abspath(__file__))
M = os.path.join(BASE, "methods")
JAVA = os.path.join(BASE, "java")
os.makedirs(JAVA, exist_ok=True)

for fn in sorted(os.listdir(M)):
    if not fn.endswith(".json"):
        continue
    try:
        j = json.load(open(os.path.join(M, fn), encoding="utf-8-sig"))
    except Exception as e:
        print("skip", fn, e)
        continue
    nr = j.get("normalized_result", {})
    src = nr.get("source")
    text = src.get("text") if isinstance(src, dict) else None
    if not text:
        continue
    out = os.path.join(JAVA, fn[:-5] + ".java")
    open(out, "w", encoding="utf-8").write(text)
    print(f"{fn[:-5]}: {len(text)} chars")

# extract all lua entries from own js
text = open(os.path.join(BASE, "mobile-entry.own.js"), "r", encoding="utf-8", errors="replace").read()
pos = text.find('"lua":{')
if pos < 0:
    pos = text.find('"lua": {')
print("\nlua object pos:", pos)
if pos >= 0:
    brace = text.find("{", pos)
    dec = json.JSONDecoder()
    obj, end = dec.raw_decode(text[brace:])
    print("lua keys:", list(obj.keys()))
    ldir = os.path.join(BASE, "lua")
    os.makedirs(ldir, exist_ok=True)
    for k, v in obj.items():
        if isinstance(v, dict) and "source" in v:
            fn = k.replace("/", "_")
            p = os.path.join(ldir, fn)
            open(p, "w", encoding="utf-8").write(v["source"])
            print(f"  {k}: {len(v['source'])} chars -> {p} (sha256={v.get('sha256')})")
        else:
            print("  other:", k, str(v)[:100])
