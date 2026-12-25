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
func solo_count(game:Node,kind:int) -> int:
	var result:=0
	for id:int in game.drop_kinds:
		if int(game.drop_kinds[id])==kind: result+=game.drop_amount(id)
	return result
func find_leaf(game:Node,kind:int) -> Vector3i:
	for record:Dictionary in game.tree_records.values():
		for leaf:Vector3i in record["leaves"]:
			if game.block_at(leaf)==6 and kind in game.natural_leaf_loot(leaf): return leaf
	return Vector3i(0,999,0)
func run() -> void:
	prefix="user://canopy_loot_ci_"+STORE.token()
	var solo:Node=load("res://lab.tscn").instantiate()
	root.add_child(solo)
	solo.set_physics_process(false)
	var apple_leaf:=find_leaf(solo,8)
	var sapling_leaf:=find_leaf(solo,9)
	if not check(apple_leaf.y!=999 and sapling_leaf.y!=999,"natural loot fixtures"): return
	solo.dig_block(apple_leaf,true)
	if sapling_leaf!=apple_leaf: solo.dig_block(sapling_leaf,true)
	if not check(solo_count(solo,8)>=1 and solo_count(solo,9)>=1 and solo_count(solo,6)==0 and solo.stock(6)==0,"solo natural loot without leaf blocks"): return
	var record:Dictionary=solo.tree_records[Vector2i(8,6)]
	var expected:Dictionary={8:0,9:0}
	for leaf:Vector3i in record["leaves"]:
		if solo.block_at(leaf)!=6: continue
		for k:int in solo.natural_leaf_loot(leaf): expected[k]+=1
	var apple_start:=solo_count(solo,8)
	var seed_start:=solo_count(solo,9)
	for stem:Vector3i in record["trunks"]: solo.dig_block(stem,false)
	for i in range(record["leaves"].size()+5): solo.advance_decay(1.31)
	if not check(solo_count(solo,8)-apple_start==expected[8] and solo_count(solo,9)-seed_start==expected[9],"solo decay exact sparse drops"): return
	solo.queue_free()
	await process_frame
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"real ENet connection"): return
	var id:int=guest.multiplayer.get_unique_id()
	var identity:String=host.participants[id]
	apple_leaf=find_leaf(host.game,8)
	guest.game.player.position=Vector3(apple_leaf)+Vector3(2.5,.1,.5)
	await create_timer(.3).timeout
	guest.request_mining_begin(apple_leaf,0)
	await create_timer(LAN.mining_duration(6,0)+.2).timeout
	guest.request_mining_finish(apple_leaf,0)
	await create_timer(.25).timeout
	if not check(host.game.block_at(apple_leaf)==0 and guest.game.block_at(apple_leaf)==0 and count_kind(host,8)==1 and count_kind(host,6)==0 and 6 not in guest.game.drop_kinds.values() and 8 in guest.game.drop_kinds.values(),"manual ENet apple loot replicated without leaf blocks"): return
	guest.request_block(false,apple_leaf,6)
	await create_timer(.25).timeout
	if not check(count_kind(host,8)==1,"already-removed leaf cannot duplicate"): return
	if not check(host._stock_add(id,6,1),"placed leaf fixture"): return
	host._send_stock(id)
	guest.request_block(true,apple_leaf,6)
	await create_timer(.25).timeout
	if not check(host.game.block_at(apple_leaf)==6,"leaf replacement"): return
	guest.request_block(false,apple_leaf,6)
	await create_timer(.25).timeout
	if not check(host.game.block_at(apple_leaf)==0 and count_kind(host,8)==1 and count_kind(host,6)==0 and guest.game.stock(6)==0,"placed leaf yields neither fruit nor leaf blocks"): return
	host.game.player.position=host.game.safe_spawn()
	guest.game.player.position=host.game.safe_spawn()+Vector3(4,0,0)
	await create_timer(.25).timeout
	var target:Dictionary={}
	var expected_lan:Dictionary={8:0,9:0}
	for tree:Dictionary in host.game.tree_records.values():
		var expected_tree:Dictionary={8:0,9:0}
		for leaf:Vector3i in tree["leaves"]:
			if host.game.block_at(leaf)!=6: continue
			for k:int in host.game.natural_leaf_loot(leaf): expected_tree[k]+=1
		if expected_tree[8]>0 and expected_tree[9]>0:
			target=tree
			expected_lan=expected_tree
			break
	if not check(not target.is_empty(),"tree with both rolls fixture"): return
	var old_apple:=count_kind(host,8)
	var old_seed:=count_kind(host,9)
	for stem:Vector3i in target["trunks"]:
		host._apply_block(stem,0,0,0,0)
		host._commit_block.rpc_id(id,stem,0,0,0,0)
	for i in range(target["leaves"].size()+5): host._advance_leaf_decay(1.31)
	await create_timer(.25).timeout
	if not check(expected_lan[8]>0 and expected_lan[9]>0 and count_kind(host,8)-old_apple==expected_lan[8] and count_kind(host,9)-old_seed==expected_lan[9] and 9 in guest.game.drop_kinds.values(),"host decay exact sparse food/saplings and replicated"): return
	if not check(host.save_now(),"save valid"): return
	var saved:=STORE.load_recovery(prefix+"_host.json")
	if not check(bool(saved.get("ok",false)) and saved["data"].get("drops",[]).size()>0,"persisted ground loot"): return
	for i in range(25): host._advance_ground_drops(.2)
	var pickup:Vector3=Vector3.INF
	for r:Dictionary in host.ground_drops.values():
		if r["kind"]==8: pickup=r["pos"]; break
	if not check(pickup.is_finite(),"fruit pickup fixture"): return
	guest.game.player.position=pickup
	await create_timer(.25).timeout
	host._advance_ground_drops(.7)
	await create_timer(.25).timeout
	if not check(guest.game.stock(8)>0 and host.inventories[id].get(8,0)>0,"walking pickup authority"): return
	var apples:int=guest.game.stock(8)
	guest.game.health=65
	host.profiles[identity]["hunger"]=60.0
	await create_timer(.25).timeout
	guest.request_eat(8)
	await create_timer(.25).timeout
	if not check(guest.game.stock(8)==apples-1 and guest.game.health==65 and int(host.profiles[identity]["health"])==65 and guest.game.hunger>84.0,"authoritative apple consumption"): return
	await close_peer(guest)
	await close_peer(host)
	print("CANOPY LOOT OK: solo mine/decay, sparse natural fruit and saplings, ENet mine/decay, zero leaf-block drops, no duplicate, save, pickup and food")
	quit(0)
