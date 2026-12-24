extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var game: Node3D=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	var edits:Dictionary=game.get("changes")
	var flooded:Dictionary=game.get("flooded")
	for x in range(-8,9):
		for z in range(-8,9):
			edits[Vector3i(x,20,z)]=3
	flooded[Vector3i(0,21,0)]=true
	flooded[Vector3i(0,22,0)]=true
	var point:Vector3=game.call("safe_spawn")
	var cell:=Vector3i(floori(point.x),floori(point.y),floori(point.z))
	if int(game.call("block_at",cell))!=0 or int(game.call("block_at",cell+Vector3i.UP))!=0:
		printerr("SPAWN AUDIT FAIL: fallback was flooded ",point)
		quit(1)
		return
	# Flood every constructed column in the local search radius; distant bounded probe must find land.
	for x in range(-16,17):
		for z in range(-16,17):
			edits[Vector3i(x,20,z)]=3
			flooded[Vector3i(x,21,z)]=true
			flooded[Vector3i(x,22,z)]=true
	var started:=Time.get_ticks_msec()
	point=game.call("safe_spawn")
	cell=Vector3i(floori(point.x),floori(point.y),floori(point.z))
	var elapsed:=Time.get_ticks_msec()-started
	if maxi(absi(cell.x),absi(cell.z))<=16 or int(game.call("block_at",cell))!=0 or int(game.call("block_at",cell+Vector3i.UP))!=0 or elapsed>2000:
		printerr("SPAWN AUDIT FAIL: fully flooded local area ",point," elapsed ",elapsed)
		quit(1)
		return
	print("SPAWN AUDIT OK: dry fallback and fully flooded 33x33 bounded search (%d ms)" % elapsed)
	quit(0)

