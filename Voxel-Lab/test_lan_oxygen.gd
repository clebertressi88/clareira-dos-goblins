extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix: String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,msg: String) -> bool:
	if ok: return true
	printerr("LAN OXYGEN FAIL: "+msg)
	quit(1)
	return false
func peer(hosting:bool) -> Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="OxygenWorld"+str(count)
	root.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Oxygen"): return null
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
	prefix="user://oxygen_ci_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"real ENet joined"): return
	var id:int=guest.multiplayer.get_unique_id()
	var identity:String=host.participants[id]
	var sub:=Vector3(-9.5,-2.0,-6.5)
	var surface:=Vector3(-9.5,-.4,-6.5)
	var dry:Vector3=host.game.safe_spawn()
	if not check(host.game.in_water(sub+Vector3(0,1.52,0)) and not host.game.in_water(surface+Vector3(0,1.52,0)),"actual pond/head positions"): return
	var flow_cell:=Vector3i(70,15,70)
	host.game.flooded[flow_cell]=true
	host.game.water_level[flow_cell]=3
	if not check(host.game.in_water(Vector3(flow_cell)+Vector3(.5,.5,.5)) and not host.game.in_water(Vector3(flow_cell)+Vector3(.5,.8,.5)),"variable flow surface"): return
	host.game.flooded.erase(flow_cell)
	host.game.water_level.erase(flow_cell)
	host.game.advance_survival(3.0,true,false,false)
	if not check(is_equal_approx(host.game.oxygen,80.0) and host.game.health==100,"solo drain"): return
	host.game.advance_survival(1.0,false,false,false)
	if not check(host.game.oxygen==100.0,"solo refill"): return
	host.game.reset_survival()
	host.game.player.position=sub
	guest.game.player.position=sub
	await create_timer(.3).timeout
	host._advance_oxygen(12.0)
	await create_timer(.25).timeout
	if not check(host.game.oxygen<25 and guest.game.oxygen<25 and host.game.health==100 and guest.game.health==100,"both drain without damage"): return
	var report:Dictionary=guest.game.lan_capture_profile()
	report["oxygen"]=100.0
	report["drown_timer"]=.99
	var before:float=host.profiles[identity]["oxygen"]
	host._accept_profile(id,report)
	if not check(host.profiles[identity]["oxygen"]==before and host.profiles[identity]["drown_timer"]<.9,"spoof rejected"): return
	host.game.player.position=surface
	guest.game.player.position=surface
	await create_timer(.3).timeout
	host._advance_oxygen(4)
	await create_timer(.25).timeout
	if not check(host.game.oxygen==100 and guest.game.oxygen==100 and host.game.health==100 and guest.game.health==100,"surface restores"): return
	host.game.player.position=sub
	guest.game.player.position=sub
	await create_timer(.3).timeout
	host._advance_oxygen(14)
	await create_timer(.15).timeout
	if not check(host.game.health==100 and guest.game.health==100,"no early damage"): return
	host._advance_oxygen(2.0)
	await create_timer(.25).timeout
	if not check(host.game.oxygen<.01 and guest.game.oxygen<.01 and host.game.health==90 and guest.game.health==90 and int(host.profiles[identity]["health"])==90,"exactly one authoritative damage"): return
	await create_timer(.2).timeout
	if not check(guest.game.health==90 and int(host.profiles[identity]["health"])==90,"no stale overwrite"): return
	guest.game.player.position=surface
	host.game.player.position=dry
	await create_timer(.3).timeout
	host._advance_oxygen(1)
	await create_timer(.15).timeout
	if not check(guest.game.oxygen>20 and guest.game.oxygen<70 and guest.game.health==90,"partial refill"): return
	guest.game.player.position=sub
	await create_timer(.25).timeout
	if not check(host.save_now(),"save"): return
	var saved_air:float=host.profiles[identity]["oxygen"]
	var saved:=STORE.load_recovery(prefix+"_host.json")
	if not check(bool(saved.get("ok",false)) and is_equal_approx(float(saved["data"]["profiles"][identity]["oxygen"]),saved_air),"persisted air validated"): return
	var invalid:Dictionary=host.profiles[identity].duplicate(true)
	invalid["oxygen"]=101
	if not check(not STORE.valid_profile(invalid),"invalid persisted oxygen rejected"): return
	invalid.erase("oxygen")
	invalid.erase("drown_timer")
	if not check(STORE.valid_profile(invalid),"old profile remains valid"): return
	await close_peer(guest)
	await create_timer(.3).timeout
	guest=peer(false)
	if not check(guest!=null and await wait_ready(guest),"reconnect"): return
	id=guest.multiplayer.get_unique_id()
	await create_timer(.2).timeout
	if not check(guest.game.oxygen<=saved_air+1 and guest.game.health==90,"reconnect air and health"): return
	host.profiles[identity]["oxygen"]=0.0
	host.profiles[identity]["drown_timer"]=0.0
	host.profiles[identity]["health"]=10
	guest.game.health=10
	host._apply_drowning(id,10)
	await create_timer(.4).timeout
	if not check(guest.game.health==100 and guest.game.oxygen==100 and guest.game.player.position.distance_to(dry)<.1 and int(host.profiles[identity]["health"])==100,"death respawn once"): return
	await close_peer(guest)
	await close_peer(host)
	print("LAN OXYGEN OK: solo, natural pond, ENet, surface, authority, reconnect, death")
	quit(0)
