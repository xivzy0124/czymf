import json, os

BASE = r"C:\Users\Administrator\AppData\Local\Temp\rea-apk-analysis"

def load(name):
    with open(os.path.join(BASE, name), "r", encoding="utf-8-sig") as f:
        return json.load(f)

gc = load("class_GeneratedConfig.json")["normalized_result"]
print("=== GeneratedConfig fields ===")
outdir = os.path.join(BASE, "generated_config")
os.makedirs(outdir, exist_ok=True)
for fld in gc.get("fields", []):
    name = fld["name"]
    typ = fld.get("reported_type")
    dv = fld.get("dex_static_value")
    val = dv.get("value") if isinstance(dv, dict) else dv
    if isinstance(val, str) and len(val) > 200:
        fp = os.path.join(outdir, name + ".txt")
        with open(fp, "w", encoding="utf-8") as f:
            f.write(val)
        print(f"  {name}: {typ} = <str len={len(val)}> -> {fp}  head={val[:160]!r}")
    else:
        print(f"  {name}: {typ} = {val!r}")

pg = load("class_PrivateGateway.json")["normalized_result"]
print("\n=== PrivateGateway fields ===")
for fld in pg.get("fields", []):
    dv = fld.get("dex_static_value")
    val = dv.get("value") if isinstance(dv, dict) else dv
    sval = str(val)
    if len(sval) > 200:
        sval = sval[:200] + "..."
    print(f"  {fld['name']}: {fld.get('reported_type')} = {sval}")
print("\n=== PrivateGateway methods ===")
for m in pg.get("methods", []):
    print(" ", m.get("name"), m.get("reported_signature"), m.get("dex_descriptor"), m.get("access_flags"))
