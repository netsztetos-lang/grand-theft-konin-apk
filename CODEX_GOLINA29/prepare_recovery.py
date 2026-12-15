#!/usr/bin/env python3
"""Build a recovery workspace from the exact published Update 29 APK.
No signing keys are used. This is not a full original Godot source tree.
Python >= 3.11. Optional: --map PATH to the separately supplied full map ZIP.
"""
import argparse, hashlib, json, shutil, urllib.request, zipfile
from pathlib import Path, PurePosixPath
APK_URL="https://github.com/netsztetos-lang/grand-theft-konin-apk/releases/download/UPDATE-29-GOLINA/KONIN29_GOLINA_MAPA.apk"
APK_SHA="d91d9beffd7107cde90ac478b58b4fa60c65d9777ce235b8d64336c19a9238e6"
MAP_SHA="5e6b7b7e405a70b6a8b381d6d8a3bca269ebeb8c63838c16c4ced5b8aa77b86d"
def digest(p):
    with p.open("rb") as f: return hashlib.file_digest(f,"sha256").hexdigest()
def safe(root,name):
    n=PurePosixPath(name)
    if n.is_absolute() or ".." in n.parts or "\\" in name: raise ValueError(name)
    return root.joinpath(*n.parts)
def write(root,name,data):
    p=safe(root,name); p.parent.mkdir(parents=True,exist_ok=True); p.write_bytes(data)
def main():
    a=argparse.ArgumentParser()
    a.add_argument("--apk",type=Path,default=Path("KONIN29_GOLINA_MAPA.apk"))
    a.add_argument("--map",type=Path,default=Path("KONIN29_MAPA_PELNA.zip"))
    a.add_argument("--out",type=Path,default=Path("GODOT29_RECOVERY"))
    args=a.parse_args()
    if args.out.exists(): raise SystemExit("Use a new empty output path.")
    if not args.apk.exists(): urllib.request.urlretrieve(APK_URL,args.apk)
    if digest(args.apk)!=APK_SHA: raise SystemExit("APK SHA-256 mismatch")
    with zipfile.ZipFile(args.apk) as z:
        if z.testzip(): raise SystemExit("APK CRC failure")
        runtime=args.out/"runtime_exact"
        for info in z.infolist():
            if info.is_dir() or not info.filename.startswith("assets/"): continue
            path=info.filename.removeprefix("assets/")
            if path.startswith("dexopt/") or path=="assets.sparsepck": continue
            write(runtime,path,z.read(info))
    reference=Path(__file__).resolve().parent/"V85_ODZYSK"
    if not reference.is_dir(): reference=Path(__file__).resolve().parents[2]/"V85_ODZYSK"
    if reference.is_dir(): shutil.copytree(reference,args.out/"reference_V85")
    # Keep exported runtime and recovered editable source separate.
    # Never substitute older main.gd or hud.gd for the Update 29 wrappers.
    status={"apk_sha256":APK_SHA,"reference_v85_present":reference.is_dir(),"full_map29_applied":False}
    if args.map.exists():
        if digest(args.map)!=MAP_SHA: raise SystemExit("Map SHA-256 mismatch")
        with zipfile.ZipFile(args.map) as z:
            if z.testzip(): raise SystemExit("Map CRC failure")
            manifest=json.loads(z.read("manifest.json"))
            if manifest["id"]!="STAROWKA_29_GOLINA_MIASTO" or manifest["requires"]!="BASE": raise ValueError("Wrong map")
            # Verify every input and original hash before overlaying the exported runtime.
            for f in manifest["files"]:
                p=safe(runtime,f["path"]); b=z.read(f["path"])
                if len(b)!=f["size"] or hashlib.sha256(b).hexdigest()!=f["sha256"]: raise ValueError(f["path"])
                before=digest(p) if p.is_file() else "MISSING"
                if before!=f["before"]: raise ValueError("Wrong base: "+f["path"])
            shutil.copytree(runtime,args.out/"runtime_with_map29")
            for f in manifest["files"]: write(args.out/"runtime_with_map29",f["path"],z.read(f["path"]))
            write(args.out,"map29_manifest.json",z.read("manifest.json"))
            status["full_map29_applied"]=True
    else: print("WARNING: full map not supplied; Golina overlays are not in the APK.")
    write(args.out,"RECOVERY_STATUS.json",json.dumps(status,indent=2).encode())
    print(json.dumps(status,indent=2))
    print("Recover compiled scripts/scenes with a Godot-compatible GDRE version; keep the exact runtime untouched.")
if __name__=="__main__": main()
