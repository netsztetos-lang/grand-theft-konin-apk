#!/usr/bin/env python3
"""Build a Map30-compatible inert GLB overlay using exact Codex source models.
Run with path to MODELE_REFERENCYJNE. No external Python dependencies."""
import base64, copy, hashlib, json, math, struct, sys, zipfile, zlib
from pathlib import Path
INDEX_Z64='eNq1me1O4zoQhu+lv0vwfHjG5laOVlFos2yWkqCmLNquuPczpXykdRpRA0KICFV5PPPOvPa4/2b94ld9V82uYD6765b1qp9d/fdv9rNZ1bOrWdX39aa/vO3api3/NP1Dteov9x+7vO+2bdX2t1WJVG6rxa9uWdysrmfzWbdubprW3nNBHFzh5rvfC5Rof3/MZ+tq2TwYBtC7p/m5LFc6l3AA1b9xnD/khA9j7h7W1WNVcnndNf1tSoH4Gs0hQT9M2FbLqt/WbVOXTWmf6Dfrh9vF7+o7WIttvX7s2rpcmjh/TaL7Vb3YfgvqOV9debPqHo3Xdo/1KGVuP1nv/9mt635T/sHyW5b//vrrbxGi2fwFLBfd3X212IzVLwV+LV/AcIBhzsXAFOb58UswONKN4eujoSnM10XDx5hvofgkGGF3KmckuRiZwhxHk4/RkaahQkMgpCBegCHumWI2zQiBwXLHQDS06ShF1CgBXTDLhszFxHQx3t7MLjL651UwxwIQcMD2LuThIOllglAErwgcg7dA/R5KEIsIkWxzInLOy5AeYyYdRoJVLJyQOglOFQI949H+i0QaowPPpsoQD5SJT1rfIiuCCJIygTj3IjsqFJEJvWfVACxDvETMxKeW4JmLYEqDF4fMtOcr+0IsHQJIVgxhqLxirvKJU1xg5EJMY7UuC4xRXhrN2h0UyFliWFD8MPfqM/GphShKATEKCJjADvAZD87qUaIieo4oLgx7zodc6VNriR4NpCrOfkhegyewnDirCImmjNJB5Wmu9KnlKGPB+1oPhjyo79wch6S+JRQRne50BOsu2hOtrovoovUxODbPi8PyzlY4cbLxc4iHzCRieg5BMmu0AkILxhFYoHvzEt21FXmwMtKoMCxhOXffaOvHsTMQ4tveFOVoUgCz9RwKTlH2j8P9HDGDMXIwMec7EQn7mIHgKcT+8YBBGQw/xUhTFXLkGDENOZkp1QyCThCSREXErKpKjxiEp8IwJz6fAG6CkIThPWQgYAKRyG1mkIFIjwdvhIskT1lB0GnC89MwBMkB8GlA2to+A+BPA1KhJcM80p16QmdWziAkTffecxeJDJojQzhNSLPkMlw83WzfCWmWYoYO6W478Nc0TSGjmBAmEAkBMoRAnCAkDREzhECaIKRbXcioV+QJRCq2z9giMGnridMNSU6eZIKQ5onOqlhf/qpWVbm8T290gWyS9CB+N06RjdG6L2A2F1Cb3YWcDf8u+ANvd+fRH1bNYuSij1ELAAg2THj2EF5aR0OhhEE8IQaWmH829eW2qVd1O4IWm+HYTr4iNkvZfPXOtinb5n1bm9PIB9vyRyfL5S1687jRi23xbx4h/tjo3LmAsfuCdxMC93nC2G3ggMDu04T0vB3ecwSaDVh37bIr75qqH5u9LnYvtmnIEIF9MbxC+PjXGDfdqmkr1PLxd7Ud6S0Hgx0hHEWi7kxMKDfrqq/KtKrE3r0LxRoz8wuZI0RaV+EVoeFziDiyfnOY/a2s+Q55PDzUu7MBI13hmPDrADgVAdHRfW8GgKYi+DSAXLm4q9tNtd6OBOKUC3ABrAuDEs1tstjfLvudLXuyXSLapjG0RkT39OPpf5t9/II='
INDEX_SHA='731bfbf2e934ec02d1e3326b91c0e200c9f25430d39a1e33540fe6924aa457e2'
O=(-11074.108185,11.0,-3845.732531)
HOUSES=[
 # name, existing sector index, road-facing wall midpoint, outward normal, width, original eave
 ('dom_szary',4,(-11078.291,10.88356356,-3796.559),(-.402762738,-.915304418),5.55662,4.5,10,7,3.3),
 ('dom_pietrowy',12,(-11116.81,10.93972609,-3814.585),(.115210351,-.993341117),15.79719,4.5,8.4,7,6),
 ('dom_rozowy',19,(-11060.549,10.91834906,-3806.8735),(.120480752,-.992715663),6.99697,4.5,11,6.8,3.2)]
