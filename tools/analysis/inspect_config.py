import re, os

BASE = os.path.dirname(os.path.abspath(__file__))
text = open(os.path.join(BASE, "mobile-entry.own.js"), "r", encoding="utf-8", errors="replace").read()

# find key positions of interest
for k in ["realmSelection120", "local_adapter.lua", "loginOrigin", "apiBase =", "gamePort", "PrivateGateway", "org.czymf"]:
    idxs = [m.start() for m in re.finditer(re.escape(k), text)]
    print(k, "->", len(idxs), idxs[:20])

print("\n=== content around realmSelection120 (chars 48000..62000) ===")
print(text[48000:62000])
