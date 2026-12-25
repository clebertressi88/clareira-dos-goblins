extends SceneTree
var game:Node3D
var manager:Node3D
func _initialize()->void: run.call_deferred()
func drive(seconds:float)->void:
	for i in range(ceili(seconds*60)):
		await physics_frame
		manager.population_tick=0.0
		manager.advance(1.0/60)
func check(ok:bool,label:String)->bool:
	if not ok: printerr("WOLF TERRAIN FAIL: "+label);quit(1)
	return ok
func run()->void:
	game=load("res://lab.tscn").instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	game.set_physics_process(false)
	manager=game.mob_manager
	for id:int in manager.creatures.keys():manager.remove_creature(id)
	for x in range(1,15):
		for z in range(3,10):
			game.changes[Vector3i(x,17,z)]=3
			game.changes[Vector3i(x,18,z)]=3 if x>=6 and x<=9 else 0
			game.changes[Vector3i(x,19,z)]=0
			game.changes[Vector3i(x,20,z)]=0
	game.ensure_near(Vector3(8,18,6))
	game.build_sector(game.sector_at(Vector3i(8,18,6)))
	await physics_frame
	game.player.position=Vector3(8.5,19.03,6.5)
	var wolf:CharacterBody3D=manager.create_creature("wolf",Vector3(3.5,18.03,6.5))
	await drive(3.0)
	if not check(wolf.position.x>6.2 and wolf.position.y>18.9,"ascend one block: "+str(wolf.position)):return
	game.player.position=Vector3(13.5,18.03,6.5)
	await drive(4.0)
	if not check(wolf.position.x>10.4 and absf(wolf.position.y-18.0)<.15,"descend one block: "+str(wolf.position)):return
	# Spawn second in another sector, then position on the test floor.
	var wolf2:CharacterBody3D=manager.create_creature("wolf",Vector3(17.5,18.03,6.5))
	if not check(wolf2!=null,"second wolf"):return
	wolf.position=Vector3(12.9,18.03,6.5)
	wolf2.position=Vector3(11.0,18.03,6.5)
	wolf.velocity=Vector3.ZERO
	wolf2.velocity=Vector3.ZERO
	game.player.position=Vector3(14.1,18.03,6.5)
	await drive(2.5)
	var gap:=Vector2(wolf.position.x-wolf2.position.x,wolf.position.z-wolf2.position.z).length()
	if not check(gap>=.60 and gap<.90,"wolf collision distance "+str(gap)):return
	var plain_rabbits:=0
	var day_wolves:=0
	var night_wolves:=0
	for salt in range(180):
		if manager.habitat_species(0,salt,false)=="rabbit":plain_rabbits+=1
		if manager.habitat_species(1,salt,false)=="wolf":day_wolves+=1
		if manager.habitat_species(1,salt,true)=="wolf":night_wolves+=1
		if not check(manager.habitat_species(3,salt,false)=="" and manager.habitat_species(3,salt,true)=="","desert remains empty"):return
	if not check(plain_rabbits>150 and day_wolves>0 and night_wolves>day_wolves,"habitat preference + wolves rare day and commoner night"):return
	if not check(manager.habitat_species(1,3,false)=="" and manager.habitat_species(1,4,false)=="rabbit","less forest rabbits"):return
	print("WOLF TERRAIN OK: one block up/down, gap ",gap)
	quit(0)