PROPS=[
 ('drzewo',(-11040.0344,11.4414,-3921.3164),4.09564,1),
 ('drzewo',(-11062.037,11.3159,-3901.4075),6.07062,1),
 ('drzewo',(-11071.8173,11.346,-3906.5268),5.92839,1),
 ('krzew',(-11021.9072,10.9388,-3817.7792),1.94308,.30),
 ('krzew',(-11025.1203,10.9551,-3823.4955),3.81744,.30),
 ('krzew',(-11019.5988,10.9306,-3814.9096),5.31911,.30),
 ('krzew',(-11015.1741,10.922,-3811.9338),4.28094,.30),
 ('latarnia',(-11151.7948,10.9567,-3824.0539),1.43896,1),
 ('latarnia',(-11119.3629,10.984,-3833.5979),-1.67212,1),
 ('latarnia',(-11089.7757,10.9743,-3830.2206),-1.67212,1)]
EXPECTED={
 'dom_szary':'576ab9ad00f2a3e812ea3aa81e4898a944ea6f45',
 'dom_pietrowy':'956fc32f2031b49d3bba0bfe566807bcda83d37d',
 'dom_rozowy':'f2124e7d107b1f179c2298ede67438b2b5cd75a7',
 'drzewo':'91f13ec48f198e7e272f0016b65d96d609c40353',
 'krzew':'ab75bbee21ee7cb42f3ffeb2747084d61e7beafc',
 'latarnia':'eb8d6b2af29c34600b5d95c8ea3a2a4764969bac'}
def sha(b):return hashlib.sha256(b).hexdigest()
def enc(d):return json.dumps(d,separators=(',',':'),ensure_ascii=False).encode()
def pad(b,fill=b'\0'):return b+fill*((-len(b))%4)
def unpack(b):
 assert struct.unpack_from('<III',b)==(0x46546c67,2,len(b))
 j,t=struct.unpack_from('<II',b,12);assert t==0x4e4f534a
 d=json.loads(b[20:20+j]);l,t=struct.unpack_from('<II',b,20+j)
 assert t==0x004e4942 and 28+j+l==len(b)
 return d,b[28+j:]
