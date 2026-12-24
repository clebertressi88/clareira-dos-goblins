extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var game: Node3D=(load("res://lab.tscn") as PackedScene).instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await physics_frame
	var player: CharacterBody3D=game.get("player")
	var manager: Node3D=game.get("mob_manager")
	var base:=Vector3.INF
	for z in range(-12,12):
		for x in range(-12,12):
			var h: int=game.call("height_at",x,z)
			var acceptable:=true
			for i in range(5):
				var p:=Vector3i(x+i,h+1,z)
				if game.call("block_at",p)!=0 or game.call("block_at",p+Vector3i.DOWN)!=1 or game.call("height_at",x+i,z)!=h:
					acceptable=false
					break
			if acceptable:
				base=Vector3(x+.5,h+1.04,z+.5)
				break
		if base.is_finite(): break
	if not base.is_finite():
		printerr("CREATURE DRIVE FAIL: no flat terrain")
		quit(1)
		return
	player.position=base
	game.set("health",100)
	var wolf: CharacterBody3D=manager.call("create_creature","wolf",base+Vector3(1.2,0,0))
	await physics_frame
	manager.call("advance",.016)
	if int(game.get("health"))!=92:
		printerr("CREATURE DRIVE FAIL: wolf actual nearby attack hit ",game.get("health"))
		quit(1)
		return
	manager.call("advance",.016)
	if int(game.get("health"))!=92:
		printerr("CREATURE DRIVE FAIL: wolf attack cooldown")
		quit(1)
		return
	for id: int in manager.get("creatures").keys(): manager.call("remove_creature",id)
	await physics_frame
	var rabbit: CharacterBody3D=manager.call("create_creature","rabbit",base+Vector3(2.5,0,0))
	await physics_frame
	manager.call("advance",.016)
	if rabbit.velocity.x<=0.0 or int(game.get("health"))!=92:
		printerr("CREATURE DRIVE FAIL: fleeing rabbit or passive attack ",rabbit.velocity)
		quit(1)
		return
	player.position=Vector3(1000,20,1000)
	await physics_frame
	manager.call("advance",.016)
	if not manager.get("creatures").is_empty():
		printerr("CREATURE DRIVE FAIL: distant despawn")
		quit(1)
		return
	print("CREATURE DRIVE OK: wolf near attack & cooldown; rabbit flees; distant despawn")
	quit(0)

