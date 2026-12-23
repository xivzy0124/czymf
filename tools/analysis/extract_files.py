import zipfile, os, sys, glob

APK = r"E:\创造与魔法\创造与魔法-123.apk"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "extracted")
os.makedirs(OUT, exist_ok=True)

zf = zipfile.ZipFile(APK)

names = [
    "assets/private-client/resources.json",
    "assets/private-client/pvp_sword_mask.png",
    "assets/build_info",
    "assets/shellinfo",
    "assets/channel_msg.txt",
    "assets/supplierconfig.json",
    "assets/herosdkcfg.xml",
    "assets/ultrasdkinitcfg.xml",
    "assets/dtf_code_config.json",
    "assets/yj_exchange_3.18.0.682.xml",
    "assets/zlsioh.dat",
    "assets/bid-log-key-public.key",
    "assets/bin/Data/boot.config",
    "assets/bin/Data/Managed/Metadata/global-metadata.dat",
    "lib/arm64-v8a/libprivatebridge.so",
    "lib/arm64-v8a/libprivatebridge.config.so",
    "lib/arm64-v8a/libprivatebridge.agent.so",
    "lib/x86/libprivatebridge.so",
    "lib/x86/libprivatebridge.config.so",
    "lib/x86/libprivatebridge.agent.so",
    "lib/arm64-v8a/libil2cpp.so",
    "lib/arm64-v8a/libmain.so",
    "lib/arm64-v8a/libweconvert.so",
    "lib/arm64-v8a/libsecsdk.so",
    "AndroidManifest.xml",
    "META-INF/PRIVATEW.RSA",
    "assets/bin/Data/data.unity3d",
] + [f"classes{i}.dex" if i > 1 else "classes.dex" for i in range(1, 8)]

for name in names:
    try:
        data = zf.read(name)
    except KeyError:
        print("MISSING", name)
        continue
    dest = os.path.join(OUT, name.replace("/", os.sep))
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "wb") as f:
        f.write(data)
    print(f"{len(data):12d}  {name}")
