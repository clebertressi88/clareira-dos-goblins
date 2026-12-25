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
func wait_for(test:Callable,seconds:=10.0)->bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func run()->void:
	prefix="user://sapling_quota_lan_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"real ENet ready"): return
	var id:int=guest.multiplayer.get_unique_id()
	var origin:=Vector2i(8,6)
	var selection:Dictionary=host.game.tree_sapling_selection(origin).duplicate(true)
	var quota:int=selection["sites"].size()
	var leaf:Vector3i=selection["sites"][0]
	if not check(quota>=1 and quota<=3,"natural tree quota"): return
	host.game.player.position=Vector3(leaf)+Vector3(-2.5,.1,.5)
	guest.game.player.position=Vector3(leaf)+Vector3(2.5,.1,.5)
	await create_timer(.4).timeout
	host.request_mining_begin(leaf,0)
	guest.request_mining_begin(leaf,0)
	await create_timer(LAN.mining_duration(6,0)+.25).timeout
	host.request_mining_finish(leaf,0)
	guest.request_mining_finish(leaf,0)
	if not check(await wait_for(func(): return host.game.block_at(leaf)==0 and guest.game.block_at(leaf)==0),"both peers see one leaf broken"): return
	if not check(count_kind(host,9)==1,"two mining requests yield exactly one sapling"): return
	if not check(host._stock_add(id,6,1),"placed replacement fixture"): return
	host._send_stock(id)
	await create_timer(.2).timeout
	guest.request_block(true,leaf,6)
	if not check(await wait_for(func(): return host.game.block_at(leaf)==6),"replacement placed"): return
	await create_timer(.12).timeout
	guest.request_block(false,leaf,6)
	if not check(await wait_for(func(): return host.game.block_at(leaf)==0),"replacement removed"): return
	if not check(count_kind(host,9)==1 and int(host.inventories[id].get(6,0))==0,"no sapling duplication/leaf material from replacement"): return
	if not check(host.save_now(),"save partially harvested tree"): return
	var data:Dictionary=STORE.load_recovery(prefix+"_host.json").get("data",{})
	if not check(preload("res://tree_loot.gd").decode(data.get("sapling_sites",[]))[origin]==selection,"host saved immutable selection"): return
	await close_peer(guest)
	await close_peer(host)
	await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"real ENet reconnect"): return
	id=guest.multiplayer.get_unique_id()
	if not check(host.game.tree_sapling_selection(origin)==selection and host.game.block_at(leaf)==0 and count_kind(host,9)==1,"restored original selected sites/harvest and saved item"): return
	host.game.player.position=host.game.safe_spawn()
	guest.game.player.position=host.game.safe_spawn()+Vector3(4,0,0)
	await create_timer(.4).timeout
	var record:Dictionary=host.game.tree_records[origin]
	for stem:Vector3i in record["trunks"]:
		host._apply_block(stem,0,0,0,0)
		host._commit_block.rpc_id(id,stem,0,0,0,0)
	for i in range(record["leaves"].size()+10): host._advance_leaf_decay(1.31)
	await create_timer(.3).timeout
	if not check(count_kind(host,9)==quota,"total manual + decay + restart equals original quota"): return
	if not check(host.game.tree_sapling_selection(origin)==selection and host.save_now(),"save full harvest"): return
	await close_peer(guest)
	await close_peer(host)
	print("SAPLING QUOTA LAN OK: two-peer race once, replacement, selected-site save/reconnect, total quota ",quota)
	quit(0)
