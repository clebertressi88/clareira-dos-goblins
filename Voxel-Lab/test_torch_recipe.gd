extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix:String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok:bool,msg:String) -> bool:
	if ok: return true
	printerr("TORCH RECIPE FAIL: "+msg)
	quit(1)
	return false
func peer(hosting:bool) -> Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="TorchRecipeWorld"+str(count)
	root.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Torch"): return null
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
func run() -> void:
	prefix="user://torch_recipe_ci_"+STORE.token()
	if not check(LAN.craft_preview([10,0,11,0])==Vector2i.ZERO and LAN.craft_preview([10,0,0,11,0,0,0,0,0])==Vector2i.ZERO,"obsolete recipe rejected in both grids"): return
	for fuel in [36,40]:
		if not check(LAN.craft_preview([fuel,0,11,0])==Vector2i(32,4) and LAN.craft_preview([fuel,0,0,11,0,0,0,0,0])==Vector2i(32,4),"both coal types yield four in both grids"): return
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"ENet ready"): return
	var id:int=guest.multiplayer.get_unique_id()
	if not check(host._stock_add(id,10,1) and host._stock_add(id,11,2) and host._stock_add(id,36,1) and host._stock_add(id,40,1),"inventory fixtures"): return
	host._send_stock(id)
	await create_timer(.2).timeout
	var before:Dictionary=host.inventories[id].duplicate(true)
	guest.request_craft([10,0,11,0])
	await create_timer(.25).timeout
	if not check(host.inventories[id]==before and guest.game.stock(32)==0,"actual remote obsolete recipe rejected without spending"): return
	guest.request_craft([36,0,11,0])
	await create_timer(.25).timeout
	if not check(guest.game.stock(32)==4 and guest.game.stock(36)==0 and guest.game.stock(40)==1 and guest.game.stock(11)==1 and guest.game.stock(10)==1,"charcoal result exact and mineral untouched"): return
	guest.request_craft([40,0,0,11,0,0,0,0,0])
	await create_timer(.25).timeout
	if not check(guest.game.stock(32)==8 and guest.game.stock(40)==0 and guest.game.stock(11)==0 and guest.game.stock(10)==1,"mineral result exact, planks untouched"): return
	await close_peer(guest)
	await close_peer(host)
	print("TORCH RECIPE OK: obsolete planks rejected, charcoal/mineral 4 each both grids, remote inventory exact")
	quit(0)
