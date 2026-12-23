import json, os, re

BASE = os.path.dirname(os.path.abspath(__file__))

# 1. Print WEB_SCHEMA pretty
j = json.load(open(os.path.join(BASE, "generated_config", "WEB_SCHEMA.txt"), encoding="utf-8"))
print("=== WEB_SCHEMA ===")
for msg, fields in j.items():
    print(f"\nmessage {msg}:")
    for num in sorted(fields, key=lambda x: int(x)):
        f = fields[num]
        rep = "repeated " if f.get("repeated") else ""
        ref = f.get("reference", "")
        print(f"  {num}: {rep}{f.get('name')}  (type={f.get('type')}, ref={ref})")

# 2. Lua comment scan + world-editor-policy
lua = open(os.path.join(BASE, "lua", "local_adapter.lua"), encoding="utf-8", errors="replace").read()
print("\n=== world-editor-policy in local_adapter.lua ===")
i = lua.find("world-editor-policy")
print(lua[max(0, i - 400): i + 2600] if i >= 0 else "not found")

print("\n=== local_adapter comment lines mentioning server/protocol/compat/packet/response (sample) ===")
pat = re.compile(r"server|compat|protocol|packet|response|request|login|opcode|message|ack|wire", re.I)
cnt = 0
seen = set()
for line in lua.splitlines():
    s = line.strip()
    if s.startswith("--"):
        if pat.search(s) and s not in seen:
            seen.add(s)
            print(" ", s[:220])
            cnt += 1
            if cnt >= 120:
                break

# 3. check manifest strings
man = open(os.path.join(BASE, "extracted", "AndroidManifest.xml"), "rb").read()
for probe in ["org.czymf.privateclient.BootstrapApplication", "org.czymf.privateclient.ResourcePreparationActivity", "com.hero.sm.HeroUMainActivity", "com.hero.sm.privateworld"]:
    found = probe.encode("utf-8") in man or probe.encode("utf-16le") in man
    print("manifest contains", probe, "->", found)
