#!/usr/bin/env python3
"""Update 31: conditional Golina cemetery parking start on signed APK 29.
Build and signing are separate; no private key on GitHub.
"""
import base64, copy, hashlib as h, json, struct as s, subprocess, sys, urllib.request, zipfile as z
from pathlib import Path
BASE='d91d9beffd7107cde90ac478b58b4fa60c65d9777ce235b8d64336c19a9238e6'
CERT='2c595061f9eb1444fd9067cb7247da91a0e82499037d668ee6c961a448d2e79b'
URL='https://github.com/netsztetos-lang/grand-theft-konin-apk/releases/download/UPDATE-29-GOLINA/KONIN29_GOLINA_MAPA.apk'
def sha(p):
    with p.open('rb') as f: return h.file_digest(f,'sha256').hexdigest()
def replace_once(b,a,c):
    assert b.count(a)==1, repr(a)
    return b.replace(a,c,1)
def patch_main(b):
    b=replace_once(b,b'var _rondo_player: CharacterBody3D',b'''var _rondo_player: CharacterBody3D
const GOLINA_START := Vector3(-11074.108185, 11.170486, -3845.732531)
const GOLINA_YAW := -1.5252
var _spawn_golina: bool = false

func _golina_parking_available() -> bool:
    var manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/r10029/manifest.json"))
    if not manifest is Dictionary:
        return false
    var cells = manifest.get("tiles", {})
    if not cells is Dictionary or not cells.has("-44_15"):
        return false
    var tile = JSON.parse_string(FileAccess.get_file_as_string("res://assets/r10029/tiles/-44_15.json"))
    if not tile is Dictionary:
        return false
    var verts = tile.get("drive_asphalt", [])
    if not verts is Array:
        return false
    var p := Vector2(GOLINA_START.x, GOLINA_START.z)
    for i in range(0, verts.size() - 8, 9):
        var a := Vector2(float(verts[i]), float(verts[i+2]))
        var b := Vector2(float(verts[i+3]), float(verts[i+5]))
        var c := Vector2(float(verts[i+6]), float(verts[i+8]))
        var area := (b-a).cross(c-a)
        if absf(area) < 0.00001:
            continue
        var u := (b-a).cross(p-a)
        var v := (c-b).cross(p-b)
        var w := (a-c).cross(p-c)
        if (u >= -0.001 and v >= -0.001 and w >= -0.001) or (u <= 0.001 and v <= 0.001 and w <= 0.001):
            return true
    return false''')
    b=replace_once(b,b'        _rondo_player = super._vehicle(label, scene, pos, variant)',b'''        _spawn_golina = _golina_parking_available()
        if _spawn_golina:
            pos = GOLINA_START
        _rondo_player = super._vehicle(label, scene, pos, variant)''')
    b=replace_once(b,b'car.rotation.y = RONDO_START_YAW',b'car.rotation.y = GOLINA_YAW if _spawn_golina else RONDO_START_YAW')
    return b
def build(src,tmp):
    with z.ZipFile(src) as old,z.ZipFile(tmp,'w') as new:
        m='assets/scripts/main.gd';p='assets/assets.sparsepck';a='AndroidManifest.xml'
        main=patch_main(old.read(m))
        b=old.read(p); count=s.unpack_from('<I',b,104)[0]; i=108; entries=[]; matched=0
        for _ in range(count):
            l=s.unpack_from('<I',b,i)[0];name=b[i+4:i+4+l].rstrip(b'\0').decode();entry=b[i:i+40+l];i+=40+l
            if 'assets/'+name==m:
                off,size,md5,flags=s.unpack_from('<QQ16sI',entry,4+l)
                assert size==len(old.read(m)) and md5==h.md5(old.read(m)).digest()
                entry=entry[:4+l]+s.pack('<QQ16sI',off,len(main),h.md5(main).digest(),flags)
                matched+=1
            entries.append(entry)
        assert matched==1 and i==len(b)
        changes={m:main,p:b[:108]+b''.join(entries),a:replace_once(old.read(a),bytes.fromhex('0800001054000000'),bytes.fromhex('0800001055000000'))}
        for info in old.infolist():
            info=copy.copy(info);info.extra=b''
            if info.compress_type==0:
                pad=-(new.fp.tell()+30+len(info.filename.encode()))%4
                if pad:info.extra=s.pack('<HH',0xcafe,pad)+bytes(pad)
            new.writestr(info,changes[info.filename] if info.filename in changes else old.read(info.filename))
    with z.ZipFile(src) as a,z.ZipFile(tmp) as b:
        assert b.testzip() is None and a.namelist()==b.namelist()
        assert {n for n in a.namelist() if a.read(n)!=b.read(n)}==set(changes)
def lp(b):return s.pack('<I',len(b))+b
def unlp(b):
    n=s.unpack_from('<I',b)[0];assert 4+n<=len(b)
    return b[4:4+n],b[4+n:]
def eocd(b):
    e=len(b)-22;assert b[e:e+4]==b'PK\x05\x06'
    return e,s.unpack_from('<I',b,e+16)[0]
def signer_material(b):
    e,cd=eocd(b);size=s.unpack_from('<Q',b,cd-24)[0];st=cd-size-8
    assert b[cd-16:cd]==b'APK Sig Block 42'
    q=st+8
    while q<cd-24:
        n,i=s.unpack_from('<QI',b,q)
        if i==0x7109871a:
            ss,rest=unlp(b[q+12:q+8+n]);assert not rest
            signer,rest=unlp(ss);assert not rest
            sd,rest=unlp(signer);sig,rest=unlp(rest);pub,rest=unlp(rest);assert not rest
            ds,rest=unlp(sd);certs,rest=unlp(rest);attrs,rest=unlp(rest);assert not rest and not attrs
            cert,rest=unlp(certs);assert not rest and h.sha256(cert).hexdigest()==CERT
            return cert,pub
        q+=8+n
    raise ValueError('No v2 signer')
def digest(sections):
    chunks=[]
    for section in sections:
        for i in range(0,len(section),1048576):
            ch=section[i:i+1048576];chunks.append(h.sha256(b'\xa5'+s.pack('<I',len(ch))+ch).digest())
    return h.sha256(b'\x5a'+s.pack('<I',len(chunks))+b''.join(chunks)).digest()
def main():
    src=Path('KONIN29_GOLINA_MAPA.apk');tmp=Path('unsigned31.apk');out=Path('KONIN31_START_GOLINA.apk')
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
    sig_path=Path(__file__).with_name('update31_signature.json')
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
