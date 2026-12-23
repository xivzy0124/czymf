import os, re

BASE = os.path.dirname(os.path.abspath(__file__))
js = open(os.path.join(BASE, "mobile-entry.own.js"), encoding="utf-8", errors="replace").read()

for term, before, after in [("const supported = [", 100, 1200), ("function configureBuildingSites", 100, 1700), ("local_home_object_route", 700, 300), ("function privateShopRequestPath", 100, 1000)]:
    i = js.find(term)
    print(f"\n######## {term} (at {i}) ########")
    if i >= 0:
        print(js[max(0, i - before): i + after].replace("\r", ""))
