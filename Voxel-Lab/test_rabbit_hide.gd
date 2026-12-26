extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const RABBIT:=Vector3(8.5,18.04,8.5)
const FIGHT:=Vector3(8.5,18.04,9.5)
const HOSTPOS:=Vector3(12.5,18.04,12.5)
var game:Node3D
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if not ok:
		errors+=1;printerr("RABBIT HIDE FAIL: "+label)
	return ok
func until(test:Callable,limit:=25.0)->bool:
	for i in range(ceili(limit*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func rabbit_id()->int:
	for id:int in game.mob_manager.creatures:
		if game.mob_manager.creatures[id]["species"]=="rabbit":return id
	return -1
func ground_hide()->int:
	var amount:=0
	for id:int in game.drop_kinds:
		if game.drop_kinds[id]==66:amount+=game.drop_amount(id)
	return amount
func fixture()->void:
	for x in range(6,15):
		for z in range(6,15):
			game.changes[Vector3i(x,17,z)]=3
	game.ensure_near(FIGHT)
	game.build_sector(game.sector_at(Vector3i(8,18,8)))
func clear_animals()->void:
	for id:int in game.mob_manager.creatures.keys():game.mob_manager.remove_creature(id)
func mark(step:String)->void:
	var f:=FileAccess.open("res://.godot/hide-"+game.lan.world_id+"-"+step,FileAccess.WRITE);f.store_string(step);f.close()
func seen(step:String)->bool:return FileAccess.file_exists("res://.godot/hide-"+game.lan.world_id+"-"+step)
func run()->void:
	game=load("res://lab.tscn").instantiate();root.add_child(game);await process_frame;await physics_frame
	game.set_physics_process(false)
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		fixture();game.player.position=FIGHT
		clear_animals()
		game.slot_items[0]=0;game.slot_amounts[0]=0;game.selected=1
		check(game.rabbit_hide_mesh!=null and game.rabbit_hide_mesh.get_aabb().size.x>.3,"recognizable nonempty hide mesh")
		for i in range(3):
			var rabbit:Node3D=game.mob_manager.create_creature("rabbit",RABBIT)
			if not check(rabbit!=null,"rabbit spawn"):quit(1);return
			game.mob_manager.player_hit_timer=0
			check(game.player_attack_creature(rabbit) and ground_hide()==0,"nonlethal no drop")
			game.mob_manager.player_hit_timer=0
			check(game.player_attack_creature(rabbit),"lethal hit")
			check(ground_hide()==1 and game.stock(66)==i,"exact one hide on ground")
			check(not game.mob_manager.hurt_creature(rabbit,100,true) and ground_hide()==1,"repeated defeat no second drop")
			game.update_apples(.75)
			check(game.stock(66)==i+1 and ground_hide()==0,"physical collection")
			await process_frame
		game.change_stock(10,3)
		game.set_inventory(true,true)
		game.craft_cells.assign([66,66,66,10,10,10,0,0,0])
		check(game.craft_grid_result()==Vector2i(77,1),"leather bed preview")
		check(game.craft_recipe(77) and game.stock(66)==0 and game.stock(77)==1,"bed consumes three skins")
		game.change_stock(66,1);game.assign_slot(1,66);game.set_inventory(false)
		check(game.save_lab(),"solo save")
		game.change_stock(66,-1);game.load_lab(true)
		check(game.stock(66)==1 and game.slot_items[0]==66,"solo hide and hotbar persisted")
		var saved:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(game.SAVE_PATH))
		var validator=preload("res://solo_store.gd")
		check(validator.valid_data(saved,false),"valid persisted hide count")
		var malformed:=saved.duplicate(true);malformed["rabbit_hide_count"]="invalid"
		check(not validator.valid_data(malformed,false),"malformed hide count rejected")
		malformed.erase("rabbit_hide_count")
		check(validator.valid_data(malformed,false),"legacy omitted hide count accepted")
		print("RABBIT HIDE SOLO errors=",errors);quit(0 if errors==0 else 1);return
	var lan:Node=game.lan
	var host:=args[0]=="--lan-host"
	var resume:bool="resume" in args
	if host:
		lan.set_physics_process(false)
		if not resume:fixture();clear_animals();game.player.position=HOSTPOS;game.ensure_near(HOSTPOS)
		if not check(await until(func():return lan.ready_for_play and lan.participants.size()==2),"actual peer ready"):quit(1);return
		var id:int=lan.participants.keys().filter(func(x):return x!=1)[0]
		if resume:
			check(int(lan.inventories[id].get(77,0))==1 and int(lan.inventories[id].get(66,0))==1,"reopened guest bed and hide")
			check(lan.ground_drops.values().any(func(row):return int(row["kind"])==66),"uncollected hide restored")
			await create_timer(2).timeout
			print("RABBIT HIDE RESTART HOST errors=",errors);quit(0 if errors==0 else 1);return
		lan._stock_add(id,10,3);lan._send_stock(id)
		for i in range(4):
			var body:Node3D=game.mob_manager.create_creature("rabbit",RABBIT)
			if not check(body!=null,"host rabbit ready"):quit(1);return
			mark("rabbit"+str(i))
			if not check(await until(func():return seen("collected"+str(i)) and int(lan.inventories[id].get(66,0))==(i+1 if i<3 else 1)),"guest collects one per kill"):quit(1);return
			check(not game.mob_manager.creatures.has(int(body.get_meta("creature_id",-1))) if is_instance_valid(body) else true,"authority creature removed")
			if i==2:
				mark("craft")
				check(await until(func():return int(lan.inventories[id].get(77,0))==1 and int(lan.inventories[id].get(66,0))==0),"actual guest craft consumes hide")
		# Separate physical uncollected hide and an intact guest item survive restart.
		check(lan.spawn_rabbit_hide(Vector3i(80,18,80)),"host uncollected hide")
		check(lan.save_now(),"authority save")
		mark("done");await create_timer(.8).timeout
	else:
		check(await until(func():return lan.ready_for_play),"guest ready")
		if resume:
			check(game.stock(77)==1 and game.stock(66)==1,"guest restored stock")
			print("RABBIT HIDE RESTART GUEST errors=",errors);quit(0 if errors==0 else 1);return
		game.player.position=FIGHT;game.ensure_near(FIGHT);await create_timer(.4).timeout
		for i in range(4):
			if not check(await until(func():return seen("rabbit"+str(i)) and rabbit_id()>0),"remote rabbit visible"):quit(1);return
			var target:=rabbit_id()
			lan.request_mob_attack(target)
			await create_timer(.55).timeout
			lan.request_mob_attack(target)
			var expected:=i+1 if i<3 else 1
			if not check(await until(func():return rabbit_id()==-1 and game.stock(66)==expected),"actual guest kill + pickup"):quit(1);return
			lan.request_mob_attack(target);await create_timer(.55).timeout
			check(game.stock(66)==expected,"repeat RPC no duplicate")
			mark("collected"+str(i))
			if i==2:
				check(await until(func():return seen("craft")),"craft stage")
				lan.request_craft([66,66,66,10,10,10,0,0,0],1)
				check(await until(func():return game.stock(77)==1 and game.stock(66)==0),"guest crafted bed")
		check(await until(func():return seen("done")),"host saved")
	print("RABBIT HIDE LAN ",("HOST" if host else "GUEST")," errors=",errors);quit(0 if errors==0 else 1)
