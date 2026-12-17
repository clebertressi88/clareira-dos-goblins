extends SceneTree
const SIM := preload("res://mobile_mesh_simplifier.gd")
const BUNDLE := preload("res://mobile_mesh_bundle.gd")
const VARIANTS := preload("res://mobile_mesh_variants.gd")
const FILES := {
	"goblin":"res://modelos/goblin_skirmisher/Character/GoblinSkirmisher.scn",
	"wolf":"res://modelos/dire_wolf/Dire_Wolf_Lite.glb"
}

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var error := DirAccess.make_dir_recursive_absolute("res://modelos/otimizados")
	if error!=OK:
		printerr("MESH BAKE: cannot create output directory")
		quit(1)
		return
	for kind in FILES:
		if not _bake(kind,str(FILES[kind])):
			quit(1)
			return
	print("MOBILE MESH BAKE OK")
	quit(0)

func _bake(kind: String,source: String) -> bool:
	var scene := load(source) as PackedScene
	if scene==null:
		printerr("MESH BAKE: source missing ",source)
		return false
	var actor := scene.instantiate() as Node3D
	if actor==null:
		return false
	var data := BUNDLE.new()
	var cached: Dictionary = {}
	for node in actor.find_children("*","MeshInstance3D",true,false):
		var part := node as MeshInstance3D
		if not part.mesh is ArrayMesh:
			continue
		var original := part.mesh as ArrayMesh
		var id := original.get_instance_id()
		var lite: ArrayMesh
		if cached.has(id):
			lite = cached[id]
		else:
			lite = SIM.simplify(original)
			cached[id] = lite
		data.original_triangles += SIM.triangle_count(original)
		data.original_vertices += SIM.vertex_count(original)
		data.reduced_triangles += SIM.triangle_count(lite)
		data.reduced_vertices += SIM.vertex_count(lite)
		if original!=lite:
			# O jogo restaura os materiais pela instancia original. Nao duplicar
			# texturas licenciadas no recurso derivado da geometria.
			for s in range(lite.get_surface_count()):
				lite.surface_set_material(s,null)
			var key := str(actor.get_path_to(part))
			data.meshes[key] = lite
			data.source_signatures[key] = VARIANTS.signature(original)
	actor.free()
	print("MESH BAKE ",kind,": ",data.original_triangles," -> ",data.reduced_triangles," triangles; ",data.original_vertices," -> ",data.reduced_vertices," vertices; ",data.meshes.size()," meshes")
	if data.meshes.is_empty() or data.original_triangles<=data.reduced_triangles or data.original_vertices<=data.reduced_vertices:
		printerr("MESH BAKE: no genuine mesh reduction for ",kind)
		return false
	var destination := "res://modelos/otimizados/"+kind+"_lite.res"
	return ResourceSaver.save(data,destination,ResourceSaver.FLAG_COMPRESS)==OK
