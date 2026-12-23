import re, os

BASE = os.path.dirname(os.path.abspath(__file__))
text = open(os.path.join(BASE, "mobile-entry.own.js"), "r", encoding="utf-8", errors="replace").read()

print("== occurrences of \"transport\" in js ==")
for m in list(re.finditer(r'"transport"', text))[:8]:
    pos = m.start()
    print(f"--- at {pos} ---")
    print(text[max(0, pos - 700): pos + 1200].replace("\r", ""))
    print()

print("\n== occurrences of join_token / password usage in endpoints ==")
for term in ["join_token", "c.password", ".password", "server_time", "building_servers", "resource_cooldowns"]:
    ms = [m.start() for m in re.finditer(re.escape(term), text)]
    print(f"\n### {term} ({len(ms)}) ###")
    for pos in ms[:4]:
        print(text[max(0, pos - 250): pos + 450].replace("\r", ""))
        print("---")

print("\n== /api/ path contexts ==")
seen = set()
for m in re.finditer(r"[\"'`](/api/[A-Za-z0-9_\-./]+)[\"'`]", text):
    p = m.group(1)
    if p in seen:
        continue
    seen.add(p)
    pos = m.start()
    ctx = text[max(0, pos - 260): pos + 380].replace("\r", "").replace("\n", "\\n")
    print(f"\n--- {p} ---\n{ctx[:700]}")
