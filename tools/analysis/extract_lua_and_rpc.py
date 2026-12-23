import re, os, json

BASE = os.path.dirname(os.path.abspath(__file__))
text = open(os.path.join(BASE, "mobile-entry.own.js"), "r", encoding="utf-8", errors="replace").read()

# --- extract local_adapter.lua source string ---
key = '"local_adapter.lua"'
i = text.find(key)
print("local_adapter.lua key at:", i)
if i >= 0:
    j = text.find('"source":', i)
    start = text.find('"', j + len('"source":'))
    dec = json.JSONDecoder()
    val, end = dec.raw_decode(text[start:])
    out = os.path.join(BASE, "local_adapter.lua")
    open(out, "w", encoding="utf-8").write(val)
    print("decoded lua chars:", len(val), "->", out)
    print("lua head:\n", val[:800])
    # sibling keys around lua object
    print("\ncontext after source (500 chars):")
    print(text[end + start: end + start + 500])

# --- find rpc exports / gateway Java methods used ---
print("\n== rpc.exports / gateway. methods / reply handlers ==")
for pat in [r"rpc\.exports\s*=\s*\{", r"rpc\.exports\.[A-Za-z0-9_]+", r"gateway\.[A-Za-z0-9_]+\(", r"reply\(\s*[\"']([A-Za-z0-9_]+)"]:
    ms = [m for m in re.finditer(pat, text)]
    vals = []
    for m in ms:
        vals.append(m.group(0) if m.groups() == () else m.group(1))
    print(pat, "count:", len(ms), "unique sample:", sorted(set(vals))[:40])

# --- find where configureEndpoints is called and gateway poll loop ---
for term in ["configureEndpoints(", "function configureEndpoints", "gateway.poll", "gateway.reply", "gateway.enqueue", "case \"transport\"", "\"transport\""]:
    idxs = [m.start() for m in re.finditer(re.escape(term), text)]
    print(f"\n### {term} ({len(idxs)}) ###")
    for pos in idxs[:4]:
        print(text[max(0, pos - 450): pos + 700].replace("\r", ""))
        print("-----")

# --- extract final list of /api/ endpoints with context (HTTP method hints) ---
print("\n== API endpoint occurrences with context ==")
api = sorted(set(re.findall(r"[\"'`](/api/[A-Za-z0-9_\-./]+)[\"'`]", text)))
for a in api:
    print(" ", a)
