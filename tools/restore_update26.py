#!/usr/bin/env python3
"""Reconstruct the original, already signed UPDATE 26 APK without the signing key.
Use Python 3.13.5 with zlib 1.3.1. Fail closed if final SHA-256 differs.
Usage: python restore_update26.py [R10044.apk] [output.apk]
If the input does not exist, download the original R10044 release.
"""
import base64, copy, hashlib, struct, sys, urllib.request, zipfile, zlib
from pathlib import Path
BASE_SHA = '063b8bf04abb610e6cb318febfc9e78fe40b3e5f3fbce9dd9caf550b7bd9d696'
TARGET_SHA = '10d531fee20fdcb940138c327a0feabcd6aa5da820a12dee817585b05a9a2375'
URL = 'https://github.com/netsztetos-lang/grand-theft-konin-apk/releases/download/R10044-MECZ-KOLORY/KONIN_R10044_MECZ_KOLORY.apk'
PAYLOAD = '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'
def sha(p):
    with p.open('rb') as f: return hashlib.file_digest(f, 'sha256').hexdigest()
def main():
    src = Path(sys.argv[1] if len(sys.argv)>1 else 'KONIN_R10044_MECZ_KOLORY.apk')
    out = Path(sys.argv[2] if len(sys.argv)>2 else 'KONIN26_GOLINA_BEZ_BLOKADY.apk')
    if src.resolve()==out.resolve(): raise ValueError('Input and output must differ')
    if not src.exists(): urllib.request.urlretrieve(URL,src)
    if sha(src)!=BASE_SHA: raise ValueError('Wrong base SHA-256')
    blob=zlib.decompress(base64.b64decode(PAYLOAD)); pos=0
    def take(n):
        nonlocal pos
        v=blob[pos:pos+n]; pos+=n
        if len(v)!=n: raise ValueError('Truncated patch')
        return v
    def num(): return struct.unpack('<I',take(4))[0]
    patches={}
    for name in ['assets/assets.sparsepck','assets/scripts/map_updates.gd','AndroidManifest.xml']:
        patches[name]=[(num(),num(),take(num())) for _ in range(num())]
    main_gd=take(num()); signature=take(num())
    if pos!=len(blob): raise ValueError('Trailing patch bytes')
    skip={'META-INF/KONIN_PR.RSA','META-INF/KONIN_PR.SF','META-INF/MANIFEST.MF','assets/scripts/main.gdc','assets/scripts/main.gd.remap'}
    tmp=out.with_suffix('.unsigned.tmp')
    candidate=out.with_suffix('.candidate.tmp')
    try:
        with zipfile.ZipFile(src) as old, zipfile.ZipFile(tmp,'w') as new:
            def write(info,data):
                info.extra=b''
                if info.compress_type==0:
                    pad=-(new.fp.tell()+30+len(info.filename.encode()))%4
                    if pad: info.extra=struct.pack('<HH',0xcafe,pad)+bytes(pad)
                new.writestr(info,data)
            for info in old.infolist():
                n=info.filename
                if n in skip: continue
                data=old.read(n)
                for i,j,v in reversed(patches.get(n,[])): data=data[:i]+v+data[j:]
                write(copy.copy(info),data)
            for n,data in [
                ('assets/scripts/main.gd',main_gd),
                ('assets/scripts/main_r10044.gdc',old.read('assets/scripts/main.gdc')),
                ('assets/scripts/main_r10044.gd.remap',b'[remap]\n\npath="res://scripts/main_r10044.gdc"\n')]:
                info=zipfile.ZipInfo(n); info.create_system=3; info.external_attr=25165824
                write(info,data)
        u=tmp.read_bytes(); e=len(u)-22
        if u[e:e+4]!=b'PK\x05\x06': raise ValueError('Unexpected ZIP end')
        cd=struct.unpack_from('<I',u,e+16)[0]
        with candidate.open('wb') as f:
            f.write(u[:cd]); f.write(signature); f.write(u[cd:e+16]); f.write(struct.pack('<I',cd+len(signature))); f.write(u[e+20:])
        del u
        if sha(candidate)!=TARGET_SHA: raise ValueError('Reconstruction SHA-256 mismatch; check Python/zlib versions. No APK published.')
        with zipfile.ZipFile(candidate) as z:
            if z.testzip() is not None: raise ValueError('ZIP CRC failure')
        candidate.replace(out)
        print('VERIFIED',out,TARGET_SHA)
    finally:
        tmp.unlink(missing_ok=True); candidate.unlink(missing_ok=True)
if __name__=='__main__': main()
