extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const RULES=preload("res://grass_tufts.gd")
var counter:=0
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if ok:return true
	errors+=1
	printerr("GRASS TUFT FAIL: "+msg)
	return false
func scene()->Node:
	counter+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="TuftWorld"+str(counter)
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
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Tufts"):return null
	return session
func close_peer(session:Node)->void:
	session.set_process(false)
	if is_instance_valid(session.discovery):session.discovery.stop_advertising()
	session.multiplayer.multiplayer_peer.close()
	session.game.queue_free()
	await process_frame
func wait_for(predicate:Callable,seconds:=10.0)->bool:
	for _i in range(ceili(seconds*10)):
		if predicate.call():return true
		await create_timer(.1).timeout
	return predicate.call()
func find_tufts(game:Node)->Array[Vector3i]:
	var cells:Array[Vector3i]=[]
	for key:Vector2i in game.chunks:
		cells.append_array(game.grass_tuft_cells(key))
	return cells
func seed_kinds(game:Node)->int:
	var total:=0
	for kind:int in [44,58,60]:total+=int(game.stock(kind))
	return total
func seed_drops(game:Node)->int:
	var total:=0
	for id:int in game.apple_drops:
		if int(game.drop_kinds[id]) in [44,58,60]:total+=game.drop_amount(id)
	return total
func verify_rules()->void:
	var counts:Dictionary={0:0,44:0,58:0,60:0}
	for i in range(1,801):
		counts[RULES.seed_for_roll(i)]+=1
	check(counts=={0:760,44:1,58:38,60:1},"exact 5% total and conditional 95/2.5/2.5")
	seed(57321)
	var sample:Dictionary={0:0,44:0,58:0,60:0}
	for _i in range(200000):sample[RULES.roll_seed()]+=1
	check(absf(float(sample[0])/200000.0-.95)<.002 and absf(float(sample[58])/200000.0-.0475)<.002 and absf(float(sample[44])/200000.0-.00125)<.0004 and absf(float(sample[60])/200000.0-.00125)<.0004,"200k seeded RNG sample "+str(sample))
	var candidate_count:=0
	var different:=0
	for x in range(-80,80):
		for z in range(-80,80):
			if RULES.candidate(x,z,1234,5):candidate_count+=1
			if RULES.candidate(x,z,1234,5)!=RULES.candidate(x,z,3456,5):different+=1
	check(candidate_count>1500 and candidate_count<2600 and different>1000,"sparse deterministic seed-dependent density "+str(candidate_count))
func seed_for_wheat()->int:
	for fixed in range(10000):
		seed(fixed)
		if RULES.roll_seed()==58:return fixed
	return -1

func ray_hit(game:Node,cell:Vector3i)->Dictionary:
	var point:=Vector3(cell)+Vector3(.5,.2,.5)
	var query:=PhysicsRayQueryParameters3D.create(point+Vector3(-1.5,0,.1),point+Vector3(1.5,0,.1),4)
	return game.get_world_3d().direct_space_state.intersect_ray(query)
