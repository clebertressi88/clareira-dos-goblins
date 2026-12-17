extends SceneTree
const GOBLIN := preload("res://npc_goblin_skirmisher.gd")
const WOLF := preload("res://dire_wolf_model.gd")
const MESHES := preload("res://mobile_mesh_variants.gd")

func _initialize() -> void:
	call_deferred("_test")

func _test() -> void:
	var goblin := GOBLIN.new()
	root.add_child(goblin)
	if not goblin.install() or not _check(goblin,"goblin"):
		quit(1)
		return
	goblin.set_equipment(true,true)
	goblin.play_action("attack")
	if not goblin.set_optimized_meshes(false) or not goblin.set_optimized_meshes(true):
		quit(1)
		return
	var wolf := WOLF.new()
	root.add_child(wolf)
	if not wolf.install() or not _check(wolf,"wolf"):
		quit(1)
		return
	wolf.bite()
	print("MOBILE MESH VARIANTS OK")
	goblin.queue_free()
	wolf.queue_free()
	quit(0)

func _check(actor: Node3D,kind: String) -> bool:
	var bones := actor.find_children("*","Skeleton3D",true,false)
	if bones.is_empty():
		return false
	var skeleton := bones[0] as Skeleton3D
	var count := skeleton.get_bone_count()
	var data := MESHES.get_bundle(kind)
	if data==null or not actor.call("set_optimized_meshes",true):
		printerr("MESH VARIANT: failed to enable ",kind)
		return false
	var changed := 0
	for node in actor.find_children("*","MeshInstance3D",true,false):
		var p := node as MeshInstance3D
		if p.has_meta("original_mobile_mesh"):
			changed += 1
			var original: Mesh = p.get_meta("original_mobile_mesh")
			if original==p.mesh or original.get_blend_shape_count()!=p.mesh.get_blend_shape_count():
				return false
	if count!=skeleton.get_bone_count() or changed!=data.meshes.size():
		printerr("MESH VARIANT: rig or mesh count mismatch ",kind)
		return false
	if not actor.call("set_optimized_meshes",false):
		return false
	for node in actor.find_children("*","MeshInstance3D",true,false):
		if node.has_meta("original_mobile_mesh"):
			return false
	return actor.call("set_optimized_meshes",true)
