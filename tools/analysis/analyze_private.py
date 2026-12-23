import json, os, re, sys

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "extracted")

# 1. resources.json structure
p = os.path.join(BASE, "assets", "private-client", "resources.json")
with open(p, "r", encoding="utf-8") as f:
    j = json.load(f)
print("resources.json keys:", list(j.keys()))
for k, v in j.items():
    if k == "files":
        print("files count:", len(v))
        print("files sample:", v[:2])
        tot = sum(x.get("bytes", 0) for x in v)
        print("files total bytes:", tot)
    else:
        print(f"{k}: {str(v)[:800]}")

# 2. config .so raw
cfg = os.path.join(BASE, "lib", "arm64-v8a", "libprivatebridge.config.so")
with open(cfg, "rb") as f:
    b = f.read()
print("\nlibprivatebridge.config.so hex:", b.hex())
print("as text:", b.decode("utf-8", "replace"))

# 3. strings from native libs
def strings(data, minlen=5, utf16=False):
    if utf16:
        pat = re.compile(rb"(?:[\x20-\x7e]\x00){%d,}" % minlen)
        for m in pat.finditer(data):
            yield m.group().decode("utf-16le", "ignore")
    else:
        pat = re.compile(rb"[\x20-\x7e]{%d,}" % minlen)
        for m in pat.finditer(data):
            yield m.group().decode("ascii", "ignore")

def dump_strings(lib):
    path = os.path.join(BASE, lib)
    with open(path, "rb") as f:
        data = f.read()
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), os.path.basename(lib) + ".strings.txt")
    s1 = list(strings(data, 5, False))
    s2 = list(strings(data, 4, True))
    with open(out, "w", encoding="utf-8", errors="replace") as f:
        for s in s1:
            f.write(s + "\n")
        f.write("\n### UTF16 ###\n")
        for s in s2:
            f.write(s + "\n")
    print(f"\n{lib}: ascii={len(s1)} utf16={len(s2)} -> {out}")
    return s1, s2

if __name__ == "__main__":
    for lib in ["lib/arm64-v8a/libprivatebridge.agent.so", "lib/arm64-v8a/libprivatebridge.so", "lib/arm64-v8a/libmain.so", "lib/arm64-v8a/libweconvert.so"]:
        s1, s2 = dump_strings(lib)
        # print URL/domain/interesting lines
        pat = re.compile(r"https?://|wss?://|\b\d{1,3}(?:\.\d{1,3}){3}\b|private|server|login|api|gate|token|socket|encrypt|decrypt|jdwp|frida|config|url|host|port", re.I)
        hits = [s for s in s1 + s2 if pat.search(s)]
        print(" hits:", len(hits))
        for h in hits[:60]:
            print("   ", h[:220])
