import re, os, json

BASE = os.path.dirname(os.path.abspath(__file__))
p = os.path.join(BASE, "libprivatebridge.agent.so.strings.txt")
with open(p, "r", encoding="utf-8", errors="replace") as f:
    raw = f.read()
ascii_part = raw.split("### UTF16 ###")[0]
lines = ascii_part.splitlines()

print("== unique agent internal source paths (non node_modules) ==")
pat = re.compile(r"tools/AndroidClient/agent/[^\s\"')]+")
paths = set()
for l in lines:
    for m in pat.finditer(l):
        paths.add(m.group())
own = sorted(x for x in paths if "node_modules" not in x)
print("\n".join(own[:100]))
print("own count:", len(own), "total paths:", len(paths))

print("\n== all unique top-level bundle paths ==")
mods = sorted(set(re.findall(r"AndroidClient/agent/([^/]+/[^/\s\"')]+)", "\n".join(lines))))
for m in mods[:80]:
    print(" ", m)

print("\n== URL / IP / socket hits in agent strings ==")
pat2 = re.compile(r"(https?|wss?|tcp|udp)://[^\s\"'`<>]+", re.I)
pat3 = re.compile(r"\b(?:\d{1,3}\.){3}\d{1,3}(?::\d{1,5})?\b")
urls = set()
for l in lines:
    for m in pat2.finditer(l):
        urls.add(m.group())
    for m in pat3.finditer(l):
        urls.add(m.group())
for u in sorted(urls)[:120]:
    print(" ", u[:250])

print("\n== keyword lines (agent-specific) ==")
kw = re.compile(r"czymf|private.?server|私服|gate|login|token|websocket|WebSocket|\.php|/api/|/login|/game|/gate|/server|/user|/account|/role|/player", re.I)
seen = set()
for l in lines:
    if len(l) > 400:
        continue
    if kw.search(l) and l not in seen:
        seen.add(l)
for l in sorted(seen)[:200]:
    print(" ", l[:300])
