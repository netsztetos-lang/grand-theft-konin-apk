extends Node

# V27: maska renderu, zachowuje oryginalne collidery.
var root_dir := "res://assets/v27_runtime/"
var selected := {}
var expected_hashes := {}
var installed := {}
var issues := {}

func configure() -> bool:
 var map=JSON.parse_string(FileAccess.get_file_as_string(root_dir+"maski_scalone.json"))
 expected_hashes=JSON.parse_string(FileAccess.get_file_as_string(root_dir+"hash_bazy.json"))
 if not map is Dictionary or not expected_hashes is Dictionary:return false
 for tile in map:
  selected[tile]={}
  for group in map[tile]["groups"]:
   var indices={}
   for index in map[tile]["groups"][group]["triangle_indices"]:indices[int(index)]=true
   selected[tile][group]=indices
 return true

func same_triangle(a:Vector3,b:Vector3,c:Vector3,points:Array,offset:int)->bool:
 var p=[Vector3(points[offset],points[offset+1],points[offset+2]),Vector3(points[offset+3],points[offset+4],points[offset+5]),Vector3(points[offset+6],points[offset+7],points[offset+8])]
 for v in [a,b,c]:
  var dist=10000.0
  for q in p:dist=minf(dist,v.distance_to(q))
  if dist>0.001:return false
 return true

func apply_sector(sector:Node3D,scene:Node3D) -> bool:
 var key=String(sector.name).trim_prefix("R10029_")
 var path="assets/r10029/tiles/"+key+".json"
 if not selected.has(path):return false
 var mesh_node=sector.get_node_or_null("Nawierzchnie") as MeshInstance3D
 if mesh_node==null or mesh_node.mesh==null:return false
 if FileAccess.get_sha256("res://"+path)!=expected_hashes.get(path,""):
  issues[key]="hash bazy";return false
 var groups=JSON.parse_string(FileAccess.get_file_as_string("res://"+path))
 if not groups is Dictionary:issues[key]="brak danych";return false
 var mask:Dictionary=selected[path]
 var original=mesh_node.mesh
 if not original is ArrayMesh:issues[key]="nieobsługiwany mesh";return false
 var rebuilt=ArrayMesh.new()
 var handled={}
 for surface in original.get_surface_count():
  var arrays=original.surface_get_arrays(surface)
  var verts=arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
  var group=""
  if verts.size()>=3:
   for name in mask:
    var data=groups.get(name,[])
    if data.size()>=9 and same_triangle(mesh_node.to_global(verts[0]),mesh_node.to_global(verts[1]),mesh_node.to_global(verts[2]),data,0):group=name;break
  if group=="":
   rebuilt.add_surface_from_arrays(original.surface_get_primitive_type(surface),arrays)
   rebuilt.surface_set_material(rebuilt.get_surface_count()-1,original.surface_get_material(surface))
   continue
  if verts.size()%3!=0 or handled.has(group):issues[key]="układ siatki "+group;return false
  var source:Array=groups[group]
  var indices:Dictionary=mask[group]
  var keep=PackedInt32Array()
  var source_idx=0
  for vi in range(0,verts.size(),3):
   while source_idx*9+8<source.size() and not same_triangle(mesh_node.to_global(verts[vi]),mesh_node.to_global(verts[vi+1]),mesh_node.to_global(verts[vi+2]),source,source_idx*9):source_idx+=1
   if source_idx*9+8>=source.size():issues[key]="niezgodność "+group;return false
   if not indices.has(source_idx):keep.append_array(PackedInt32Array([vi,vi+1,vi+2]))
   source_idx+=1
  handled[group]=true
  if not keep.is_empty():
   arrays[Mesh.ARRAY_INDEX]=keep
   rebuilt.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   rebuilt.surface_set_material(rebuilt.get_surface_count()-1,original.surface_get_material(surface))
 if handled.size()!=mask.size():issues[key]="brak warstwy";return false
 var file=root_dir+"roads/"+key+".glb"
 var visual=_load_glb_scene(file,FileAccess.get_file_as_bytes(file))
 if not visual is Node3D:
  if visual:visual.free()
  issues[key]="scena modelu";return false
 scene.add_child(visual)
 visual.global_position=Vector3(-1190,0,0)
 mesh_node.mesh=rebuilt
 installed[sector.get_instance_id()]={"sector":weakref(sector),"visual":visual,"original":original,"node":weakref(mesh_node),"key":key}
 return true

func restore_all() -> void:
 for entry in installed.values():
  var node=entry["node"].get_ref()
  if is_instance_valid(node):node.mesh=entry["original"]
  if is_instance_valid(entry["visual"]):entry["visual"].queue_free()
 installed.clear()

