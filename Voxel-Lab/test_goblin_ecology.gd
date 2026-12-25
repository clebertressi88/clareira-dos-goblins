extends SceneTree
var g:Node3D
var manager:Node3D
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:printerr("GOBLIN ECOLOGY FAIL: "+label);quit(1)
	return ok
func drive(seconds:float)->void:
	for i in range(ceili(seconds*60.0)):
		await physics_frame
		g.advance_goblin(1.0/60.0)
func rabbit_drive(seconds:float)->void:
	for i in range(ceili(seconds*60.0)):
		await physics_frame
		manager.population_tick=0.0
		manager.advance(1.0/60.0)
func clear_animals()->void:
	for id:int in manager.creatures.keys():manager.remove_creature(id)
func hides()->int:
	var count:=0
	for id:int in g.drop_kinds.keys():
		if int(g.drop_kinds[id])==g.ITEM_RABBIT_HIDE: count+=1
	return count
func run()->void:
	g=load("res://lab.tscn").instantiate()
	root.add_child(g)
	await process_frame
	await physics_frame
	g.set_physics_process(false)
	manager=g.mob_manager
	clear_animals()
	for x in range(1,15):
		for z in range(2,11):
			g.changes[Vector3i(x,17,z)]=g.STONE
			for y in range(18,22):g.changes[Vector3i(x,y,z)]=g.AIR
	g.ensure_near(Vector3(8,18,6))
	g.build_sector(g.sector_at(Vector3i(8,18,6)))
	await physics_frame
	g.player.position=Vector3(-15.5,18.03,6.5)
	g.swimming=false
	g.health=100
	g.hit_text="sentinela"
	manager.player_hit_timer=.27
	var initial_hides:=hides()
	g.goblin_reset(Vector3(6.5,18.03,6.5))
	var rabbit:CharacterBody3D=manager.create_creature("rabbit",Vector3(10.5,18.03,6.5))
	if not check(rabbit!=null,"spawn prey"):return
	var id:int=int(rabbit.get_meta("creature_id"))
	await drive(2.2)
	if not check(g.goblin_prey_id==id and g.goblin.position.x>8.5,"goblin chases real rabbit when player far: "+str(g.goblin.position)):return
	await drive(3.0)
	if not check(not manager.creatures.has(id) and hides()==initial_hides+1,"two genuine hits, one physical hide"):return
	if not check(not manager.hurt_creature_by_mob(id,20) and hides()==initial_hides+1,"no duplicate death loot"):return
	if not check(g.health==100 and g.hit_text=="sentinela" and is_equal_approx(manager.player_hit_timer,.27),"NPC attacking animal does not touch player health/HUD/cooldown"):return
	# A one-block solid wall between a nearby predator and prey must block
	# damage despite being within the attack distance.
	for z in range(2,11):
		for y in range(18,21):g.changes[Vector3i(7,y,z)]=g.STONE
	g.build_sector(g.sector_at(Vector3i(7,18,6)))
	await physics_frame
	g.goblin_reset(Vector3(6.67,18.03,6.5))
	var wolf:CharacterBody3D=manager.create_creature("wolf",Vector3(8.27,18.03,6.5))
	if not check(wolf!=null,"spawn wolf prey"):return
	id=int(wolf.get_meta("creature_id"))
	g.goblin_update_prey(g.goblin.position.distance_to(g.player.position))
	if not check(g.goblin_prey_id==id and not g.goblin_clear_pursuit_attack(),"solid wall blocks close prey contact"):return
	await drive(.8)
	if not check(int(manager.creatures[id]["hp"])==70,"wall prevents actual damage"):return
	# Player arrives during the hunt: nearby human takes priority and no
	# pending animal hit transfers to the new target.
	g.player.position=g.goblin.position+Vector3(-1.0,0,0)
	g.goblin_attack_pending=true
	g.goblin_attack_flash=.15
	await drive(.1)
	if not check(g.goblin_prey_id==-1 and int(manager.creatures[id]["hp"])==70 and not g.goblin_attack_pending,"player priority cancels pending prey strike"):return
	# A legitimate unblocked wolf is also vulnerable to the NPC strike.
	g.player.position=Vector3(-15.5,18.03,6.5)
	for z in range(2,11):
		for y in range(18,21):g.changes[Vector3i(7,y,z)]=g.AIR
	g.build_sector(g.sector_at(Vector3i(7,18,6)))
	await physics_frame
	g.goblin_reset(Vector3(6.8,18.03,6.5))
	await drive(2.5)
	if not check(int(manager.creatures[id]["hp"])<70,"unblocked wolf takes actual damage"):return
	# Regression: the user's requested rabbit step is one block, not two.
	clear_animals()
	g.goblin_prey_id=-1
	# Clear the genuine goblin body out of the rabbit's jump lane.
	# Since .87 animals correctly collide with other mobs, otherwise
	# the preceding hunt fixture blocks the rabbit before the step.
	g.goblin.position=Vector3(13.5,18.03,9.5)
	for x in range(7,12):
		for z in range(3,10):g.changes[Vector3i(x,18,z)]=g.STONE
	g.build_sector(g.sector_at(Vector3i(7,18,6)))
	await physics_frame
	g.player.position=Vector3(3.4,18.03,6.5)
	var jumper:CharacterBody3D=manager.create_creature("rabbit",Vector3(5.2,18.03,6.5))
	if not check(jumper!=null,"spawn rabbit for step"):return
	var jumped:=false
	for i in range(180):
		await rabbit_drive(1.0/60.0)
		if jumper.position.x>7.10 and jumper.position.y>=18.94:
			jumped=true
			break
	if not check(jumped,"actual one-block rabbit jump "+str(jumper.position)):return
	print("GOBLIN ECOLOGY OK: prey chase/strike, one hide, no player effects, solid wall, player priority, wolf damage and rabbit one-block step")
	quit(0)
