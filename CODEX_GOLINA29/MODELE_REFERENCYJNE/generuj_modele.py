import bpy, math, os, random
from mathutils import Vector
out=os.path.dirname(os.path.abspath(__file__))
random.seed(29)
def reset(): bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
def mat(name,c,rough=.85):
 m=bpy.data.materials.get(name) or bpy.data.materials.new(name);m.diffuse_color=(*c,1);m.use_nodes=True;m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(*c,1);m.node_tree.nodes.get('Principled BSDF').inputs['Roughness'].default_value=rough;return m
cream=mat('tynk_kremowy',(.68,.65,.53)); peach=mat('tynk_rozowy',(.61,.39,.31)); grey=mat('tynk_szary',(.48,.49,.46)); roof=mat('dach_czerwony',(.28,.11,.08)); dark=mat('ramy_ciemne',(.075,.075,.07)); glass=mat('szyba',(.14,.20,.22),.35); white=mat('bialy',(.85,.85,.82)); green=mat('znak_zielony',(.02,.30,.15)); red=mat('czerwony',(.72,.035,.02)); pole=mat('ocynk',(.42,.44,.44),.6); leaves=mat('liscie',(.16,.27,.11)); leaves2=mat('liscie_jasne',(.27,.40,.16)); bark=mat('kora',(.19,.13,.09)); concrete=mat('kostka',(.48,.40,.34))
def box(name,loc,scale,ma):
 bpy.ops.mesh.primitive_cube_add(size=1,location=loc);o=bpy.context.object;o.name=name;o.dimensions=scale;bpy.ops.object.transform_apply(location=False,rotation=False,scale=True);o.data.materials.append(ma);return o
def cyl(name,loc,r,depth,ma,vertices=8):
 bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=depth,location=loc);o=bpy.context.object;o.name=name;o.data.materials.append(ma);return o
def gable(w,d,h,z):
 verts=[(-w/2,-d/2,z),(w/2,-d/2,z),(-w/2,d/2,z),(w/2,d/2,z),(0,-d/2,z+h),(0,d/2,z+h)]
 mesh=bpy.data.meshes.new('Dach');mesh.from_pydata(verts,[],[(0,1,4),(2,5,3),(0,4,5,2),(1,3,5,4)]);mesh.update();ob=bpy.data.objects.new('dach_dwuspadowy',mesh);bpy.context.collection.objects.link(ob);ob.data.materials.append(roof)
def window(x,y,z,w=1.15,h=1.25):
 box('rama',(x,y,z),(w,.10,h),dark);box('szyba',(x,y-.06,z),(w-.15,.025,h-.15),glass);box('slupek',(x,y-.08,z),(.045,.03,h-.1),white)
def house():
 box('dom', (0,0,1.65),(10,7,3.3),grey);gable(10.3,7.3,1.45,3.3)
 for x in [-3.6,-2.1,2.1,3.6]:window(x,-3.53,1.5,1.25,1.25)
 box('drzwi',(0,-3.56,1.02),(.92,.10,2.04),dark)
 for x in [-2.9,2.9]:box('komin',(x,0,4.36),(.48,.55,1.2),grey)
def house2():
 box('dom',(0,0,3.0),(8.4,7,6),cream);gable(8.7,7.3,1.35,6)
 for x in [-2.55,0,2.55]:
  for z in [1.35,4.35]:window(x,-3.53,z,1.15,1.35)
 box('drzwi',(-3.3,-3.58,1),(.85,.12,2),dark); box('balkon',(0,-4,3.55),(2.0,.95,.15),grey)
 for x in [-.95,0,.95]: box('balustrada',(x,-4.42,4.0),(.04,.04,.85),pole)
 box('porecz',(0,-4.42,4.42),(2,.04,.05),pole)
def row():
 box('dom',(0,0,1.6),(11,6.8,3.2),peach);gable(11.25,7,1.1,3.2)
 for x in [-3.5,-1.8,1.0,2.7]: window(x,-3.43,1.35,1.15,1.15)
 box('drzwi',(4.3,-3.46,1),(.9,.08,2),dark)
def streetlamp():
 cyl('slup',(0,0,3.2),.065,6.4,pole,10);box('wysiegnik',(.48,0,6.4),(1,.09,.09),pole);box('oprawa',(.95,0,6.36),(.4,.22,.11),dark)
def hedge():
 cyl('pien',(0,0,.28),.08,.56,bark)
 for x,y,z,s in [(0,0,.95,.45),(.12,0,1.42,.42),(-.13,0,1.92,.34)]:
  bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=1,location=(x,y,z));o=bpy.context.object;o.name='krzew';o.scale=(s,s*.85,.48);o.data.materials.append(leaves if z<1.6 else leaves2)
def tree():
 cyl('pien',(0,0,2),.16,4,bark,9)
 for x,y,z,r in [(0,0,4.9,1.8),(.95,.3,4.2,1.4),(-.85,.3,4.3,1.35),(0,-.8,4.2,1.4)]:
  bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2,radius=r,location=(x,y,z));bpy.context.object.name='korona';bpy.context.object.data.materials.append(leaves if z>4.5 else leaves2)
def sign():
 for x in [-1,1]:cyl('slup',(x,0,1.15),.035,2.3,pole)
 box('obramowanie',(0,0,1.95),(2.6,.06,.65),white);box('tlo',(0,-.04,1.95),(2.47,.03,.53),green);box('dk92',(-.78,-.06,1.95),(.55,.02,.4),red)
 def label(s,loc,size):
  bpy.ops.object.text_add(location=loc,rotation=(math.pi/2,0,0));o=bpy.context.object;o.data.body=s;o.data.align_x='CENTER';o.data.align_y='CENTER';o.data.size=size;o.data.extrude=.001;o.data.materials.append(white);bpy.ops.object.convert(target='MESH')
 label('92',(-.78,-.08,1.95),.32);label('Konin',(.25,-.08,1.95),.39)
def crossing():
 box('wyspa',(0,0,.06),(3.4,2.0,.12),concrete);box('plytki_dotykowe',(0,0,.13),(1.2,.7,.02),cream)
 cyl('slupek',(1.2,0,.45),.09,.9,mat('zolty',(.95,.61,.03)),12)
for name,fn in [('dom_szary',house),('dom_pietrowy',house2),('dom_rozowy',row),('latarnia',streetlamp),('krzew',hedge),('drzewo',tree),('znak_konin_92',sign),('wyspa_przejscia',crossing)]:
 reset();fn();bpy.ops.export_scene.gltf(filepath=os.path.join(out,name+'.glb'),export_format='GLB',export_apply=True);print('MODEL_OK',name)
