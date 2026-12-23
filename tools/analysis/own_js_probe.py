import re, os, sys

BASE = os.path.dirname(os.path.abspath(__file__))
p = os.path.join(BASE, "mobile-entry.own.js")
text = open(p, "r", encoding="utf-8", errors="replace").read()
print("own js length:", len(text))

def show_context(term, max_hits=12, before=260, after=420):
    print(f"\n########## {term} ##########")
    n = 0
    for m in re.finditer(re.escape(term), text):
        s = max(0, m.start() - before)
        e = min(len(text), m.end() + after)
        snippet = text[s:e].replace("\r", "")
        print(f"\n--- hit {n+1} at {m.start()} ---")
        print(snippet[:900])
        n += 1
        if n >= max_hits:
            break
    if n == 0:
        print("(no hits)")

for term in ["10.126.126.1", "127.0.0.1:24100", "PrivateGateway", "resource", "login"]:
    show_context(term, max_hits=6)

print("\n\n== top-level structure probes ==")
for k in ["function ", "=>", "rpc.exports", "Java.perform", "Interceptor", "NativeFunction", "Module.find", "Assembly-CSharp", "global-metadata", "UnityPlayer", "shared_preferences", "SharedPreferences", "download"]:
    print(k, "count:", text.count(k))