# Runtime orchestration; applies masks and new visual layers together.
const CORE_KEYS := ["-5_-1", "-6_-1", "-5_0", "-6_0"]
const CORE_MODELS := ["zadaszenie_i_konstrukcja", "mocowania_siedzisk", "ogrodzenia_i_porecze", "stopnie_trybun", "siedziska_biale", "siedziska_niebieskie", "bramki_treningowe_v18", "parking_nawierzchnia", "maszty_v26a"]
const ROOF_PATH := "assets/konin_visuals/models/zadaszenie_i_konstrukcja.glb"
const GUARD := "user://konin_v27_runtime.pending"
const ORIGIN := Vector3(-1190.0,0.0,0.0)
var enabled := true
var configured := false
var core_active := false
var core_nodes: Array = []
var core_signature := ""
var blocked_core := ""
var failed := {}
var last_scene: Node3D
var timer := 0.0
var light_adapter: Node
var light_attempted := false
var status := "oczekiwanie na sektory"

func _ready() -> void:
 process_mode=Node.PROCESS_MODE_PAUSABLE
 configured=configure()
 if FileAccess.file_exists(GUARD):
  enabled=false
  status="tryb awaryjny po przerwanym wczytywaniu V27"
  DirAccess.remove_absolute(GUARD)
 if not configured:
  enabled=false
  status="brak zgodnej mapy V27"

func _start_guard() -> bool:
 var marker=FileAccess.open(GUARD,FileAccess.WRITE)
 if marker==null:return false
 marker.store_string("import V27")
 marker.flush()
 marker.close()
 return true

func _end_guard() -> void:
 DirAccess.remove_absolute(GUARD)

func status_text() -> String:
 return "V27: %s | stadion %s | sektory %d | błędy %d" % [status,"ON" if core_active else "OFF",installed.size(),issues.size()]

func toggle() -> void:
 if not configured:return
 enabled=not enabled
 if not enabled:
  _clear_visuals()
  status="wyłączony przez gracza"
 else:
  blocked_core=""
  failed.clear()
  issues.clear()
  status="ponowna próba"
  timer=0.0

func _set_old_roof(show_roof: bool) -> void:
 var updater=get_parent()
 if updater==null:return
 var nodes=updater.get("visual_nodes")
 if nodes is Dictionary:
  var old=nodes.get(ROOF_PATH)
  if is_instance_valid(old) and old is Node3D:old.visible=show_roof

func _restore_entry(id: int) -> void:
 if not installed.has(id):return
 var entry: Dictionary=installed[id]
 var node=entry["node"].get_ref()
 if is_instance_valid(node):node.mesh=entry["original"]
 var vis=entry["visual"]
 if is_instance_valid(vis):
  vis.visible=false
  vis.queue_free()
 installed.erase(id)

func _restore_core() -> void:
 for id in installed.keys():
  if installed[id].get("key","") in CORE_KEYS:_restore_entry(int(id))
 for n in core_nodes:
  if is_instance_valid(n):
   n.visible=false
   n.queue_free()
 core_nodes.clear()
 core_active=false
 core_signature=""
 _set_old_roof(true)

func _clear_visuals() -> void:
 _restore_core()
 for id in installed.keys():_restore_entry(int(id))
 _deactivate_light()

func _deactivate_light() -> void:
 if is_instance_valid(light_adapter):light_adapter.call("deactivate")
 var match_node=get_parent().get("v27_match")
 if is_instance_valid(match_node) and match_node.has_method("v24_set_shadow_budget"):
  match_node.call("v24_set_shadow_budget",false,0,0.0)
 light_attempted=false

func _try_light(scene: Node3D) -> void:
 if light_attempted:return
 light_attempted=true
 var worlds=scene.find_children("*","WorldEnvironment",true,false)
 var suns=scene.find_children("*","DirectionalLight3D",true,false)
 if worlds.size()!=1 or suns.size()!=1:return
 if not is_instance_valid(light_adapter):
  var sc=load("res://scripts/stadium_lighting_v24.gd")
  if sc==null or not sc.can_instantiate():return
  light_adapter=sc.new()
  add_child(light_adapter)
 if light_adapter.call("activate",worlds[0],suns[0],"light"):
  var match_node=get_parent().get("v27_match")
  if is_instance_valid(match_node) and match_node.has_method("v24_set_shadow_budget"):
   match_node.call("v24_set_shadow_budget",true,4,22.0)

func _import_stadium_model(model_name: String) -> Node3D:
 var path=root_dir+"stadium/"+model_name+".glb"
 return _load_glb_scene(path,FileAccess.get_file_as_bytes(path))

