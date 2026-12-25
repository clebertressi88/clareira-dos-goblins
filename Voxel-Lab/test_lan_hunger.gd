extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix: String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok: bool,msg: String) -> bool:
	if ok: return true
	printerr("LAN HUNGER FAIL: "+msg)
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
func wait_until(predicate: Callable,seconds:float=5.0) -> bool:
	for i in range(ceili(seconds*10.0)):
		if predicate.call(): return true
		await create_timer(.1).timeout
	return predicate.call()

func run() -> void:
	prefix="user://hunger_ci_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"ENet connection"): return
	var id:int=guest.multiplayer.get_unique_id()
	var identity:String=host.participants[id]
	# This is a survival-clock test, not a creature-combat test. Put both
	# real players on dry, separated high platforms, beyond ground mob
	# reach; the normal authority AI and ENet processes remain active.
	var host_pos:=Vector3(8.5,21.05,8.5)
	var guest_pos:=Vector3(11.5,21.05,8.5)
	for cell:Vector3i in [Vector3i(8,20,8),Vector3i(11,20,8)]:
		host._apply_block(cell,3,0,0,0)
		host._commit_block.rpc_id(id,cell,3,0,0,0)
	host.game.player.position=host_pos
	host._capture_host()
	guest.game.player.position=guest_pos
	if not check(await wait_until(func():return Vector3(host.positions[id]).distance_to(guest_pos)<.05 and is_equal_approx(float(host.hunger_activity.get(id,-1)),.056)),"fixture idle pose accepted by host"): return
	if not check(host.game.health==100 and guest.game.health==100 and int(host.profiles[identity]["health"])==100,"undamaged safe fixture"): return
	# Exact solo rates and credible server-derived guest movement classification.
	if not check(LAN._hunger_rate(0.0,.1)==.056 and LAN._hunger_rate(.57,.1)==.154 and LAN._hunger_rate(.75,.1)==.35 and LAN._hunger_rate(3.0,.1)==.056,"idle walk sprint and teleport rules"): return
	host.game.reset_survival()
	host.game.advance_survival(10,false,false,false)
	if not check(is_equal_approx(host.game.hunger,99.44),"solo idle slower"): return
	host.game.advance_survival(10,false,true,false)
	if not check(is_equal_approx(host.game.hunger,97.9),"solo walk slower"): return
	host.game.advance_survival(10,false,true,true)
	if not check(is_equal_approx(host.game.hunger,94.4),"solo sprint slower"): return
	host.game.reset_survival()
	host._capture_host()
	var host_before:float=host.game.hunger
	var guest_before:float=host.profiles[identity].get("hunger",100.0)
	host._advance_hunger(20)
	var host_expected:=host_before-20.0*.056
	var guest_expected:=guest_before-20.0*.056
	var guest_authority:float=host.profiles[identity]["hunger"]
	if not check(is_equal_approx(host.game.hunger,host_expected) and is_equal_approx(float(host.profiles["host"]["hunger"]),host_expected) and is_equal_approx(guest_authority,guest_expected) and host.game.health==100 and int(host.profiles[identity]["health"])==100,"exact authority 20-second idle drain without damage host=%s guest=%s" % [host.game.hunger,guest_authority]): return
	# The guest displays authority samples from the existing unreliable
	# ordered pose stream. Wait for a distinct post-tick sample, not an
	# arbitrary render-frame delay (which may still contain an old sample).
	print("HUNGER AUTHORITY idle host=",host.game.hunger," guest=",guest_authority," guest HUD before next sample=",guest.game.hunger)
	var received:bool=await wait_until(func():return guest.game.hunger<=guest_expected+.001 and guest.game.health==100)
	if not check(received and host.game.hunger<98.95 and guest.game.hunger<98.95 and host.game.health==100 and guest.game.health==100,"idle drains hunger for both without damage host=%s guest=%s authority=%s hp=%s/%s" % [host.game.hunger,guest.game.hunger,host.profiles[identity]["hunger"],host.game.health,guest.game.health]): return
	# Simulate accepted guest poses at normal walking and sprinting speeds.
	var pos:Vector3=guest.game.player.position
	var report:Dictionary=guest.game.lan_capture_profile()
	for sample in [[.57,.154],[.75,.35]]:
		host.hunger_pose_ms[id]=Time.get_ticks_msec()-100
		var previous:Vector3=host.positions[id]
		report["pose"][0]=previous.x+sample[0]
		report["pose"][2]=previous.z
		host._accept_profile(id,report)
		if not check(is_equal_approx(float(host.hunger_activity[id]),float(sample[1])),"actual accepted movement rate"): return
	guest.game.player.position=pos
	await create_timer(.25).timeout
	# Malicious hunger value isn't admitted by host pose validation.
	var previous_food:float=host.profiles[identity]["hunger"]
	report=guest.game.lan_capture_profile()
	report["hunger"]=100.0
	report["starving_timer"]=4.99
	host._accept_profile(id,report)
	if not check(host.profiles[identity]["hunger"]==previous_food and host.profiles[identity]["starving_timer"]==0.0,"client hunger spoof ignored"): return
	# Hunger only meal at full HP. Same solo nutrition per item, no instant healing.
	host.profiles[identity]["hunger"]=30.0
	host._stock_add(id,8,2)
	host._stock_add(id,45,1)
	host._stock_add(id,61,1)
	host._stock_add(id,62,1)
	host._send_stock(id)
	await create_timer(.2).timeout
	guest.request_eat(8)
	await create_timer(.25).timeout
	if not check(guest.game.health==100 and guest.game.stock(8)==1 and absf(guest.game.hunger-55.0)<.5,"apple at full HP refills +25 hunger and spends one"): return
	guest.game.health=50
	await create_timer(.25).timeout
	guest.request_eat(45)
	await create_timer(.25).timeout
	if not check(guest.game.health==50 and guest.game.stock(45)==0 and absf(guest.game.hunger-75.0)<1.0,"carrot no instant HP/+20 hunger"): return
	guest.request_eat(61)
	await create_timer(.25).timeout
	if not check(guest.game.health==50 and guest.game.stock(61)==0 and absf(guest.game.hunger-91.0)<1.0,"potato no instant HP/+16 hunger"): return
	guest.request_eat(62)
	await create_timer(.25).timeout
	if not check(guest.game.health==50 and guest.game.stock(62)==0 and guest.game.hunger>99.8,"bread no instant HP, clamp hunger"): return
	# Force a hostile damage cooldown, then verify gradual host-only recovery.
	host.regeneration_elapsed[id]=-4.0
	host._advance_regeneration(3.0)
	if not check(guest.game.health==50 and int(host.profiles[identity]["health"])==50,"no healing during hit cooldown"): return
	host._advance_regeneration(2.0)
	await create_timer(.25).timeout
	if not check(guest.game.health==52 and int(host.profiles[identity]["health"])==52 and guest.game.hunger<99.6,"one two-HP tick and hunger cost"): return
	var spoof:Dictionary=guest.game.lan_capture_profile()
	spoof["health"]=100
	spoof["drown_ack"]=guest.local_drown_serial
	host._accept_profile(id,spoof)
	if not check(int(host.profiles[identity]["health"])==52,"client cannot report positive healing"): return
	host.profiles[identity]["oxygen"]=75.0
	host._advance_regeneration(10.0)
	if not check(int(host.profiles[identity]["health"])==52,"no regeneration while oxygen depleted"): return
	host.profiles[identity]["oxygen"]=100.0
	host.suffocation_elapsed[id]=.5
	host._advance_regeneration(10.0)
	if not check(int(host.profiles[identity]["health"])==52,"no regeneration while suffocating"): return
	host.suffocation_elapsed.erase(id)
	host._apply_survival_damage(id,2,"Golpe de jogador")
	await create_timer(.25).timeout
	if not check(guest.game.health==50,"damage resets regeneration"): return
	# Hunger at zero starts a full five-second timer; no premature or duplicate damage.
	host.profiles[identity]["hunger"]=.056
	host.profiles[identity]["starving_timer"]=0.0
	host._advance_hunger(4.0)
	await create_timer(.2).timeout
	if not check(guest.game.health==50 and guest.game.hunger<.1,"no starvation before elapsed five seconds hp=%s food=%s hosthp=%s timer=%s" % [guest.game.health,guest.game.hunger,host.profiles[identity]["health"],host.profiles[identity]["starving_timer"]]): return
	host._advance_hunger(3.0)
	await create_timer(.25).timeout
	if not check(guest.game.health==45 and int(host.profiles[identity]["health"])==45,"one authoritative starvation tick"): return
	# Deliberately submit an old health report while a fresh starvation event is in flight.
	var old:Dictionary=guest.game.lan_capture_profile()
	old["drown_ack"]=guest.local_drown_serial
	host._apply_survival_damage(id,5,"Fome")
	host._accept_profile(id,old)
	if not check(int(host.profiles[identity]["health"])==40,"stale pose cannot undo host starvation"): return
	await create_timer(.3).timeout
	if not check(guest.game.health==40 and int(host.profiles[identity]["health"])==40,"no duplicate damage on RPC and pose"): return
	# Drowning and hunger share ordering; simultaneous causes are independent.
	host._apply_drowning(id,10)
	host._apply_survival_damage(id,5,"Fome")
	await create_timer(.25).timeout
	if not check(guest.game.health==25 and int(host.profiles[identity]["health"])==25,"combined causes ordered exactly once"): return
	guest.request_eat(8)
	await create_timer(.25).timeout
	if not check(guest.game.health==25 and guest.game.stock(8)==0 and guest.game.hunger>24.0 and host.profiles[identity]["starving_timer"]==0.0,"eating halts starvation without healing"): return
	var saved_food:float=host.profiles[identity]["hunger"]
	if not check(host.save_now(),"save hunger"): return
	var data:=STORE.load_recovery(prefix+"_host.json")
	if not check(bool(data.get("ok",false)) and absf(float(data["data"]["profiles"][identity]["hunger"])-saved_food)<.2,"save food validated"): return
	var invalid:Dictionary=host.profiles[identity].duplicate(true)
	invalid["hunger"]=-1
	if not check(not STORE.valid_profile(invalid),"reject invalid hunger"): return
	invalid.erase("hunger")
	invalid["starving_timer"]=5.0
	if not check(not STORE.valid_profile(invalid),"reject invalid timer"): return
	invalid.erase("starving_timer")
	if not check(STORE.valid_profile(invalid),"legacy profile compatible"): return
	await close_peer(guest)
	await create_timer(.3).timeout
	guest=peer(false)
	if not check(guest!=null and await wait_ready(guest),"guest reconnect"): return
	id=guest.multiplayer.get_unique_id()
	await create_timer(.2).timeout
	if not check(guest.game.health==25 and absf(guest.game.hunger-saved_food)<1.0,"reconnect hunger and health retained"): return
	host.profiles[identity]["health"]=5
	guest.game.health=5
	host.profiles[identity]["hunger"]=0.0
	host._apply_survival_damage(id,5,"Fome")
	await create_timer(.3).timeout
	if not check(guest.game.health==100 and guest.game.oxygen==100 and guest.game.hunger>99.8 and int(host.profiles[identity]["health"])==100,"starvation respawn resets survival once"): return
	# The local host also drains, suffers the same authoritative timer and can
	# eat at full HP when hungry (including a HUD update without a network hop).
	host.profiles["host"]["hunger"]=0.0
	host.profiles["host"]["starving_timer"]=0.0
	host.game.lan_set_hunger(0.0)
	host.game.health=100
	host._advance_hunger(5.2)
	if not check(host.game.health==95 and host.game.hunger==0.0,"host starvation exactly once"): return
	host.game.health=100
	host._capture_host()
	host._stock_add(1,62,1)
	host._send_stock(1)
	host.request_eat(62)
	if not check(host.game.health==100 and host.game.hunger>=29.9 and host.game.stock(62)==0,"host full-HP bread meal and exact spend"): return
	await close_peer(guest)
	await close_peer(host)
	print("LAN HUNGER OK: solo rates, ENet idle/motion, nutrition, full HP meals, starvation, serial, save/reconnect, death")
	quit(0)
