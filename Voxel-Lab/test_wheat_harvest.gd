extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix: String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,msg: String) -> bool:
	if ok: return true
	printerr("WHEAT HARVEST FAIL: "+msg)
	quit(1)
	return false
func peer(hosting:bool) -> Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="WheatWorld"+str(count)
	root.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Wheat"): return null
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
	prefix="user://wheat_ci_"+STORE.token()
	seed(20261224)
	var bonus:=0
	for i in range(4096):
		var result:=STORE.harvest_seed_yield(58,true)
		if not check(result in [1,2],"wheat yield bounded"): return
		bonus+=result-1
		if not check(STORE.harvest_seed_yield(58,false)==1 and STORE.harvest_seed_yield(44,true)==2 and STORE.harvest_seed_yield(60,true)==2,"other crop and early yields unchanged"): return
	if not check(bonus>900 and bonus<1150,"25 percent bonus distribution: "+str(bonus)): return
	var solo:Node=load("res://lab.tscn").instantiate()
	root.add_child(solo)
	solo.set_physics_process(false)
	var cell:=Vector3i(1,int(solo.height_at(1,1))+1,1)
	solo.changes[cell+Vector3i.DOWN]=solo.FARMLAND
	solo.changes[cell]=solo.AIR
	solo.change_stock(58,1)
	seed(20261224)
	var solo_bonus:=0
	for cycle in range(256):
		var seeds:int=solo.stock(58)
		var wheat:int=solo.stock(59)
		if not check(solo.plant_seed(cell,58) and solo.stock(58)==seeds-1,"solo spent exactly one seed"): return
		solo.crop_growth[cell]=40.0
		if not check(solo.harvest_crop(cell) and solo.stock(58)-seeds in [0,1] and solo.stock(59)==wheat+1 and not solo.harvest_crop(cell),"solo mature conservation and replay rejection"): return
		solo_bonus+=solo.stock(58)-seeds
	if not check(solo_bonus>42 and solo_bonus<86,"repeat same tile varied around 25 percent: "+str(solo_bonus)): return
	var seeds:int=solo.stock(58)
	var wheat:int=solo.stock(59)
	if not check(solo.plant_seed(cell,58) and solo.harvest_crop(cell) and solo.stock(58)==seeds and solo.stock(59)==wheat,"immature solo refund and no wheat"): return
	solo.queue_free()
	await process_frame
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"ENet ready"): return
	var id:int=guest.multiplayer.get_unique_id()
	var identity:String=host.participants[id]
	cell=Vector3i(1,int(host.game.height_at(1,1))+1,1)
	host._apply_block(cell+Vector3i.DOWN,75,0,0,0)
	host._commit_block.rpc_id(id,cell+Vector3i.DOWN,75,0,0,0)
	host._apply_block(cell,0,0,0,0)
	host._commit_block.rpc_id(id,cell,0,0,0,0)
	guest.game.player.position=Vector3(cell)+Vector3(2.0,0,.5)
	await create_timer(.3).timeout
	if not check(host._stock_add(id,58,1),"seed fixture"): return
	host._send_stock(id)
	await create_timer(.2).timeout
	for cycle in range(12):
		seeds=guest.game.stock(58)
		wheat=guest.game.stock(59)
		guest.request_crop(true,cell,58)
		await create_timer(.18).timeout
		if not check(host.game.crop_growth.has(cell) and guest.game.stock(58)==seeds-1,"remote planting spends exactly one"): return
		host._send_crop(cell,40.0,58)
		await create_timer(.15).timeout
		guest.request_crop(false,cell,60) # client-supplied species is ignored
		await create_timer(.2).timeout
		if not check(not host.game.crop_growth.has(cell) and not guest.game.crop_growth.has(cell) and guest.game.stock(58)-seeds in [0,1] and guest.game.stock(59)==wheat+1 and guest.game.stock(60)==0,"remote mature yield matches server crop"): return
		var after:int=guest.game.stock(58)
		guest.request_crop(false,cell,58)
		await create_timer(.15).timeout
		if not check(guest.game.stock(58)==after and guest.game.stock(59)==wheat+1,"remote duplicate harvest cannot reward again"): return
	# Capacity check leaves crop and all stock untouched until space is available.
	host._send_crop(cell,40.0,58)
	host.inventories[id]={1:1600,58:63}
	host.profiles[host.participants[id]]["inventory"]=STORE.inventory_rows(host.inventories[id])
	host._send_stock(id)
	await create_timer(.25).timeout
	guest.request_crop(false,cell,58)
	await create_timer(.25).timeout
	if not check(host.game.crop_growth.has(cell) and int(host.inventories[id][58])==63,"capacity rejection preserves crop"): return
	host._stock_add(id,58,-5)
	host._stock_add(id,1,-64)
	host._send_stock(id)
	await create_timer(.2).timeout
	var start:int=host.inventories[id][58]
	guest.request_crop(false,cell,58)
	await create_timer(.25).timeout
	if not check(not host.game.crop_growth.has(cell) and int(host.inventories[id][58])-start in [1,2],"harvest after making room"): return
	if not check(host.save_now(),"save crop and inventory"): return
	var saved:=STORE.load_recovery(prefix+"_host.json")
	if not check(bool(saved.get("ok",false)) and STORE.inventory_from_rows(saved["data"]["profiles"][identity]["inventory"])[58]==guest.game.stock(58),"inventory persists"): return
	await close_peer(guest)
	await close_peer(host)
	print("WHEAT HARVEST OK: 4096 rolls, bonus %d/4096; same-tile 256 solo, bonus %d/256; ENet 12 repeated harvests, immature/other crops, no replay, capacity, save" % [bonus,solo_bonus])
	quit(0)