func _activate_core(sectors: Dictionary, scene: Node3D, sig: String) -> bool:
 if not _start_guard():return false
 var imported: Array=[]
 for model_name in CORE_MODELS:
  var model=_import_stadium_model(model_name)
  if model==null:
   issues["stadion"]="import "+model_name
   for n in imported:n.free()
   _end_guard()
   return false
  model.name="V27_"+model_name
  imported.append(model)
 # Original visual mesh is restored if any of the four sectors rejects its mask.
 for key in CORE_KEYS:
  if not apply_sector(sectors[key],scene):
   _restore_core()
   for n in imported:n.free()
   _end_guard()
   return false
 for model in imported:
  scene.add_child(model)
  model.global_position=ORIGIN
  core_nodes.append(model)
 core_signature=sig
 core_active=true
 _set_old_roof(false)
 _end_guard()
 return true

func _process(delta: float) -> void:
 if not enabled or not configured:return
 timer-=delta
 if timer>0.0:return
 timer=0.8
 var scene=get_tree().current_scene as Node3D
 var cam=get_viewport().get_camera_3d()
 if scene==null or cam==null:return
 if scene!=last_scene:
  _clear_visuals()
  last_scene=scene
  blocked_core=""
  failed.clear()
  issues.clear()
 var dist=cam.global_position.distance_to(ORIGIN)
 if dist>650.0:
  if core_active or not installed.is_empty() or light_attempted:_clear_visuals()
  status="poza obszarem V27"
  return
 var root=scene.get_node_or_null("R10029 Drogi fizyczne")
 if root==null:
  status="oczekiwanie na drogi"
  return
 var sectors={}
 for n in root.get_children():
  if n is Node3D and not n.is_queued_for_deletion() and String(n.name).begins_with("R10029_"):
   sectors[String(n.name).trim_prefix("R10029_")]=n
 for id in installed.keys():
  if not installed.has(id):continue
  var sec=installed[id]["sector"].get_ref()
  if not is_instance_valid(sec) or sec.is_queued_for_deletion():
   if installed[id].get("key","") in CORE_KEYS:_restore_core()
   else:_restore_entry(int(id))
 var sig=""
 for key in CORE_KEYS:
  if not sectors.has(key):
   sig=""
   break
  sig+=str(sectors[key].get_instance_id())+":"
 if core_active and sig!=core_signature:_restore_core()
 if sig.is_empty():blocked_core=""
 if not core_active and not sig.is_empty() and sig!=blocked_core and dist<400.0:
  if _activate_core(sectors,scene,sig):status="stadion aktywny"
  else:
   blocked_core=sig
   status="maska stadionu odrzucona; stara geometria zachowana"
 if core_active:
  _set_old_roof(false)
  if dist<220.0:_try_light(scene)
  elif light_attempted:_deactivate_light()
  status="stadion aktywny"
 elif sig.is_empty():status="oczekiwanie na 4 sektory stadionu"
 # One ordinary road sector per tick. No physics data is replaced.
 for key in sectors:
  if key in CORE_KEYS:continue
  var sec: Node3D=sectors[key]
  var id=sec.get_instance_id()
  if installed.has(id) or failed.has(id) or not selected.has("assets/r10029/tiles/"+key+".json"):continue
  if not _start_guard():break
  if not apply_sector(sec,scene):failed[id]=true
  _end_guard()
  break

func _exit_tree() -> void:
 _clear_visuals()


func _load_glb_scene(path: String, data: PackedByteArray) -> Node3D:
 # Read raw GLB bytes in exported APK/PCK; keep embedded textures.
 if not data.is_empty():
  var doc := GLTFDocument.new()
  var state := GLTFState.new()
  if state.has_method("set_handle_binary_image_mode"):
   state.call("set_handle_binary_image_mode", 3)
  elif state.has_method("set_handle_binary_image"):
   state.call("set_handle_binary_image", 3)
  if doc.append_from_buffer(data, path.get_base_dir(), state) == OK:
   var generated := doc.generate_scene(state)
   if generated is Node3D:
    return generated as Node3D
   if generated != null:
    generated.free()
  # Try the file API separately with a fresh state.
  doc = GLTFDocument.new()
  state = GLTFState.new()
  if state.has_method("set_handle_binary_image_mode"):
   state.call("set_handle_binary_image_mode", 3)
  elif state.has_method("set_handle_binary_image"):
   state.call("set_handle_binary_image", 3)
  if doc.append_from_file(path, state, 0, path.get_base_dir()) == OK:
   var generated := doc.generate_scene(state)
   if generated is Node3D:
    return generated as Node3D
   if generated != null:
    generated.free()
 # Imported scene fallback for a future normal Godot export.
 if ResourceLoader.exists(path, "PackedScene"):
  var packed := ResourceLoader.load(path, "PackedScene") as PackedScene
  if packed != null:
   var instance := packed.instantiate()
   if instance is Node3D:
    return instance as Node3D
   if instance != null:
    instance.free()
 return null
