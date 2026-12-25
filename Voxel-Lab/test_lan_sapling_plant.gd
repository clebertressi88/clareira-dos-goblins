extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix: String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,msg: String) -> bool:
	if ok: return true
	printerr("CANOPY LOOT FAIL: "+msg)
	quit(1)
	return false
func peer(hosting:bool) -> Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="LootWorld"+str(count)
	root.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Loot"): return null
	return session
func close_peer(session:Node) -> void:
	session.set_process(false)
	if is_instance_valid(session.discovery): session.discovery.stop_advertising()
	session.multiplayer.multiplayer_peer.close()
	session.game.queue_free()
	await process_frame
func wait_ready(session:Node) -> bool:
	for i in range(100):
		if session.ready_for_play: return true
		await create_timer(.1).timeout
	return false
func count_kind(manager:Node,kind:int) -> int:
	var result:=0
	for r:Dictionary in manager.ground_drops.values():
		if int(r["kind"])==kind: result+=int(r["amount"])
	return result
func wait_for(predicate:Callable,seconds:=10.0)->bool:
	for i in range(ceili(seconds*10)):
		if predicate.call(): return true
		await create_timer(.1).timeout
	return predicate.call()
func run()->void:
	prefix="user://lan_plant_sapling_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"real ENet peers ready"): return
	var id:int=guest.multiplayer.get_unique_id()
	var cell:=Vector3i(2,15,2)
	var invalid:=Vector3i(7,15,2)
	var origin:=Vector2i(cell.x,cell.z)
	host._apply_block(cell+Vector3i.DOWN,2,0,0,0)
	host._commit_block.rpc_id(id,cell+Vector3i.DOWN,2,0,0,0)
	if not check(host._stock_add(id,9,3),"guest fixture three seeds"): return
	host._send_stock(id)
	guest.game.player.position=Vector3(cell)+Vector3(2.5,0,.5)
	await create_timer(.4).timeout
	guest.request_sapling(true,invalid)
	await create_timer(.25).timeout
	if not check(not host.game.plantings.has(invalid) and guest.game.stock(9)==3,"soil validation preserves stock"): return
	guest.request_sapling(true,cell)
	if not check(await wait_for(func(): return host.game.plantings.has(cell) and guest.game.plantings.has(cell) and guest.game.stock(9)==2),"one seed consumed, planted state replicated"): return
	if not check(guest.game.sapling_nodes.has(cell) and host.game.sapling_nodes.has(cell),"real sprout mesh both peers"): return
	guest.request_sapling(true,cell)
	await create_timer(.25).timeout
	if not check(guest.game.stock(9)==2,"duplicate plant rejected"): return
	host._advance_saplings(5.0)
	var remaining:float=host.game.plantings[cell]
	if not check(remaining>0.0 and remaining<=20.0 and host.save_now(),"partial timer saved"): return
	var saved:Dictionary=STORE.load_recovery(prefix+"_host.json").get("data",{})
	if not check(saved["plantings"].size()==1 and is_equal_approx(float(saved["plantings"][0][3]),remaining),"valid save timer"): return
	await close_peer(guest); await close_peer(host); await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"reconnect planted world"): return
	id=guest.multiplayer.get_unique_id()
	if not check(host.game.plantings.has(cell) and guest.game.plantings.has(cell) and absf(float(host.game.plantings[cell])-remaining)<2.0 and guest.game.stock(9)==2,"timer and seed count restored"): return
	guest.game.player.position=Vector3(cell)+Vector3(.5,0,.5)
	await create_timer(.4).timeout
	host._advance_saplings(30.0)
	if not check(host.game.plantings.has(cell) and host.game.plantings[cell]==0.0 and host.game.block_at(cell)==0,"ready tree cannot grow inside player"): return
	guest.game.player.position=game_safe(guest)
	host.game.player.position=game_safe(host)
	await create_timer(.4).timeout
	host._advance_saplings(1.0)
	if not check(await wait_for(func(): return host.game.planted_origins.has(origin) and guest.game.planted_origins.has(origin)),"host tree grew, replicated"): return
	if not check(not host.game.plantings.has(cell) and not guest.game.plantings.has(cell) and not guest.game.sapling_nodes.has(cell),"sprout replaced by tree"): return
	var record:Dictionary=host.game.tree_records[origin]
	for stem:Vector3i in record["trunks"]:
		if not check(guest.game.block_at(stem)==5 and guest.game.trunk_tree_owner.get(stem)==origin,"replicated wood ownership"): return
	for leaf:Vector3i in record["leaves"]:
		if not check(guest.game.block_at(leaf)==6 and guest.game.leaf_tree_owner.get(leaf)==origin,"replicated canopy ownership"): return
	var selection:Dictionary=host.game.tree_sapling_selection(origin).duplicate(true)
	if not check(selection["sites"].size()>=1 and selection["sites"].size()<=3 and host.save_now(),"planted life quota saved"): return
	await close_peer(guest); await close_peer(host); await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"grown tree reconnect"): return
	id=guest.multiplayer.get_unique_id()
	if not check(host.game.tree_sapling_selection(origin)==selection and host.game.planted_origins.has(origin) and guest.game.planted_origins.has(origin),"grown tree and quota restored"): return
	for stem:Vector3i in host.game.tree_records[origin]["trunks"]:
		if not check(guest.game.block_at(stem)==5,"grown trunk persisted"): return
	for stem:Vector3i in host.game.tree_records[origin]["trunks"]:
		host._apply_block(stem,0,0,0,0)
		host._commit_block.rpc_id(id,stem,0,0,0,0)
	var quota:int=selection["sites"].size()
	for i in range(host.game.tree_records[origin]["leaves"].size()+12): host._advance_leaf_decay(1.31)
	if not check(count_kind(host,9)==quota,"grown tree decay yields exactly its quota"): return
	# Plant again at same origin, break twice through real RPC: one returned seed/drop.
	guest.game.player.position=Vector3(cell)+Vector3(2.5,0,.5)
	await create_timer(.4).timeout
	guest.request_sapling(true,cell)
	if not check(await wait_for(func(): return host.game.plantings.has(cell) and guest.game.stock(9)==1),"replant harvested location"): return
	await create_timer(.12).timeout
	guest.request_sapling(false,cell)
	if not check(await wait_for(func(): return not host.game.plantings.has(cell)),"authorized sapling break"): return
	await create_timer(.12).timeout
	guest.request_sapling(false,cell)
	await create_timer(.2).timeout
	if not check(count_kind(host,9)==quota+1 and guest.game.stock(9)==1,"break duplicate returned only one physical sapling"): return
	await close_peer(guest); await close_peer(host)
	print("LAN SAPLING PLANT OK: real place, reject invalid/duplicate, mesh, partial timer restart, occupied protection, tree sync/reconnect, exact quota, replant and break once")
	quit(0)
func game_safe(session:Node)->Vector3:
	return session.game.safe_spawn()+Vector3(0,0,5)