def main(src):
 old=zlib.decompress(base64.b64decode(INDEX_Z64));assert sha(old)==INDEX_SHA
 index=json.loads(old);assert len(index['models'])==69
 d={'asset':{'version':'2.0','generator':'GTK33 Codex GLB integration'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'materials':[],'meshes':[],'accessors':[],'bufferViews':[],'buffers':[]}
 buf=bytearray();templates={}
 for name,expected in EXPECTED.items():
  b=(src/(name+'.glb')).read_bytes()
  assert hashlib.sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()==expected
  q,bb=unpack(b);assert not set(q)&{'animations','skins','cameras','extensionsUsed','extensionsRequired','extensions','images','textures'}
  assert len(q['buffers'])==1 and not q['buffers'][0].get('uri')
  vo,ao,mo,ma=[len(d[k]) for k in ('bufferViews','accessors','meshes','materials')]
  bo=len(buf);buf.extend(pad(bb))
  for view in q['bufferViews']:
   view=copy.deepcopy(view);assert view['buffer']==0;view['byteOffset']=bo+view.get('byteOffset',0);d['bufferViews'].append(view)
  for ac in q['accessors']:
   ac=copy.deepcopy(ac);assert 'sparse' not in ac;ac['bufferView']+=vo;d['accessors'].append(ac)
  for mesh in q['meshes']:
   mesh=copy.deepcopy(mesh)
   for p in mesh['primitives']:
    assert p.get('mode',4)==4 and 'targets' not in p and 'extensions' not in p
    p['attributes']={k:v+ao for k,v in p['attributes'].items()}
    if 'indices' in p:p['indices']+=ao
    if 'material' in p:p['material']+=ma
   d['meshes'].append(mesh)
  d['materials'].extend(q['materials'])
  nodes=copy.deepcopy(q['nodes'])
  assert q['scenes'][q.get('scene',0)]['nodes']==list(range(len(nodes)))
  for node in nodes:
   assert 'children' not in node and 'mesh' in node
   node['mesh']+=mo
  templates[name]=nodes
 def addnode(n):
  i=len(d['nodes']);d['nodes'].append(n);return i
 def place(name,pos,yaw,scale,nodes,front=0,offset=0):
  children=[addnode(copy.deepcopy(n)) for n in nodes]
  # Offset source front from its original z to wall plane, preserve original mesh and colours.
  inner=addnode({'name':name+'_source','translation':[0,0,-front+offset],'children':children})
  root=addnode({'name':name,'translation':[pos[i]-O[i] for i in range(3)],'rotation':[0,math.sin(yaw/2),0,math.cos(yaw/2)],'scale':scale,'children':[inner]})
  d['scenes'][0]['nodes'].append(root)
 for name,i,pos,n,w,h,ow,od,oh in HOUSES:
  nodes=templates[name];yaw=math.atan2(n[0],n[1]);front=od/2
  # Cover existing facade with a very thin panel. Old wall and roof remain physical.
  panel=copy.deepcopy(next(t for t in nodes if t['name']=='dom'))
  assert 'rotation' not in panel and 'matrix' not in panel
  panel['translation']=[0,oh/2,front];panel['scale']=[1,1,.008]
  place(name+'_panel_'+str(i),pos,yaw,[(w-.06)/ow,h/oh,1],[panel],front,.19)
  details=[t for t in nodes if t['name'].split('.')[0] in ('rama','szyba','slupek','drzwi','balkon','balustrada','porecz')]
  assert details
  place(name+'_detale_'+str(i),pos,yaw,[min((w-.10)/ow,1.35),h/oh,1],details,front,.25)
 for name,pos,yaw,scale in PROPS:
  place(name,pos,yaw,[scale,scale,scale],templates[name])
 d['buffers']=[{'byteLength':len(buf)}]
 # Match strict in-game validation, including a single local BIN and no unsupported extensions.
 assert len(d['nodes'])<=256 and len(d['bufferViews'])<=1024 and len(d['accessors'])<=1024
 assert all(1<=a['count']<=300000 for a in d['accessors'])
 assert sum(a['count'] for a in d['accessors'])<=900000
 assert all(v.get('byteOffset',0)+v['byteLength']<=len(buf) for v in d['bufferViews'])
 assert all(0<=a['bufferView']<len(d['bufferViews']) for a in d['accessors'])
 jj=pad(enc(d),b' ');assert len(jj)<=524288
 glb=struct.pack('<III',0x46546c67,2,28+len(jj)+len(buf))+struct.pack('<II',len(jj),0x4e4f534a)+jj+struct.pack('<II',len(buf),0x004e4942)+buf
 assert len(glb)<4*1024*1024;unpack(glb)
 ip='assets/konin_visuals/index.json';mp='assets/konin_visuals/models/golina33_codex_elewacje.glb'
 index['models'].append({'file':mp,'origin':list(O),'radius':260})
 assert len(index['models'])==70 and len({m['file'] for m in index['models']})==70
 payload={ip:enc(index),mp:bytes(glb)}
 manifest={'schema':1,'base':'R10044_V27_TEST','id':'STAROWKA_33_GOLINA_CODEX_MODELE','requires':'STAROWKA_30_GOLINA_CMENTARZ','files':[{'path':p,'before':INDEX_SHA if p==ip else 'MISSING','sha256':sha(b),'size':len(b)} for p,b in payload.items()]}
 out=Path('KONIN33_MODELE_NA30.zip')
 with zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED,compresslevel=9) as w:
  w.writestr('manifest.json',enc(manifest))
  for p,b in payload.items():w.writestr(p,b)
 with zipfile.ZipFile(out) as w:
  assert w.testzip() is None
  assert all(sha(w.read(f['path']))==f['sha256'] for f in manifest['files'])
  assert json.loads(w.read(ip))['models'][:-1]==json.loads(old)['models']
 print(json.dumps({'zip_bytes':out.stat().st_size,'zip_sha256':sha(out.read_bytes()),'models_total':70,'source_models':len(EXPECTED),'facades':len(HOUSES),'props':len(PROPS),'nodes':len(d['nodes']),'glb_bytes':len(glb)},indent=2))
if __name__=='__main__':main(Path(sys.argv[1]))
