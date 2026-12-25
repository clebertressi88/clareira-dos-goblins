extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix: String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,msg: String) -> bool:
	if ok: return true
	printerr("GRASS FAIL: "+msg)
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
func edit(host: Node,guest: Node,p:Vector3i,kind:int) -> void:
	host._apply_block(p,kind,0,0,0)
	host._commit_block.rpc_id(guest.multiplayer.get_unique_id(),p,kind,0,0,0)

func run()->void:
	prefix="user://grass_lan_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"real host and guest"): return
	var id:int=guest.multiplayer.get_unique_id()
	var p:=Vector3i(3,18,3)
	var dark:=p+Vector3i.RIGHT*2
	var covered:=p+Vector3i.BACK*2
	# Start with an exposed grass block, a roofed dirt block with a grass neighbor,
	# and another dirt block whose immediate overhead is occupied.
	edit(host,guest,p,1)
	edit(host,guest,dark+Vector3i.RIGHT,1)
	edit(host,guest,dark+Vector3i.UP*3,3)
	edit(host,guest,dark,2)
	edit(host,guest,covered+Vector3i.BACK,1)
	edit(host,guest,covered+Vector3i.UP,3)
	edit(host,guest,covered,2)
	guest.game.player.position=Vector3(p)+Vector3(1.5,2,2.5)
	if not check(host._stock_add(id,2,1),"guest dirt fixture"): return
	host._send_stock(id)
	await create_timer(.45).timeout
	var soil:=p+Vector3i.RIGHT
	guest.request_block(true,soil,2)
	if not check(await wait_for(func():return host.game.solid_at(soil)==2 and guest.game.solid_at(soil)==2),"guest placed dirt both peers"): return
	if not check(not host.game.can_spread_grass(dark) and not host.game.can_spread_grass(covered),"roof and block suppress spread"): return
	if not check(await wait_for(func(): return host.game.solid_at(soil)==1 and guest.game.solid_at(soil)==1,8.0),"natural slow spread synced"): return
	if not check(host.game.solid_at(dark)==2 and host.game.solid_at(covered)==2 and guest.game.stock(2)==0,"dark/covered unchanged, no free materials"): return
	edit(host,guest,dark+Vector3i.UP*3,0)
	if not check(await wait_for(func():return host.game.solid_at(dark)==1 and guest.game.solid_at(dark)==1,8.0),"roof removed sunlight resumes growth"): return
	edit(host,guest,covered+Vector3i.UP,0)
	if not check(host.save_now(),"save pending growth"): return
	await close_peer(guest); await close_peer(host); await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"reconnect"): return
	if not check(host.game.solid_at(soil)==1 and guest.game.solid_at(soil)==1,"saved grass remains"): return
	if not check(await wait_for(func():return host.game.solid_at(covered)==1 and guest.game.solid_at(covered)==1,10.0),"pending old edit resumes and syncs"): return
	print("LAN GRASS OK")
	await close_peer(guest); await close_peer(host)
	quit()
