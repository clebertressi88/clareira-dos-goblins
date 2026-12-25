extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var game: Node3D=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	var player: CharacterBody3D=game.get("player")
	var camera: Camera3D=game.get("camera")
	var edits: Dictionary=game.get("changes")
	var base:=Vector3i(8,20,8)
	for x in range(-2,3):
		for z in range(-2,3):
			edits[base+Vector3i(x,-1,z)]=3
			edits[base+Vector3i(x,0,z)]=0
			edits[base+Vector3i(x,1,z)]=0
	game.call("change_stock",37,1)
	if not game.call("place_block",base,37):
		printerr("BED DRIVE FAIL: placement")
		quit(1)
		return
	var point: Vector3=game.call("bed_safe_position",base)
	player.position=point
	await physics_frame
	camera.look_at(Vector3(base)+Vector3(.5,.42,.5),Vector3.UP)
	await physics_frame
	if not game.call("try_toggle_structure") or game.get("bed_respawn")!=base:
		printerr("BED DRIVE FAIL: right click raycast")
		quit(1)
		return
	if not game.call("save_lab"):
		printerr("BED DRIVE FAIL: save write")
		quit(1)
		return
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string("user://voxel_lab_save.json"))
	if not data is Dictionary or data.get("bed_spawn")!=[8.0,20.0,8.0]:
		printerr("BED DRIVE FAIL: disk checkpoint ",data.get("bed_spawn",[]))
		quit(1)
		return
	print("BED DRIVE OK: camera ray right-click, actual saved checkpoint in isolated path")
	quit(0)


