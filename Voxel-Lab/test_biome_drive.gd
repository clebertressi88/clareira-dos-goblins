extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var game: Node3D=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	if not bool(game.get("world_biomes")) or game.call("active_save_path")!="user://voxel_lab_biomas_save.json":
		printerr("BIOME DRIVE FAIL: launch flag")
		quit(1)
		return
	game.set("world_biomes",false)
	game.set("stone_count",117)
	if not game.call("save_lab"):
		printerr("BIOME DRIVE FAIL: classic test save")
		quit(1)
		return
	var classic:=FileAccess.get_file_as_string("user://voxel_lab_save.json")
	var original: Variant=JSON.parse_string(classic)
	if not original is Dictionary or original.has("world_profile") or original.has("mission_index") or int(original["counts"][2])!=117:
		printerr("BIOME DRIVE FAIL: classical payload changed")
		quit(1)
		return
	game.set("world_biomes",true)
	game.set("stone_count",42)
	game.set("mission_index",2)
	if not game.call("save_lab"):
		printerr("BIOME DRIVE FAIL: separate profile save")
		quit(1)
		return
	var alternate: Variant=JSON.parse_string(FileAccess.get_file_as_string("user://voxel_lab_biomas_save.json"))
	if not alternate is Dictionary or alternate.get("world_profile")!="biomes-v1" or int(alternate.get("mission_index",-1))!=2 or int(alternate["counts"][2])!=42:
		printerr("BIOME DRIVE FAIL: biome payload metadata")
		quit(1)
		return
	if FileAccess.get_file_as_string("user://voxel_lab_save.json")!=classic:
		printerr("BIOME DRIVE FAIL: old world overwritten")
		quit(1)
		return
	game.set("biome_save_compatible",false)
	if game.call("save_lab"):
		printerr("BIOME DRIVE FAIL: incompatible world write prevention")
		quit(1)
		return
	print("BIOME DRIVE OK: startup flag, separate actual save data, classic preserved byte-for-byte, compatibility guard")
	quit(0)

