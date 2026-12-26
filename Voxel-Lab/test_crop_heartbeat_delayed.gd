extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const SEEDS=[44,58,60]
var errors:=0
var counter:=0
var prefix:String
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if ok:return true
	errors+=1
	printerr("CROP SUPPORT FAIL: "+msg)
	return false
func scene()->Node:
	counter+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="Crops"+str(counter)
	root.add_child(game)
	game.set_physics_process(false)
	return game
func peer(hosting:bool)->Node:
	var game:=scene()
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Crops"):return null
	return session
func close_peer(session:Node)->void:
	session.set_process(false)
	if is_instance_valid(session.discovery):session.discovery.stop_advertising()
	session.multiplayer.multiplayer_peer.close()
	session.game.queue_free()
	await process_frame
func wait_for(predicate:Callable,seconds:=10.0)->bool:
	for i in range(ceili(seconds*10)):
		if predicate.call():return true
		await create_timer(.1).timeout
	return predicate.call()
func solo_count(game:Node,plant:Vector3i,kind:int)->int:
	var n:=0
	for id:int in game.apple_drops:
		var pos:Vector3=game.apple_drops[id]
		if floori(pos.x)==plant.x and floori(pos.z)==plant.z and int(game.drop_kinds[id])==kind:
			n+=int(game.drop_amount(id))
	return n
func lan_count(host:Node,plant:Vector3i,kind:int)->int:
	var n:=0
	for row:Dictionary in host.ground_drops.values():
		var pos:Vector3=row["pos"]
		if floori(pos.x)==plant.x and floori(pos.z)==plant.z and int(row["kind"])==kind:n+=int(row["amount"])
	return n
func verify_yield(seed:int,ripe:bool,seeds:int,food:int,label:String)->void:
	check((seeds==1 or seeds==2) if ripe and seed==58 else seeds==(2 if ripe else 1),label+" seed count "+str(seeds))
	check(food==(1 if ripe else 0),label+" food count "+str(food))
