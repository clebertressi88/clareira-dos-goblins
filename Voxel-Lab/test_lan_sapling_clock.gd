extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const CELLS:Array[Vector3i]=[Vector3i(2,15,2),Vector3i(3,15,2),Vector3i(4,15,2),Vector3i(5,15,2)]
var prefix:String
var count:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("SAPLING CLOCK FAIL: "+why);quit(1)
	else:print("SAPLING CLOCK PASS: "+why)
	return ok
func peer(hosting:bool)->Node:
	count+=1
	var view:=SubViewport.new()
	view.name="SaplingView"+str(count)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="SaplingWorld"+str(count)
	view.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Sapling clock"):return null
	return session
func close_peer(session:Node)->void:
	session.set_process(false)
	if is_instance_valid(session.discovery):session.discovery.stop_advertising()
	session.multiplayer.multiplayer_peer.close()
	session.game.get_parent().queue_free()
	await process_frame
func wait_for(predicate:Callable,seconds:=10.0)->bool:
	for i in range(ceili(seconds*10)):
		if predicate.call():return true
		await create_timer(.1).timeout
	return predicate.call()
func origin(p:Vector3i)->Vector2i:return Vector2i(p.x,p.z)
func trees(g:Node)->int:
	var n:=0
	for p:Vector3i in CELLS:
		if g.planted_origins.has(origin(p)):n+=1
	return n
func fingerprint(g:Node)->int:
	var rows:Array=[]
	for p:Vector3i in CELLS:
		var o:=origin(p)
		if not g.tree_records.has(o):return -1
		var tree:Dictionary=g.tree_records[o]
		for c:Vector3i in tree["trunks"]:
			rows.append([c,g.block_at(c),g.trunk_tree_owner.get(c)])
		for c:Vector3i in tree["leaves"]:
			rows.append([c,g.block_at(c),g.leaf_tree_owner.get(c)])
	return hash(rows)
func place(session:Node,pos:Vector3)->void:
	session.game.player.position=pos
	session.game.player.velocity=Vector3.ZERO
func run()->void:
	Engine.max_fps=60
	prefix="user://sapling_clock_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"separate physics worlds, real ENet ready"):return
	var id:int=guest.multiplayer.get_unique_id()
	for p:Vector3i in CELLS:
		host._apply_block(p+Vector3i.DOWN,2,0,0,0)
		host._commit_block.rpc_id(id,p+Vector3i.DOWN,2,0,0,0)
	if not check(host._stock_add(id,9,4),"four seeds stocked"):return
	host._send_stock(id)
	place(guest,Vector3(4.5,15,5.5))
	if not check(await wait_for(func():return host.positions[id].distance_to(guest.game.player.position)<.1 and guest.game.stock(9)==4),"planting pose and stock acknowledged"):return
	for p:Vector3i in CELLS:
		guest.request_sapling(true,p)
		if not check(await wait_for(func():return host.game.plantings.has(p) and guest.game.plantings.has(p)),"adjacent sapling planted "+str(p)):return
		await create_timer(.15).timeout
	if not check(guest.game.stock(9)==0,"four seeds debited exactly once"):return
	place(guest,Vector3(CELLS[0])+Vector3(.5,0,.5))
	place(host,Vector3(2.5,15,7.5))
	if not check(await wait_for(func():return host.positions[id].distance_to(guest.game.player.position)<.1),"guest occupies first tree; host five blocks away"):return
	var prior:float=host.game.plantings[CELLS[0]]
	await create_timer(3.2).timeout
	var remaining:float=host.game.plantings[CELLS[0]]
	if not check(remaining>0.0 and prior-remaining>=2.0 and prior-remaining<=4.5,"natural host process decrements sapling timer: %.2f -> %.2f"%[prior,remaining]):return
	if not check(trees(host.game)==0 and trees(guest.game)==0 and host.save_now(),"no premature tree; partial timer saved"):return
	var data:Dictionary=STORE.load_recovery(prefix+"_host.json").get("data",{})
	if not check(data.get("plantings",[]).size()==4,"four timers persisted"):return
	await close_peer(guest)
	await close_peer(host)
	await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"real rejoin during growth"):return
	id=guest.multiplayer.get_unique_id()
	if not check(host.game.plantings.size()==4 and guest.game.plantings.size()==4 and absf(float(host.game.plantings[CELLS[0]])-remaining)<2.0,"timer resumed, not reset"):return
	place(guest,Vector3(CELLS[0])+Vector3(.5,0,.5))
	place(host,Vector3(2.5,15,7.5))
	if not check(await wait_for(func():return host.positions[id].distance_to(guest.game.player.position)<.1),"occupied pose restored"):return
	# Wait the real elapsed growth period. No direct _advance_saplings call.
	var restored:float=host.game.plantings[CELLS[0]]
	await create_timer(maxf(0.0,restored-3.0)).timeout
	if not check(trees(host.game)==0 and trees(guest.game)==0,"no growth before timer expiry"):return
	if not check(await wait_for(func():return trees(host.game)==3 and trees(guest.game)==3,10.0),"three unoccupied trees matured naturally and replicated"):return
	if not check(host.game.plantings.has(CELLS[0]) and float(host.game.plantings[CELLS[0]])==0.0 and guest.game.plantings.has(CELLS[0]) and host.game.block_at(CELLS[0])==0,"mature occupied sapling waits without crushing player"):return
	place(guest,Vector3(2.5,15,-3.5))
	if not check(await wait_for(func():return host.positions[id].distance_to(guest.game.player.position)<.1),"guest moves five blocks away"):return
	if not check(await wait_for(func():return trees(host.game)==4 and trees(guest.game)==4,5.0),"last tree grows on next natural tick"):return
	if not check(host.game.plantings.is_empty() and guest.game.plantings.is_empty() and fingerprint(host.game)==fingerprint(guest.game) and fingerprint(host.game)!=-1,"adjacent wood/canopy ownership synchronized"):return
	var before:=fingerprint(host.game)
	if not check(host.save_now(),"grown trees saved"):return
	await close_peer(guest)
	await close_peer(host)
	await create_timer(.2).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_for(func():return guest.ready_for_play),"grown world reopened"):return
	if not check(fingerprint(host.game)==before and fingerprint(guest.game)==before and guest.game.stock(9)==0 and host.game.plantings.is_empty(),"grown trees and seed count persisted"):return
	await close_peer(guest)
	await close_peer(host)
	print("SAPLING CLOCK OK: actual ENet process, 25s growth, blocked occupied tree, adjacent ownership, save/rejoin")
	quit(0)
