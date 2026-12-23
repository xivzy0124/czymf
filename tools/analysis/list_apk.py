import zipfile, collections, os, sys, json

APK = r"E:\创造与魔法\创造与魔法-123.apk"
OUT = os.path.dirname(os.path.abspath(__file__))

zf = zipfile.ZipFile(APK)
infos = zf.infolist()
print("total entries:", len(infos))

with open(os.path.join(OUT, "entries.tsv"), "w", encoding="utf-8") as f:
    for i in infos:
        f.write(f"{i.filename}\t{i.file_size}\t{i.compress_size}\t{i.compress_type}\n")

# top 2-level dirs by total uncompressed size
sz = collections.Counter()
cnt = collections.Counter()
ext = collections.Counter()
extsz = collections.Counter()
for i in infos:
    if i.is_dir():
        continue
    parts = i.filename.split("/")
    key = "/".join(parts[:2]) + ("/" if len(parts) > 2 else "")
    sz[key] += i.file_size
    cnt[key] += 1
    e = os.path.splitext(i.filename)[1].lower() or "(none)"
    ext[e] += 1
    extsz[e] += i.file_size

print("\n== top dirs by uncompressed size ==")
for k, v in sz.most_common(25):
    print(f"{v/1e6:10.2f} MB  {cnt[k]:6d}  {k}")

print("\n== extensions by count ==")
for k, v in ext.most_common(25):
    print(f"{k:12s} {v:6d}  {extsz[k]/1e6:9.2f} MB")

print("\n== root files ==")
for i in infos:
    if "/" not in i.filename.rstrip("/"):
        print(f"{i.file_size:12d}  {i.filename}")

print("\n== assets/ non-bundleassets entries ==")
n = 0
for i in infos:
    if i.filename.startswith("assets/") and not i.filename.startswith("assets/bundleassets/") and not i.is_dir():
        print(f"{i.file_size:12d}  {i.filename}")
        n += 1
        if n > 120:
            print("... (truncated)")
            break
