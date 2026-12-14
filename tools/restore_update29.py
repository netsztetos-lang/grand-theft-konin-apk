#!/usr/bin/env python3
"""Restore the exact signed Update 29 APK from the published Update 26."""
import base64, copy, hashlib as h, struct as s, sys, urllib.request, zipfile as z, zlib
from pathlib import Path
BASE='10d531fee20fdcb940138c327a0feabcd6aa5da820a12dee817585b05a9a2375'
TARGET='d91d9beffd7107cde90ac478b58b4fa60c65d9777ce235b8d64336c19a9238e6'
URL='https://github.com/netsztetos-lang/grand-theft-konin-apk/releases/download/UPDATE-26-GOLINA/KONIN26_GOLINA_BEZ_BLOKADY.apk'
PAYLOAD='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'
def sha(p):
    with p.open('rb') as f: return h.file_digest(f,'sha256').hexdigest()
def main():
    src=Path(sys.argv[1] if len(sys.argv)>1 else 'KONIN26_GOLINA_BEZ_BLOKADY.apk')
    out=Path(sys.argv[2] if len(sys.argv)>2 else 'KONIN29_GOLINA_MAPA.apk')
    if src.resolve()==out.resolve(): raise ValueError('Input and output must differ')
    if not src.exists(): urllib.request.urlretrieve(URL,src)
    if sha(src)!=BASE: raise ValueError('Base SHA mismatch')
    blob=zlib.decompress(base64.b64decode(PAYLOAD)); n=s.unpack_from('<I',blob)[0]
    hud=blob[4:4+n]; sig=blob[4+n:]
    tmp=out.with_suffix('.unsigned.tmp'); candidate=out.with_suffix('.candidate.tmp')
    try:
        with z.ZipFile(src) as base, z.ZipFile(tmp,'w') as dst:
            loader=base.read('assets/scripts/map_updates.gd')
            old=b'obj["models"].size() > 64'
            assert loader.count(old)==1
            loader=loader.replace(old,b'obj["models"].size() > 72')
            removed={'assets/scripts/hud.gdc','assets/scripts/hud.gd.remap'}
            add={'assets/scripts/map_updates.gd':loader,'assets/scripts/hud.gd':hud,'assets/scripts/hud_r10044.gdc':base.read('assets/scripts/hud.gdc'),'assets/scripts/hud_r10044.gd.remap':b'[remap]\n\npath="res://scripts/hud_r10044.gdc"\n'}
            p='assets/assets.sparsepck'; b=base.read(p); count=s.unpack_from('<I',b,104)[0]; i=108; entries=[]
            def entry(name,data,off=0,flags=0):
                name=name.encode();name+=b'\0'*((-len(name))%4)
                return s.pack('<I',len(name))+name+s.pack('<QQ16sI',off,len(data),h.md5(data).digest(),flags)
            for _ in range(count):
                l=s.unpack_from('<I',b,i)[0];name=b[i+4:i+4+l].rstrip(b'\0').decode();oldentry=b[i:i+40+l];i+=40+l
                if 'assets/'+name in removed:continue
                if 'assets/'+name in add:
                    off,oldsize,md5,flags=s.unpack_from('<QQ16sI',oldentry,4+l)
                    assert oldsize==len(base.read('assets/'+name))
                    oldentry=entry(name,add['assets/'+name],off,flags)
                entries.append(oldentry)
            assert i==len(b)
            names=['assets/scripts/hud.gd','assets/scripts/hud_r10044.gdc','assets/scripts/hud_r10044.gd.remap']
            for name in names:entries.append(entry(name[7:],add[name]))
            add[p]=b[:104]+s.pack('<I',len(entries))+b''.join(entries)
            m='AndroidManifest.xml';manifest=base.read(m);old=bytes.fromhex('0800001053000000')
            assert manifest.count(old)==1
            add[m]=manifest.replace(old,bytes.fromhex('0800001054000000'))
            def write(info,data):
                info.extra=b''
                if info.compress_type==0:
                    pad=-(dst.fp.tell()+30+len(info.filename.encode()))%4
                    if pad:info.extra=s.pack('<HH',0xcafe,pad)+bytes(pad)
                dst.writestr(info,data)
            for a in base.infolist():
                if a.filename in removed:continue
                write(copy.copy(a),add[a.filename] if a.filename in add else base.read(a.filename))
            for name in names:
                a=z.ZipInfo(name);a.create_system=3;a.external_attr=25165824
                write(a,add[name])
        u=tmp.read_bytes();e=len(u)-22
        if u[e:e+4]!=b'PK\x05\x06':raise ValueError('Bad ZIP end')
        cd=s.unpack_from('<I',u,e+16)[0]
        with candidate.open('wb') as f:
            f.write(u[:cd]);f.write(sig);f.write(u[cd:e+16]);f.write(s.pack('<I',cd+len(sig)));f.write(u[e+20:])
        del u
        if sha(candidate)!=TARGET:raise ValueError('Target SHA mismatch; no release.')
        with z.ZipFile(candidate) as archive:
            if archive.testzip() is not None:raise ValueError('CRC error')
        candidate.replace(out)
        print('VERIFIED',out,TARGET)
    finally:
        tmp.unlink(missing_ok=True);candidate.unlink(missing_ok=True)
if __name__=='__main__':main()
