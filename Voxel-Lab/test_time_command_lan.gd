extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix: String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,msg: String) -> bool:
	if ok: return true
	printerr("TIME CMD FAIL: "+msg)
	quit(1)
	return false
func peer(hosting:bool) -> Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="HungerWorld"+str(count)
	root.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Hunger"): return null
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
func wait_for(test:Callable,seconds:float=8.0)->bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()

func run() -> void:
	prefix="user://time_cmd_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"ENet ready"): return
	var id:int=guest.multiplayer.get_unique_id()
	var previous:float=host.game.day_clock
	if not check(not guest.game.execute_command("/noite").is_empty() and not guest.set_world_time(true) and host.game.day_clock==previous,"guest cannot change shared clock"): return
	var e:=InputEventKey.new()
	e.keycode=KEY_T
	e.physical_keycode=KEY_T
	e.pressed=true
	host.game._unhandled_input(e)
	if not check(host.game.command_open and "/dia" in host.game.command_hint.text,"T opens commands with help"): return
	host.game.submit_command("/noite")
	if not check(not host.game.command_open and host.game.day_clock==1200.0 and host.game.hit_text=="Anoiteceu! 18:00","host T command sets night and clear success"): return
	if not check(await wait_for(func():return guest.game.day_clock==1200.0),"guest clock synced to 18:00"): return
	# Valid bed and actual pending host sleep vote (guest is awake).
	var bed:=Vector3i(8,20,8)
	for x in range(-1,2):
		for z in range(-2,2):
			host._commit_structure_rows([[bed+Vector3i(x,-1,z),3,-1]],1,0,0)
	host.game.player.position=Vector3(bed)+Vector3(.5,0,-1.5)
	host.game.player.rotation.y=0
	host._capture_host()
	host._stock_add(1,37,1)
	host._send_stock(1)
	host.request_block(true,bed,37)
	await create_timer(.25).timeout
	if not check(host.game.bed_base_for(bed)==bed,"actual paired bed"): return
	host.request_bed(bed)
	if not check(host.sleep_votes.size()==1 and host.game.lan_sleeping,"host sleep vote pending guest"): return
	host.game.submit_command("/dia")
	if not check(host.game.day_clock==0.0 and host.sleep_votes.is_empty() and not host.game.lan_sleeping and host.game.saved_bed_spawn()==[8,20,8],"dawn command wakes sleeper, checkpoint unchanged"): return
	if not check(await wait_for(func(): return guest.game.day_clock==0.0),"guest dawn sync"): return
	if not check(host.game.execute_command("/noite extra")!="" and host.game.day_clock==0.0,"reject invalid argument"): return
	if not check(host.game.execute_command("/noite")=="" and host.game.day_clock==1200.0,"night again"): return
	var saved:Dictionary=STORE.load_recovery(prefix+"_host.json").get("data",{})
	if not check(float(saved.get("day_clock",-1))==1200.0,"immediate host save"): return
	await close_peer(guest); await close_peer(host)
	await create_timer(.25).timeout
	host=peer(true)
	guest=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"restart ENet"): return
	if not check(host.game.day_clock==1200.0 and guest.game.day_clock==1200.0 and host.sleep_votes.is_empty(),"night persisted and immediately synchronized on restart"): return
	print("TIME COMMAND LAN OK")
	await close_peer(guest); await close_peer(host)
	quit()