func run()->void:
	prefix="user://crop_support_"+STORE.token()
	var solo:=scene()
	await physics_frame
	var cells:Array[Vector3i]=[]
	for i in range(6):
		var plant:=Vector3i(2+(i%3)*3,16,2+floori(i/3.0)*4)
		var seed:int=SEEDS[i%3]
		var ripe:=i<3
		var soil:=plant+Vector3i.DOWN
		cells.append(plant)
		solo.changes[soil]=75
		solo.changes[soil+Vector3i.DOWN]=3
		solo.changes[plant]=0
		solo.change_stock(seed,1)
		solo.player.position=Vector3(plant)+Vector3(2.5,0,.5)
		check(solo.plant_seed(plant,seed),"solo planting "+str(i))
		if ripe:solo.crop_growth[plant]=40.0
		check(solo.player_dig_block(soil)==75,"solo player digs support "+str(i))
		check(not solo.crop_growth.has(plant) and not solo.crop_kinds.has(plant),"solo crop removed immediately")
		verify_yield(seed,ripe,solo_count(solo,plant,seed),solo_count(solo,plant,int(STORE.CROP_FOOD[seed])),"solo "+str(i))
		var before:=solo_count(solo,plant,seed)
		solo.advance_crops(2.0)
		check(not solo.harvest_crop(plant) and solo_count(solo,plant,seed)==before,"solo no duplicate harvest")
	var sapling:=Vector3i(-3,16,2)
	solo.changes[sapling+Vector3i.DOWN]=2
	solo.changes[sapling]=0
	solo.change_stock(9,1)
	check(solo.plant_sapling(sapling),"solo plant sapling")
	check(solo.player_dig_block(sapling+Vector3i.DOWN)==2,"solo sapling support dug")
	check(not solo.plantings.has(sapling) and solo_count(solo,sapling,9)==1,"solo sapling recovered")
	solo.advance_plantings(2.0)
	check(solo_count(solo,sapling,9)==1,"solo sapling exactly once")
	# Collect a 100% mature carrot after breaking dirt: exactly +2 seeds/+1 food.
	var carrot:=cells[0]
	solo.player.position=Vector3(carrot)+Vector3(.5,0,.5)
	var seed_before:int=solo.stock(44)
	var food_before:int=solo.stock(45)
	for _i in range(20):solo.update_apples(.10)
	check(solo.stock(44)==seed_before+2 and solo.stock(45)==food_before+1,"solo actual carrot inventory +2 seed/+1 food")
	solo.queue_free()
	await process_frame
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"real ENet host and guest"):
		quit(1)
		return
	host.set_process(false)
	var id:int=guest.multiplayer.get_unique_id()
	# Manual crop/drop advancement must not simulate a dead host. Pump the
	# production host process at zero game-time, with real pose/heartbeat RPCs.
	# No automatic crop growth, pickup or save timers advance through this pump.
	var heartbeat_state:Dictionary={"next":Time.get_ticks_msec()}
	var heartbeat:=func():
		if is_instance_valid(host) and is_instance_valid(guest) and guest.ready_for_play and Time.get_ticks_msec()>=int(heartbeat_state["next"]):
			heartbeat_state["next"]=Time.get_ticks_msec()+250
			host.pose_timer=.10
			host._perf__process(0.0)
	process_frame.connect(heartbeat)
	# Proof-only delay: cross the real 12s heartbeat deadline while game time is paused.
	var proof_until:=Time.get_ticks_msec()+13500
	while Time.get_ticks_msec()<proof_until:
		await process_frame
	if not check(guest.ready_for_play and host.participants.has(id),"real heartbeat survives >12s paused crop clock"):
		quit(1)
		return
	print("CROP SUPPORT HEARTBEAT PROOF >12s real-time guest remained connected")
	host.game.player.position=Vector3(-8,15,-8)
	for i in range(6):
		var plant:Vector3i=cells[i]
		var seed:int=SEEDS[i%3]
		var ripe:=i<3
		var soil:=plant+Vector3i.DOWN
		host._apply_block(soil,75,0,0,0)
		host._apply_block(soil+Vector3i.DOWN,3,0,0,0)
		host._commit_block.rpc_id(id,soil+Vector3i.DOWN,3,0,0,0)
		host._commit_block.rpc_id(id,soil,75,0,0,0)
		host._apply_block(plant,0,0,0,0)
		host._commit_block.rpc_id(id,plant,0,0,0,0)
		if not check(host.participants.has(id) and guest.ready_for_play,"LAN guest remains connected during manual crop clock"):
			quit(1)
			return
		check(host._stock_add(id,seed,1),"LAN seed stock")
		host._send_stock(id)
		guest.game.player.position=Vector3(plant)+Vector3(2.5,0,.5)
		await create_timer(.32).timeout
		guest.request_crop(true,plant,seed)
		check(await wait_for(func():return host.game.crop_growth.has(plant) and guest.game.crop_growth.has(plant)),"LAN actual guest planting "+str(i))
		if ripe:host._send_crop(plant,40.0,seed)
		await create_timer(.12).timeout
		guest.request_block(false,soil,75)
		check(await wait_for(func():return host.game.block_at(soil)==0 and guest.game.block_at(soil)==0 and not host.game.crop_growth.has(plant) and not guest.game.crop_growth.has(plant)),"LAN guest digs soil and crop disappears both "+str(i))
		verify_yield(seed,ripe,lan_count(host,plant,seed),lan_count(host,plant,int(STORE.CROP_FOOD[seed])),"LAN "+str(i))
		var before:=lan_count(host,plant,seed)
		host._advance_crops(1.0)
		await create_timer(.12).timeout
		guest.request_crop(false,plant,seed)
		await create_timer(.15).timeout
		check(lan_count(host,plant,seed)==before,"LAN no duplicate from repeated harvest")
	host._apply_block(sapling+Vector3i.DOWN,2,0,0,0)
	host._commit_block.rpc_id(id,sapling+Vector3i.DOWN,2,0,0,0)
	if not check(host.participants.has(id) and guest.ready_for_play,"LAN guest remains connected for sapling"):
		quit(1)
		return
	check(host._stock_add(id,9,1),"LAN sapling stock")
	host._send_stock(id)
	guest.game.player.position=Vector3(sapling)+Vector3(2.5,0,.5)
	await create_timer(.3).timeout
	guest.request_sapling(true,sapling)
	check(await wait_for(func():return host.game.plantings.has(sapling) and guest.game.plantings.has(sapling)),"LAN sapling planted")
	await create_timer(.12).timeout
	guest.request_block(false,sapling+Vector3i.DOWN,2)
	check(await wait_for(func():return not host.game.plantings.has(sapling) and not guest.game.plantings.has(sapling)),"LAN sapling detached")
	host._advance_saplings(1.0)
	check(lan_count(host,sapling,9)==1,"LAN sapling exactly once")
	if not check(host.participants.has(id) and guest.ready_for_play,"LAN guest remains connected for actual pickup"):
		quit(1)
		return
	var seed_start:int=host.inventories[id].get(44,0)
	var food_start:int=host.inventories[id].get(45,0)
	guest.game.player.position=Vector3(cells[0])+Vector3(.5,0,.5)
	await create_timer(.35).timeout
	for _i in range(20):host._advance_ground_drops(.10)
	check(await wait_for(func():return host.inventories[id].get(44,0)==seed_start+2 and host.inventories[id].get(45,0)==food_start+1 and guest.game.stock(44)==seed_start+2 and guest.game.stock(45)==food_start+1),"LAN actual pickup +2 carrot seeds/+1 carrot on host and guest")
	check(host.save_now(),"LAN world saved")
	process_frame.disconnect(heartbeat)
	await close_peer(guest)
	await close_peer(host)
	if errors==0:print("CROP SUPPORT OK: solo + LAN actual planting/digging; mature & immature carrot, wheat, potato; sapling; no duplicate; LAN save")
	quit(0 if errors==0 else 1)
