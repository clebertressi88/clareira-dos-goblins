extends SceneTree
var game:Node3D
var max_step:=0.0
func _initialize()->void: run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok: printerr("GOBLIN WATER FAIL: "+why);quit(1)
	return ok
func drive(seconds:float)->void:
	for i in range(ceili(seconds*60.0)):
		await physics_frame
		var old:Vector3=game.goblin.position
		game.advance_goblin(1.0/60.0)
		max_step=maxf(max_step,old.distance_to(game.goblin.position))
func set_wall(x:int,low:bool)->void:
	for z in range(3,8):
		for y in range(15,21):
			game.changes[Vector3i(x,y,z)]=game.STONE if y<=(17 if low else 20) else game.AIR
func run()->void:
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_physics_process(false)
	# Elevated, three-block-deep pool; actual collision mesh rebuilt.
	for x in range(1,12):
		for z in range(2,9):
			game.changes[Vector3i(x,14,z)]=game.STONE
			for y in range(15,21):
				var wall:=x<=2 or x>=10 or z==2 or z==8
				var p:=Vector3i(x,y,z)
				game.changes[p]=game.STONE if wall else game.AIR
				if not wall and y<=17:
					game.flooded[p]=true
					game.water_level[p]=0
	game.rebuild_flooded_index()
	game.ensure_near(Vector3(6,18,5))
	game.build_sector(game.sector_at(Vector3i(6,18,5)))
	await physics_frame
	# A player on a high dry rim: no reachable shore, no hovering above water.
	game.player.position=Vector3(10.5,21.04,5.5)
	game.swimming=false
	game.health=100
	game.goblin_reset(Vector3(5.5,15.20,5.5))
	await drive(3.5)
	var pos:Vector3=game.goblin.position
	var column:Vector2=game.goblin_water_column(pos)
	if not check(is_finite(column.y) and absf(column.y-17.9)<.02,"own deep water column "+str(column)):return
	if not check(absf(pos.y-16.8)<.12 and game.goblin_swimming and game.in_water(pos+Vector3.UP*.65),"float submerged, not matching dry observer "+str(pos)):return
	if not check(game.goblin_model.rotation.x>.10 and absf(game.goblin_arms[0].rotation.z)>.16,"treading pose differs from land walk"):return
	if not check(game.health==100,"no attack through high dry rim"):return
	# A submerged target at a distinct depth: begin a smooth, bounded dive.
	game.player.position=Vector3(7.5,15.06,5.5)
	game.swimming=true
	var previous:float=game.goblin.position.y
	await drive(.2)
	if not check(game.goblin.position.y<previous and game.goblin.position.y>16.4,"smooth dive, no height snap "+str(game.goblin.position)):return
	await drive(3.0)
	if not check(absf(game.goblin.position.y-15.36)<.20 and game.goblin.position.y>=15.0,"independent depth offset and bottom collision "+str(game.goblin.position)):return
	if not check(game.health<100,"real underwater pursuit and attack"):return
	# Remote rows retain authoritative swimming state, no protocol changes.
	if not check(game.lan_mob_rows()[0][5] and game.lan_mob_rows()[0][0]==game.goblin.position,"LAN snapshot carries actual swim pose and position"):return
	# Open the east rim to a genuine low dry landing, swim then climb.
	set_wall(10,true)
	set_wall(11,true)
	game.build_sector(game.sector_at(Vector3i(10,18,5)))
	await physics_frame
	game.player.position=Vector3(11.5,18.04,5.5)
	game.swimming=false
	game.goblin_reset(Vector3(5.5,16.8,5.5))
	await drive(2.0)
	if not check(game.goblin_swimming and game.goblin.position.x<8.8 and game.goblin.position.y<17.25,"while distant from bank stay partly submerged "+str(game.goblin.position)):return
	await drive(5.0)
	if not check(game.goblin.position.x>=10.0 and game.goblin.position.y>=17.97 and game.goblin.is_on_floor() and not game.goblin_swimming,"actual shore exit, then land pose "+str(game.goblin.position)):return
	if not check(max_step<.16,"no teleport during any physics step "+str(max_step)):return
	print("GOBLIN WATER OK: own waterline, smooth dive, underwater strike, dry rim safety, true shore exit; max step=",max_step)
	quit(0)
