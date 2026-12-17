extends SceneTree
const REDUCER = preload("res://experimentos/modelos_leves/reducer.gd")
const GOBLIN = preload("res://npc_goblin_skirmisher.gd")
const WOLF = preload("res://dire_wolf_model.gd")
const DIR := "res://experimentos/modelos_leves/gerados"
func _initialize() -> void:
	call_deferred("_run")

func own_nodes(node: Node, scene_root: Node) -> void:
	for child in node.get_children():
		child.scene_file_path=""
		child.owner=scene_root
		own_nodes(child,scene_root)

func save_model(model: Node3D, path: String) -> bool:
	model.set_script(null)
	own_nodes(model,model)
	var scene := PackedScene.new()
	if scene.pack(model)!=OK:
		return false
	return ResourceSaver.save(scene,path)==OK

func build(kind: String, controller: GDScript, target: int) -> Dictionary:
	var original := controller.new() as Node3D
	var lite := controller.new() as Node3D
	root.add_child(original)
	root.add_child(lite)
	if not bool(original.call("install")) or not bool(lite.call("install")):
		return {"ok":false,"reason":"cannot install original "+kind}
	var before := REDUCER.stats(original)
	print("MODEL ORIGINAL ",kind," ",JSON.stringify(before))
	var result := REDUCER.optimize(lite,0.55,target)
	if not result.ok:
		return result
	var after: Dictionary = result.stats
	print("MODEL LITE ",kind," ",JSON.stringify(after)," removed=",result.removed)
	if before!=REDUCER.stats(original):
		return {"ok":false,"reason":"source mutated"}
	if after.bones>=before.bones or after.triangles>=before.triangles:
		return {"ok":false,"reason":"no actual reduction "+kind,"before":before,"after":after}
	# Check weight sums, palette bounds and required clips on the actual clone.
	for node in REDUCER.meshes(lite):
		var part := node as MeshInstance3D
		if part.mesh==null or part.skin==null:
			continue
		for surface in range(part.mesh.get_surface_count()):
			var a: Array = part.mesh.surface_get_arrays(surface)
			if a[Mesh.ARRAY_BONES]==null or a[Mesh.ARRAY_WEIGHTS]==null:
				continue
			var ids: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var n: int = a[Mesh.ARRAY_VERTEX].size()
			var stride := int(ids.size()/n)
			for v in range(n):
				var sum := 0.0
				for k in range(stride):
					var at := v*stride+k
					sum+=w[at]
					if w[at]>0.0 and (ids[at]<0 or ids[at]>=part.skin.get_bind_count()):
						return {"ok":false,"reason":"bad palette index"}
				if absf(sum-1.0)>0.005:
					return {"ok":false,"reason":"non-normalized weights"}
	var players := lite.find_children("*","AnimationPlayer",true,false)
	if players.is_empty():
		return {"ok":false,"reason":"animations missing"}
	var animator := players[0] as AnimationPlayer
	animator.speed_scale=1.0
	for action in (["A000_Idle","A-02_Walking","A-01_Running","A219_Right_hand_Sword_Slash"] if kind=="goblin" else ["idle","walk","run","bite"]):
		var clip := find_clip(animator,action)
		if clip.is_empty():
			return {"ok":false,"reason":"missing clip "+action}
		animator.play(clip)
		animator.advance(0.15)
		if animator.current_animation_position<0.01:
			return {"ok":false,"reason":"animation did not advance "+action}
		animator.stop()
	for node in original.find_children("*","AnimationPlayer",true,false):
		var player := node as AnimationPlayer
		player.stop()
		player.speed_scale=1.0
	if not save_model(original,DIR+"/"+kind+"_original.scn") or not save_model(lite,DIR+"/"+kind+"_leve.scn"):
		return {"ok":false,"reason":"failed to save test scenes"}
	original.free()
	lite.free()
	return {"ok":true,"before":before,"after":after,"removed":result.removed,"weight_fraction":result.weight_fraction}

func find_clip(player: AnimationPlayer, action: String) -> String:
	for clip in player.get_animation_list():
		if clip.get_file().to_lower().trim_suffix("_loop")==action.to_lower():
			return clip
	return ""

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var report := {}
	for kind in ["goblin","wolf"]:
		var result := build(kind,GOBLIN if kind=="goblin" else WOLF,20 if kind=="goblin" else 25)
		if not result.ok:
			printerr("LIGHT MODELS FAIL ",JSON.stringify(result))
			quit(1)
			return
		report[kind]=result
	var file := FileAccess.open(DIR+"/report.json",FileAccess.WRITE)
	if file==null:
		quit(1)
		return
	file.store_string(JSON.stringify(report,"  "))
	file.close()
	print("LIGHT MODELS OK ",JSON.stringify(report))
	quit(0)

