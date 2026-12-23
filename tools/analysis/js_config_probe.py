import re, os, json

BASE = os.path.dirname(os.path.abspath(__file__))
text = open(os.path.join(BASE, "mobile-entry.own.js"), "r", encoding="utf-8", errors="replace").read()

print("== first 3000 chars of own js ==")
print(text[:3000])

# find JSON object containing realmSelection120
pos = text.find("realmSelection120")
print("\npos:", pos)
# find enclosing start by attempting JSON raw_decode at each '{' before pos
dec = json.JSONDecoder()
cands = [m.start() for m in re.finditer(r"\{", text[:pos])]
parsed = None
for cpos in reversed(cands[-max(1, min(len(cands), 8000)):]):
    try:
        obj, end = dec.raw_decode(text[cpos:])
        if isinstance(obj, dict) and ("realmSelection120" in json.dumps(obj, ensure_ascii=False)[:len(text)] or True):
            s = json.dumps(obj, ensure_ascii=False)
            if "realmSelection120" in s:
                parsed = (cpos, end, obj)
                break
    except Exception:
        continue
if parsed:
    cpos, end, obj = parsed
    print(f"\nFOUND JSON object at {cpos}, length {end}, keys={len(obj)}")
    print("top keys:", list(obj.keys())[:80])
    out = os.path.join(BASE, "embedded_config.json")
    with open(out, "w", encoding="utf-8") as f:
        json.dump(obj, f, ensure_ascii=False, indent=1)
    print("wrote", out)
    # print structure summary (1 level)
    for k, v in obj.items():
        t = type(v).__name__
        if isinstance(v, dict):
            print(f"  {k}: dict({len(v)}) keys={list(v.keys())[:16]}")
        elif isinstance(v, list):
            print(f"  {k}: list({len(v)})")
        else:
            sv = str(v)
            print(f"  {k}: {t} = {sv[:200]}")
    lua = obj.get("lua", {})
    if isinstance(lua, dict):
        print("\nlua keys:", list(lua.keys()))
        for lk, lv in lua.items():
            if isinstance(lv, dict) and "source" in lv:
                src = lv["source"]
                lp = os.path.join(BASE, lk + ".lua")
                open(lp, "w", encoding="utf-8").write(src)
                print(f"  wrote lua {lk}: {len(src)} chars -> {lp}")
            else:
                print("  lua entry", lk, type(lv).__name__, str(lv)[:200])
else:
    print("JSON parse failed")

print("\n== join_token/session_token/server_ip/server_port context ==")
for term in ["join_token", "session_token", "server_ip", "server_port", "compatibility HTTP API URL", "compatSession", "compatServerKey"]:
    ms = [m.start() for m in re.finditer(re.escape(term), text)]
    print(f"\n### {term} ({len(ms)}) ###")
    shown = 0
    last = -10**9
    for pos2 in ms:
        if pos2 - last < 500:
            continue
        last = pos2
        print(text[max(0,pos2-500):pos2+500].replace("\r", ""))
        print("-----")
        shown += 1
        if shown >= 3:
            break

print("\n== identifiers around config apply (search 'joinToken' 'serverIp' 'compat') ==")
for term in ["joinToken", "sessionToken", "serverIp", "serverPort", "applyConfig", "configure", "compatConfig", "localStorage", "MOBILE_"]:
    ms = [m.start() for m in re.finditer(re.escape(term), text)]
    print(term, "count:", len(ms), "first:", ms[:6])
