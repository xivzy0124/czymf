import re, os

BASE = os.path.dirname(os.path.abspath(__file__))
so = os.path.join(BASE, "extracted", "lib", "arm64-v8a", "libprivatebridge.agent.so")
data = open(so, "rb").read()
print("agent.so size:", len(data))

# locate markers
for marker in [b"mobile-entry.js", b"MOBILE_RESOURCE_CACHE", b"../czymfHost", b"AndroidClient/agent/"]:
    idxs = [m.start() for m in re.finditer(re.escape(marker), data)]
    print(marker.decode(), "occurrences:", len(idxs), "first offsets:", idxs[:10])

# find JS start: look at text around first mobile-entry.js occurrence
i = data.find(b"mobile-entry.js")
print("\n--- context around first mobile-entry.js ---")
print(data[max(0, i-300): i+500].decode("utf-8", "replace"))

# find a plausible JS start: common esbuild bundle start
for probe in [b"var __defProp", b"// ../", b'"use strict"', b"(() => {", b"var __create"]:
    idx = data.find(probe)
    print("probe", probe, "->", idx)

# dump printable JS-ish region: find start of first bundle comment and copy until 2 consecutive NULs or non-text tail
start = data.find(b"// ../czymfHost")
if start < 0:
    start = data.find(b"var __defProp")
print("\nJS start offset:", start)
if start >= 0:
    # JS text likely contiguous until a long NUL run or some binary boundary; scan until we hit >64 consecutive non-text bytes
    end = start
    run_nonprint = 0
    while end < len(data):
        c = data[end]
        if c in (9, 10, 13) or 32 <= c < 127 or c >= 128:
            run_nonprint = 0
            end += 1
        else:
            run_nonprint += 1
            end += 1
            if run_nonprint > 64:
                break
    js = data[start:end]
    out = os.path.join(BASE, "mobile-entry.bundle.js")
    open(out, "wb").write(js)
    print("dumped bytes:", len(js), "to", out)
    txt = js.decode("utf-8", "replace")
    print("first 500 chars:\n", txt[:500])
