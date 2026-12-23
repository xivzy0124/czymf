import os, re

BASE = os.path.dirname(os.path.abspath(__file__))
ld = os.path.join(BASE, "lua")

for fn in sorted(os.listdir(ld)):
    p = os.path.join(ld, fn)
    t = open(p, encoding="utf-8", errors="replace").read()
    urls = sorted(set(re.findall(r"https?://[^\s\"')]+", t)))
    apis = sorted(set(re.findall(r"/api/[A-Za-z0-9_\-./]+", t)))
    print("====", fn, "chars=", len(t))
    print(" urls:", urls[:20])
    print(" apis:", apis[:30])
    print(" head:", t[:250].replace("\n", " | "))
    counts = {kw: len(re.findall(kw, t, re.I)) for kw in ["compat", "127.0.0.1", "25099", "24100", "25200", "private", "server", "login", "http", "token", "api"]}
    print(" counts:", counts)

# JS: apiKey assignments
js = open(os.path.join(BASE, "mobile-entry.own.js"), encoding="utf-8", errors="replace").read()
print("\n== apiKey occurrences ==")
for m in re.finditer(r"apiKey", js):
    pos = m.start()
    print("---", pos, "---")
    print(js[max(0, pos - 200): pos + 260].replace("\r", "").replace("\n", " "))

print("\n== serve/api request handling context (search StartRequestWebApi / http api rewrite) ==")
for term in ["StartRequestWebApi", "StartRequestPostWebApi", "StartRequestPostData", "StartRequest", "compatServerKey", "compatSession", "/api/playerbuild"]:
    idxs = [m.start() for m in re.finditer(re.escape(term), js)]
    print(f"\n### {term} ({len(idxs)}) ###")
    for pos in idxs[:2]:
        print(js[max(0, pos - 450): pos + 600].replace("\r", ""))
        print("-----")
