#!/usr/bin/env python3
"""Map29 parking surface infill. Python 3.11+, shapely>=2.1, numpy.
Dry-run by default; --apply changes two verified tile files, retaining backups.
Only for a separate, fully overlaid Map29 test workspace, not a phone update ZIP.
"""
import argparse, hashlib, json, shutil
from pathlib import Path
import numpy as np
from shapely import constrained_delaunay_triangles
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union

CENTER=(-11074.10818508733,-3845.7325313193724)
PARK=Polygon([(-11124.16480845894,-3847.5727669727057),(-11020.534475342894,-3855.3931189514697),(-11024.822240451933,-3843.892295666039),(-11037.663713801769,-3835.1231138240546),(-11045.868170374772,-3832.490163983777),(-11057.50352339272,-3832.813863129355),(-11123.810829550668,-3839.872727951035)])
EXPECTED={'-44_15':'e9b9ce4d13e536f9128b5b3cfd2e714a4f0e7d921e28f9482d6c9d9b3bcdb4fa','-44_14':'0f54f4f9eb87ca33a591b6ebd8fbdaee167e874d68293285f67959c626c56503'}

def sha(b): return hashlib.sha256(b).hexdigest()
def tris(a):
    for i in range(0,len(a),9):
        v=np.asarray(a[i:i+9],dtype=float).reshape(3,3)
        p=Polygon(v[:,[0,2]])
        if p.is_valid and p.area>1e-8: yield p,v

def polygons(g):
    if g.geom_type=='Polygon':
        if not g.is_empty and g.area>1e-8: yield g
    elif hasattr(g,'geoms'):
        for p in g.geoms: yield from polygons(p)

def main():
    a=argparse.ArgumentParser(); a.add_argument('project',type=Path); a.add_argument('--apply',action='store_true'); args=a.parse_args()
    root=args.project/'assets/r10029/tiles'; inputs={}; raw={}; paths={}
    target=PARK.intersection(Point(*CENTER).buffer(50))
    for k,digest in EXPECTED.items():
        p=root/(k+'.json'); b=p.read_bytes()
        if sha(b)!=digest: raise SystemExit('Unexpected tile hash; no files modified: '+str(p))
        paths[k]=p; raw[k]=b; inputs[k]=json.loads(b)
    existing=unary_union([p for d in inputs.values() for g,v in d.items() if g.startswith(('drive_','road_','bridge_','walk_')) for p,_ in tris(v) if p.intersects(target)])
    missing=target.difference(existing); new=[]; report={}
    for k,d in inputs.items():
        added=[]; pieces=[]
        for ground,v in tris(d['ground_soil']):
            if not ground.intersects(missing): continue
            for region in polygons(ground.intersection(missing)):
                for t in polygons(constrained_delaunay_triangles(region)):
                    if len(t.exterior.coords)!=4: raise ValueError('Not a triangle')
                    if t.area<1e-8: continue
                    if t.difference(region).area>1e-7: raise ValueError('Triangle outside target')
                    coords=list(t.exterior.coords)[:3]
                    m=np.vstack((v[:,0],v[:,2],np.ones(3)))
                    for x,z in coords:
                        y=float(np.linalg.solve(m,[x,z,1])@v[:,1])+0.06
                        added.extend([round(x,6),round(y,6),round(z,6)])
                    pieces.append(t)
        d['drive_asphalt'].extend(added)
        new.extend(pieces)
        report[k]={'triangles':len(added)//9,'added_m2':round(sum(p.area for p in pieces),3)}
    union=unary_union(new)
    overlap=union.intersection(existing).area; outside=union.difference(target).area
    gap=missing.difference(union).area; dup=sum(p.area for p in new)-union.area
    if max(overlap,outside,gap,dup)>0.01: raise ValueError(f'Geometry check failed: {overlap}, {outside}, {gap}, {dup}')
    report.update(target_m2=round(target.area,3),existing_m2=round(target.intersection(existing).area,3),added_m2=round(union.area,3),remaining_m2=round(gap,6),overlap_m2=round(overlap,6),applied=args.apply)
    if args.apply:
        for k,p in paths.items():
            backup=p.with_suffix('.json.map29.bak')
            if backup.exists(): raise SystemExit('Backup exists; no files modified')
        for k,p in paths.items():
            p.with_suffix('.json.map29.bak').write_bytes(raw[k])
            tmp=p.with_suffix('.json.tmp'); tmp.write_text(json.dumps(inputs[k],separators=(',',':')),encoding='utf-8'); tmp.replace(p)
    print(json.dumps(report,indent=2))
if __name__=='__main__': main()
