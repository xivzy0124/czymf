import os, shutil, json

SRC = r"C:\Users\Administrator\AppData\Local\Temp\rea-apk-analysis"
DST = r"E:\创造与魔法\逆向分析结果"
os.makedirs(DST, exist_ok=True)
for sub in ["config", "javasrc", "lua", "js", "resources"]:
    os.makedirs(os.path.join(DST, sub), exist_ok=True)

# copies
shutil.copy2(os.path.join(SRC, "embedded_config.json"), os.path.join(DST, "config", "embedded_config.json"))
shutil.copy2(os.path.join(SRC, "generated_config", "WEB_SCHEMA.txt"), os.path.join(DST, "config", "WEB_SCHEMA.json"))
shutil.copy2(os.path.join(SRC, "extracted", "assets", "private-client", "resources.json"), os.path.join(DST, "resources", "private-client_resources.json"))
shutil.copy2(os.path.join(SRC, "mobile-entry.own.js"), os.path.join(DST, "js", "mobile-entry.own.js"))
for fn in os.listdir(os.path.join(SRC, "java")):
    if fn.endswith(".java"):
        shutil.copy2(os.path.join(SRC, "java", fn), os.path.join(DST, "javasrc", fn))
for fn in os.listdir(os.path.join(SRC, "lua")):
    if fn.endswith(".lua"):
        shutil.copy2(os.path.join(SRC, "lua", fn), os.path.join(DST, "lua", fn))

# generate proto from WEB_SCHEMA
j = json.load(open(os.path.join(SRC, "generated_config", "WEB_SCHEMA.txt"), encoding="utf-8"))
type_map = {5: "int32", 3: "int64", 8: "bool", 9: "string", 14: "int32"}

def ftype(f):
    t = f.get("type")
    if t == 11:
        return f["reference"]
    if t == 14:
        return f"int32 /* enum {f.get('reference')} */"
    return type_map.get(t, "bytes")

lines = [
    'syntax = "proto3";',
    "",
    "// Reconstructed from org.czymf.privateclient.GeneratedConfig#WEB_SCHEMA",
    "// Wire types observed by PrivateGateway.decode: 0=varint (int/bool/enum), 2=length-delimited (string/message), 1/5=fixed (skipped)",
    "// Field names keep the original spelling (some are non-standard proto field names).",
    "",
]
for msg, fields in j.items():
    lines.append(f"message {msg} {{")
    for num in sorted(fields, key=lambda x: int(x)):
        f = fields[num]
        rep = "repeated " if f.get("repeated") else ""
        lines.append(f"  {rep}{ftype(f)} {f['name']} = {num};")
    lines.append("}")
    lines.append("")
proto_path = os.path.join(DST, "config", "webPB_GameServerLogin.proto")
open(proto_path, "w", encoding="utf-8").write("\n".join(lines))
print("wrote", proto_path)
print("done packaging to", DST)
for root, dirs, files in os.walk(DST):
    for fn in files:
        p = os.path.join(root, fn)
        print(f"  {os.path.getsize(p):10d}  {os.path.relpath(p, DST)}")
