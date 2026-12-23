import re, os, json

BASE = os.path.dirname(os.path.abspath(__file__))
text = open(os.path.join(BASE, "mobile-entry.own.js"), "r", encoding="utf-8", errors="replace").read()

print("== fetch/XHR/WebSocket usages ==")
for pat in [r"fetch\(", r"XMLHttpRequest", r"new WebSocket", r"WebSocket\(", r"\.open\(", r"\.send\("]:
    ms = [m.start() for m in re.finditer(pat, text)]
    print(pat, "count:", len(ms), "first:", ms[:8])

print("\n== quoted path strings starting with / ==")
paths = set()
for m in re.finditer(r"[\"'`](/[a-zA-Z0-9_\-./:{}?=&%]{2,120})[\"'`]", text):
    v = m.group(1)
    if not v.startswith("//") and not v.startswith("/*"):
        paths.add(v)
for p in sorted(paths):
    print(" ", p)

print("\n== apiBase / apiKey / accountSession / gameHost context ==")
for term in ["apiKey", "accountSession", "apiBase", "gameHost", "gamePort", "apiPort", "gateway.", "getDataRoot", "bootStage"]:
    ms = [m.start() for m in re.finditer(re.escape(term), text)]
    print(f"\n### {term} ({len(ms)}) ###")
    shown = 0
    last = -10**9
    for pos in ms:
        if pos - last < 400:
            continue
        last = pos
        s = max(0, pos - 200)
        e = min(len(text), pos + 420)
        print("...", text[s:e].replace("\r", "").replace("\n", "\n"))
        print("-----")
        shown += 1
        if shown >= 4:
            break

print("\n== setup/config fetch functions ==")
for term in ["/private-client", "private-client", "resources.json", "login-recovery", "czymfHost", "server-next"]:
    ms = [m.start() for m in re.finditer(re.escape(term), text)]
    print(term, "count:", len(ms), "first:", ms[:10])
    for pos in ms[:3]:
        print("   ...", text[max(0,pos-160):pos+240].replace("\r","").replace("\n"," "))