func run()->void:
	verify_rules()
	prefix="user://tufts_"+STORE.token()
	var solo:=scene()
	await physics_frame
	var cells:=find_tufts(solo)
	if not check(cells.size()>10,"legacy map has new tufts"):quit(1);return
	var cell:=cells[0]
	var key:Vector2i=solo.sector_at(cell)
	var again:Array[Vector3i]=solo.grass_tuft_cells(key)
	check(again==solo.grass_tuft_cells(key),"sector deterministic")
	var body:StaticBody3D=solo.chunks[key].get_node("GrassTufts")
	check(body.collision_layer==4 and body.collision_mask==0 and body.get_child_count()==2,"batched visual and selection-only body")
	var hit:=ray_hit(solo,cell)
	check(not hit.is_empty() and hit.collider.has_meta("grass_tuft_sector") and solo.grass_tuft_hit_cell(hit)==cell,"real selectable ray")
	var before:=seed_drops(solo)
	var positive_seed:=seed_for_wheat()
	check(positive_seed>=0,"deterministic positive test fixture")
	seed(positive_seed)
	check(solo.break_grass_tuft(cell),"solo break tuft")
	check(not solo.grass_tuft_available(cell) and solo.block_at(cell+Vector3i.DOWN)==1 and solo.block_at(cell)==0,"base grass stays intact")
	check(seed_drops(solo)-before==1 and not solo.break_grass_tuft(cell),"one actual seed drop and no retry")
	var other:=cells[1]
	before=seed_drops(solo)
	var stock_before:=seed_kinds(solo)
	check(solo.player_dig_block(other+Vector3i.DOWN)==1,"mine supporting grass block")
	check(seed_drops(solo)==before and seed_kinds(solo)==stock_before and not solo.grass_tuft_available(other),"no seeds from grass block mining")
	var occupied:=cells[2]
	solo.changes[occupied]=3
	solo.rebuild_around(occupied)
	check(not solo.grass_tuft_available(occupied),"no tuft through building")
	check(solo.save_lab(),"save tuft removal")
	solo.load_lab(true)
	check(solo.removed_grass_tufts.has(cell) and not solo.grass_tuft_available(cell),"removed tuft restored on load")
	var data:Dictionary=preload("res://solo_store.gd").recover(solo.active_save_path(),false).get("data",{})
	check(data.get("removed_grass_tufts",[]).size()==1,"only actual cut recorded")
	data.erase("removed_grass_tufts")
	check(preload("res://solo_store.gd").valid_data(data,false),"legacy no field remains accepted")
	solo.queue_free()
	await process_frame
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"real ENet ready"):quit(1);return
	host.set_process(false)
	var picks:=find_tufts(host.game)
	if not check(picks.size()>2,"host tufts available"):quit(1);return
	cell=picks[0]
	var id:int=guest.multiplayer.get_unique_id()
	check(guest.game.grass_tuft_available(cell),"same tuft guest")
	guest.game.player.position=Vector3(cell)+Vector3(1.8,0,.5)
	await create_timer(.35).timeout
	var total:int=host.ground_item_total
	guest.request_grass_tuft(cell)
	check(await wait_for(func():return host.game.removed_grass_tufts.has(cell) and guest.game.removed_grass_tufts.has(cell)),"guest request authoritative and replicated")
	check(host.game.block_at(cell+Vector3i.DOWN)==1 and guest.game.block_at(cell+Vector3i.DOWN)==1,"soil intact on both peers")
	check(host.ground_item_total-total in [0,1],"one possible seed only")
	total=host.ground_item_total
	await create_timer(.1).timeout
	guest.request_grass_tuft(cell)
	await create_timer(.2).timeout
	check(host.ground_item_total==total,"repeat request cannot reroll")
	var support_cell:=picks[1]
	guest.game.player.position=Vector3(support_cell)+Vector3(1.8,0,.5)
	await create_timer(.35).timeout
	var seeds_before:=0
	for r:Dictionary in host.ground_drops.values():
		if int(r["kind"]) in [44,58,60]:seeds_before+=int(r["amount"])
	guest.request_block(false,support_cell+Vector3i.DOWN,1)
	check(await wait_for(func():return host.game.block_at(support_cell+Vector3i.DOWN)==0 and guest.game.block_at(support_cell+Vector3i.DOWN)==0),"LAN guest mined supporting grass")
	var seeds_after:=0
	for r:Dictionary in host.ground_drops.values():
		if int(r["kind"]) in [44,58,60]:seeds_after+=int(r["amount"])
	check(seeds_after==seeds_before and not host.game.grass_tuft_available(support_cell) and not guest.game.grass_tuft_available(support_cell),"LAN soil mining never rolls seed")
	check(host.save_now(),"LAN save")
	var saved:Dictionary=STORE.load_recovery(prefix+"_host.json").get("data",{})
	check(saved.get("removed_grass_tufts",[]).size()==1,"LAN saved removal")
	await close_peer(guest)
	await close_peer(host)
	await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"reconnect"):quit(1);return
	check(host.game.removed_grass_tufts.has(cell) and guest.game.removed_grass_tufts.has(cell) and not guest.game.grass_tuft_available(cell),"LAN reload and guest snapshot")
	await close_peer(guest)
	await close_peer(host)
	if errors==0:print("GRASS TUFTS OK: exact distribution, deterministic density, real ray, solo/LAN cut and persistent save")
	quit(0 if errors==0 else 1)
