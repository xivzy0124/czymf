import re, os

BASE = os.path.dirname(os.path.abspath(__file__))
p = os.path.join(BASE, "mobile-entry.bundle.js")
data = open(p, "rb").read()
print("bundle bytes:", len(data))

# text portion up to first NUL
nul = data.find(b"\x00")
print("first NUL at:", nul)
text = data[:nul if nul > 0 else len(data)].decode("utf-8", "replace")

idx = text.find("mobile-entry.js")
print("mobile-entry.js at char:", idx, "of", len(text))
own = text[idx:]
print("own section chars:", len(own))
out = os.path.join(BASE, "mobile-entry.own.js")
open(out, "w", encoding="utf-8").write(own)
print("wrote", out)

print("\n== module comment paths in bundle ==")
mods = re.findall(r"// \.\./[^\n]+", text)
seen = []
for m in mods:
    if m not in seen:
        seen.append(m)
print("total distinct module comments:", len(seen))
ownmods = [m for m in seen if "node_modules" not in m]
print("own modules:")
for m in ownmods:
    print(" ", m)

print("\n== URL-ish hits in whole bundle ==")
urls = set()
for m in re.finditer(r"(?:https?|wss?|ftp)://[^\s\"'`\\)<>]+", text, re.I):
    urls.add(m.group())
print("found:", len(urls))
for u in sorted(urls):
    print(" ", u[:300])

print("\n== IP:port hits ==")
ips = set(re.findall(r"\b(?:\d{1,3}\.){3}\d{1,3}(?::\d{1,5})?\b", text))
for u in sorted(ips):
    print(" ", u)

print("\n== domain-like hits (quoted hostnames) ==")
doms = set()
for m in re.finditer(r"[\"'\`]([a-zA-Z0-9][a-zA-Z0-9.-]{3,}\.[a-zA-Z]{2,}(?::\d{1,5})?(?:/[^\"'\`\s]*)?)[\"'\`]", text):
    doms.add(m.group(1))
for d in sorted(doms):
    print(" ", d)
