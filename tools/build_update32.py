#!/usr/bin/env python3
"""Build Update 32 on the verified signed Update 31, with no private key in CI."""
import base64, copy, hashlib as h, json, struct as s, subprocess, urllib.request, zipfile as z
from pathlib import Path
from build_update31 import sha, replace_once, lp, eocd, signer_material, digest
BASE='d4a6dbe02ef5c4b0fdcbafdb1b2c35933601fc95432bdec58dc211f6aa14275e'
URL='https://github.com/netsztetos-lang/grand-theft-konin-apk/releases/download/UPDATE-31-START-GOLINA/KONIN31_START_GOLINA.apk'
HERE=Path(__file__).parent
def build(src,tmp):
    with z.ZipFile(src) as old,z.ZipFile(tmp,'w') as new:
        m='assets/scripts/main.gd';p='assets/assets.sparsepck';a='AndroidManifest.xml'
        original=old.read(m)
        assert b'GOLINA_START' in original and b'func _ready(' not in original
        # Inline the module as an inner class so the existing Godot sparse-PCK index
        # needs only the new size and MD5 of main.gd, not a new resource path.
        module=(HERE/'golina_ground_visual.gd').read_text()
        assert module.startswith('extends Node\n')
        inner='class GolinaGroundVisual:\n'+''.join('    '+line+'\n' if line else '\n' for line in module.splitlines())
        hook='\nfunc _ready() -> void:\n    super._ready()\n    var ground_visual = GolinaGroundVisual.new()\n    ground_visual.game = self\n    add_child(ground_visual)\n\n'
        main=original.rstrip()+b'\n'+hook.encode()+inner.encode()
        for tex in ('soil','grass','dry_grass'):
            imp=old.read('assets/assets/r10014/'+tex+'.png.import').decode()
            path=imp.split('path="res://',1)[1].split('"',1)[0]
            assert 'assets/'+path in old.namelist(),path
        b=old.read(p); count=s.unpack_from('<I',b,104)[0]; i=108; entries=[]; matched=0
        for _ in range(count):
            l=s.unpack_from('<I',b,i)[0];name=b[i+4:i+4+l].rstrip(b'\0').decode();entry=b[i:i+40+l];i+=40+l
            if 'assets/'+name==m:
                off,size,md5,flags=s.unpack_from('<QQ16sI',entry,4+l)
                assert size==len(original) and md5==h.md5(original).digest()
                entry=entry[:4+l]+s.pack('<QQ16sI',off,len(main),h.md5(main).digest(),flags)
                matched+=1
            entries.append(entry)
        assert matched==1 and i==len(b)
        changes={m:main,p:b[:108]+b''.join(entries),a:replace_once(old.read(a),bytes.fromhex('0800001055000000'),bytes.fromhex('0800001056000000'))}
        for info in old.infolist():
            info=copy.copy(info);info.extra=b''
            if info.compress_type==0:
                pad=-(new.fp.tell()+30+len(info.filename.encode()))%4
                if pad:info.extra=s.pack('<HH',0xcafe,pad)+bytes(pad)
            new.writestr(info,changes[info.filename] if info.filename in changes else old.read(info.filename))
    with z.ZipFile(src) as a,z.ZipFile(tmp) as b:
        assert b.testzip() is None and a.namelist()==b.namelist()
        assert {n for n in a.namelist() if a.read(n)!=b.read(n)}==set(changes)
def main():
    src=Path('KONIN31_START_GOLINA.apk');tmp=Path('unsigned32.apk');out=Path('KONIN32_GOLINA_GRAFIKA.apk')
    if not src.exists():urllib.request.urlretrieve(URL,src)
    assert sha(src)==BASE
    build(src,tmp)
    b=tmp.read_bytes();e,cd=eocd(b)
    d=digest([memoryview(b)[:cd],memoryview(b)[cd:e],b[e:]])
    cert,pub=signer_material(src.read_bytes())
    sd=lp(lp(s.pack('<I',0x0103)+lp(d)))+lp(lp(cert))+lp(b'')
    print('UNSIGNED_SHA='+sha(tmp),flush=True)
    print('CONTENT_DIGEST='+d.hex(),flush=True)
    print('SIGNED_DATA_SHA='+h.sha256(sd).hexdigest(),flush=True)
    sig_path=HERE/'update32_signature.json'
    if not sig_path.exists():return
    spec=json.loads(sig_path.read_text())
    assert spec['unsigned_sha256']==sha(tmp) and spec['content_digest']==d.hex()
    signature=base64.b64decode(spec['signature_b64'],validate=True)
    Path('pub.der').write_bytes(pub);Path('signed_data.bin').write_bytes(sd);Path('sig.bin').write_bytes(signature)
    subprocess.run(['openssl','pkey','-pubin','-inform','DER','-in','pub.der','-out','pub.pem'],check=True)
    subprocess.run(['openssl','dgst','-sha256','-verify','pub.pem','-signature','sig.bin','signed_data.bin'],check=True)
    signer=lp(sd)+lp(lp(s.pack('<I',0x0103)+lp(signature)))+lp(pub)
    value=lp(lp(signer));pair=s.pack('<QI',4+len(value),0x7109871a)+value
    size=len(pair)+24;block=s.pack('<Q',size)+pair+s.pack('<Q',size)+b'APK Sig Block 42'
    with out.open('wb') as f:
        f.write(b[:cd]);f.write(block);f.write(b[cd:e+16]);f.write(s.pack('<I',cd+len(block)));f.write(b[e+20:])
    final=out.read_bytes();ee,cc=eocd(final);assert cc==cd+len(block)
    eocd0=final[ee:ee+16]+s.pack('<I',cd)+final[ee+20:]
    assert digest([memoryview(final)[:cd],memoryview(final)[cc:ee],eocd0])==d
    assert signer_material(final)==(cert,pub)
    with z.ZipFile(out) as archive:assert archive.testzip() is None
    print('FINAL_SHA='+sha(out),flush=True)
if __name__=='__main__':main()
