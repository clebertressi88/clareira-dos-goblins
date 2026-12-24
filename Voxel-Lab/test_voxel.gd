extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var scene := load("res://lab.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	await physics_frame
	var chunks: Dictionary = game.get("chunks")
	if chunks.size()!=16:
		printerr("VOXEL FAIL: chunk count")
		quit(1)
		return
	for body in chunks.values():
		if body.get_child_count()!=2:
			printerr("VOXEL FAIL: individual blocks as nodes")
			quit(1)
			return
	var top: int = game.call("height_at",0,0)
	var stone := Vector3i(0,top-5,0)
	if game.call("block_at",stone)!=3 or game.call("dig_block",stone)!=3 or game.call("block_at",stone)!=0 or game.get("stone_count")!=1:
		printerr("VOXEL FAIL: mining")
		quit(1)
		return
	if game.call("dig_block",Vector3i(0,-12,0))!=0:
		printerr("VOXEL FAIL: bedrock")
		quit(1)
		return
	if not is_equal_approx(float(game.call("movement_speed",false)),5.7) or not is_equal_approx(float(game.call("movement_speed",true)),7.5):
		printerr("VOXEL FAIL: walking/running speed")
		quit(1)
		return
	print("VOXEL LAB OK: 16 grouped chunks, layers and mining; walking 5.7, running 7.5")
	quit(0)
