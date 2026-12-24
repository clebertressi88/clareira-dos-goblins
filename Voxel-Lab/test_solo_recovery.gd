extends SceneTree
const SCENE=preload("res://lab.tscn")
const STORE=preload("res://solo_store.gd")
const CLASSIC="user://voxel_lab_save.json"
const BIOMES="user://voxel_lab_biomas_save.json"
func _initialize() -> void:
	call_deferred("_run")
func fail(msg: String) -> void:
	printerr("RECOVERY AUDIT FAIL: "+msg)
	quit(1)
func raw_write(path: String,text: String) -> void:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(text)
	f.close()

func _run() -> void:
	if FileAccess.file_exists(CLASSIC) or FileAccess.file_exists(BIOMES):
		fail("requires isolated empty profile")
		return
	var basic:Dictionary={"edits":[],"counts":[7,8,9]}
	# Simulate missing primary after a crash with only validated unique staging snapshot.
	raw_write(CLASSIC+".tmp-123-456",JSON.stringify(basic))
	var recovery:=STORE.recover(CLASSIC,false)
	if not recovery.get("ok",false) or recovery.get("source","")!=CLASSIC+".tmp-123-456":
		fail("orphan staging snapshot "+str(recovery))
		return
	if not STORE.write_atomic(CLASSIC,basic,false) or FileAccess.file_exists(CLASSIC+".tmp-123-456"):
		fail("orphan staging promoted or cleanup")
		return
	var classic:=FileAccess.get_file_as_string(CLASSIC)
	var game: Node3D=SCENE.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	if not bool(game.get("world_biomes")):
		fail("biome startup")
		return
	game.set("mission_index",2)
	game.set("stone_count",42)
	game.set("health",65)
	game.set("hunger",55.0)
	game.set("oxygen",87.0)
	game.get("changes")[Vector3i(20,20,20)]=3
	if not game.call("save_lab"):
		fail("biome actual save")
		return
	game.queue_free()
	await process_frame
	game=SCENE.instantiate()
	game.set("world_biomes",true)
	game.call("load_lab",true)
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	if not bool(game.get("world_biomes")) or int(game.get("mission_index"))!=2 or int(game.get("stone_count"))!=42 or int(game.get("health"))!=65 or int(game.call("block_at",Vector3i(20,20,20)))!=3:
		fail("biome actual reload")
		return
	if FileAccess.get_file_as_string(CLASSIC)!=classic:
		fail("biomes changed classic")
		return
	raw_write("user://audit_corrupt.json","invalid")
	if STORE.write_atomic("user://audit_corrupt.json",basic,false) or FileAccess.get_file_as_string("user://audit_corrupt.json")!="invalid":
		fail("invalid classic cannot be overwritten")
		return
	# Cross-profile payload is never used as a classic save.
	var biome: Dictionary=STORE.read_valid(BIOMES,true)
	raw_write("user://audit_cross.json",JSON.stringify(biome))
	if STORE.recover("user://audit_cross.json",false).get("ok",true):
		fail("cross-profile recovery rejected")
		return
	print("SOLO RECOVERY DRIVE OK: interrupted staging, actual biome reload, classic byte-preserved and incompatible profiles blocked")
	quit(0)

