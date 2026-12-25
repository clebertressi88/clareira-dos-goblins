extends SceneTree
const ANIMALS=preload("res://creatures.gd")
var game:Node3D
var errors:=0
const RABBIT:=Vector3(8.5,23.0,8.5)
const WOLF:=Vector3(19.5,23.0,8.5)
const GOBLIN:=Vector3(11.5,23.0,8.5)
func _initialize()->void: run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1;printerr("CORPSE FALL FAIL: "+label)
	return ok
func until(test:Callable,limit:=12.0)->bool:
	for i in range(ceili(limit*20)):
		if test.call():return true
		await create_timer(.05).timeout
	return test.call()
func floor_fixture()->void:
	for cell:Vector3 in [RABBIT,WOLF,GOBLIN]:
		var c:=Vector3i(floori(cell.x),17,floori(cell.z))
		for dx in range(-2,3):
			for dz in range(-2,3):
				game.changes[c+Vector3i(dx,0,dz)]=game.STONE
				for y in range(1,8):game.changes[c+Vector3i(dx,y,dz)]=game.AIR
		game.ensure_near(cell)
		game.build_sector(game.sector_at(c))
	game.player.position=Vector3(10.5,18.1,10.5)
	await physics_frame;await physics_frame
func hides()->int:
	var total:=0
	for id:int in game.drop_kinds:
		if game.drop_kinds[id]==game.ITEM_RABBIT_HIDE:total+=game.drop_amount(id)
	return total
func kill_fixture()->Array:
	var manager:Node=game.mob_manager
	for id:int in manager.creatures.keys():manager.remove_creature(id)
	manager.population_tick=-100.0
	var rabbit:CharacterBody3D=manager.create_creature("rabbit",RABBIT)
	var wolf:CharacterBody3D=manager.create_creature("wolf",WOLF)
	var rid:int=rabbit.get_meta("creature_id")
	var wid:int=wolf.get_meta("creature_id")
	rabbit.velocity=Vector3(0,5,0);wolf.velocity=Vector3(0,5,0)
	check(manager.hurt_creature(rabbit,30,true),"rabbit dies once")
	check(not manager.hurt_creature(rabbit,30,true),"corpse no extra hit")
	check(manager.hurt_creature(wolf,70,true),"wolf dies once")
	check(manager.creatures.is_empty() and manager.corpses.size()==2,"AI/occupancy removed while two visuals remain")
	check(not manager.occupies(Vector3i(8,23,8)) and rabbit.collision_layer==0 and wolf.collision_layer==0,"no corpse collision harm")
	check(manager.respawn_at.size()==2 and is_equal_approx(float(manager.respawn_at[manager.mob_sector(RABBIT)])-manager.clock,30.0),"same 30-second spawn cooldown")
	game.goblin_reset(GOBLIN)
	game.goblin.velocity.y=5.0
	check(game.damage_goblin(100),"goblin dies once")
	check(not game.damage_goblin(100) and game.goblin.collision_layer==0,"goblin corpse no extra attack")
	return [rid,wid]
func fallen_bodies()->bool:
	var manager:Node=game.mob_manager
	if manager.corpses.size()!=2:return false
	for entry:Dictionary in manager.corpses.values():
		var body:CharacterBody3D=entry["body"]
		if body.position.y<17.98 or body.position.y>18.10 or absf(entry["model"].rotation.z-PI*.5)>.02:return false
		if body.collision_layer!=0:return false
	if game.goblin.position.y<17.98 or game.goblin.position.y>18.10 or absf(game.goblin_model.rotation.x+PI*.5)>.03:return false
	return game.goblin.collision_layer==0
func run()->void:
	game=load("res://lab.tscn").instantiate();root.add_child(game);await process_frame;await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	if solo:
		await floor_fixture()
		var before:=hides()
		game.day_clock=100.0 # explicit daylight; balance now sets a 180s death cooldown
		kill_fixture()
		check(hides()==before+1,"exactly one rabbit hide, wolf no added loot")
		var manager:Node=game.mob_manager
		for i in range(96):
			await physics_frame
			manager.advance(1.0/60.0)
			game.advance_goblin(1.0/60.0)
		check(fallen_bodies(),"authored victims land at terrain floor, lying flat")
		check(game.goblin_death_cooldown==180.0 and absf(game.goblin_respawn_timer-(180.0-1.6))<.05,"daylight cooldown preserved during corpse fall")
		for i in range(108):
			await physics_frame
			manager.advance(1.0/60.0)
			game.advance_goblin(1.0/60.0)
		check(manager.corpses.is_empty() and not game.goblin.visible,"3s visual despawn")
		print("CORPSE FALL SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	if not check(await until(func():return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1))),"real ENet peers"):quit(1);return
	if host:
		await floor_fixture()
		kill_fixture()
	else:
		game.player.position=Vector3(10.5,18.1,10.5)
	check(await until(func():return game.mob_manager.corpses.size()==2 and game.goblin_health==0,5),"LAN corpse snapshots arrive")
	check(await until(fallen_bodies,2.6),"LAN host positions land; replica stays noncolliding and flat")
	if not host:
		for entry:Dictionary in game.mob_manager.corpses.values():check(entry["body"].collision_mask==0,"guest corpse no physics authority")
	check(await until(func():return game.mob_manager.corpses.is_empty() and not game.goblin.visible,5),"visual despawn replicated")
	await create_timer(.5).timeout
	print("CORPSE FALL LAN ",("host" if host else "guest")," errors=",errors);quit(0 if errors==0 else 1)
