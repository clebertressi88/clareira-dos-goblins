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
		await create_timer(.1,true,false,true).timeout
	return false
func wait_until(predicate:Callable,seconds:float=5.0)->bool:
	for tick in range(ceili(seconds*20.0)):
		if predicate.call():return true
		await create_timer(.05,true,false,true).timeout
	return predicate.call()

func host_has_pose(host:Node,id:int,pos:Vector3,under:bool)->bool:
	if not host.positions.has(id) or Vector3(host.positions[id]).distance_to(pos)>.05:return false
	var head:Vector3=Vector3(host.positions[id])+Vector3(host.eye_offsets.get(id,Vector3(0,1.52,0)))
	return bool(host.game.in_water(head))==under

# The test injects exact intervals into the authority clock; freeze neither
# gameplay nor ENet. Begin each long simulated submersion at known full air
# after the actual relocated guest pose has arrived instead of counting the
# variable real transport delay as part of the simulated 12/14 seconds.
func full_air_fixture(host:Node,identity:String)->void:
	host.game.lan_set_oxygen(100.0)
	host.game.drown_timer=0.0
	host._capture_host()
	host.profiles[identity]["oxygen"]=100.0
	host.profiles[identity]["drown_timer"]=0.0

# Real normal-speed ENet pose delivery is unreliable ordered at 10 Hz.
# Require a sample *after* the reset and use an actual wall deadline, not a
# scheduler-dependent number of timer callbacks. The optional delayed-poll
# fixture reproduces a missed 2-second sample without changing game time or
# calling the oxygen authority manually.
func wait_normal_air_sample(host:Node,guest:Node,id:int,identity:String,sample_before:int,seconds:float=5.0)->bool:
	var started:=Time.get_ticks_msec()
	var deadline:=started+ceili(seconds*1000.0)
	var delayed:=OS.get_environment("OXYGEN_CI_DELAY_SAMPLE")=="1"
	var previous_poll:=multiplayer_poll
	if delayed:multiplayer_poll=false
	var received:=false
	while Time.get_ticks_msec()<deadline:
		if delayed:
			host.multiplayer.poll()
			if Time.get_ticks_msec()-started>=2400:guest.multiplayer.poll()
		if host.game.oxygen<99.9 and float(host.profiles[identity]["oxygen"])<99.9 and guest.game.oxygen<99.99 and guest.last_host_activity_ms>sample_before and guest.local_drown_serial==int(host.drown_serials.get(id,0)):
			received=true
			break
		await create_timer(.05,true,false,true).timeout
	multiplayer_poll=previous_poll
	return received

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
	var accepted:bool=await wait_until(func():return host_has_pose(host,id,sub,true) and host.game.in_water(host.game.camera.global_position))
	if not check(accepted,"authority received actual submerged guest pose"):return
	full_air_fixture(host,identity)
	# First prove the actual normal-speed frame clock drains both players
	# and emits a real guest HUD sample. Only the later exact long simulated
	# intervals use a slower *test* game clock; ENet and AI/physics stay
	# live, wall-time waits are unscaled, and nothing changes in production.
	# Reset only the guest display fixture; a stale pre-reset HUD value cannot
	# satisfy the assertion. Air still drains entirely through the live host clock.
	guest.game.lan_set_oxygen(100.0)
	var sample_before:int=guest.last_host_activity_ms
	var natural_drain:bool=await wait_normal_air_sample(host,guest,id,identity,sample_before)
	if not check(natural_drain and host.game.health==100 and guest.game.health==100 and int(host.profiles[identity]["health"])==100,"actual normal-speed oxygen drain and ENet sample hostair=%s authorityair=%s guestair=%s health=%s/%s/%s sample_age_ms=%s" % [host.game.oxygen,host.profiles[identity]["oxygen"],guest.game.oxygen,host.game.health,host.profiles[identity]["health"],guest.game.health,Time.get_ticks_msec()-guest.last_host_activity_ms]):return
	# Normal-speed resurfacing must also restore air by real frame ticks,
	# with no manually injected refill interval.
	host.game.player.position=surface
	guest.game.player.position=surface
	if not check(await wait_until(func():return host_has_pose(host,id,surface,false) and not host.game.in_water(host.game.camera.global_position)),"live surface pose accepted"):return
	if not check(await wait_until(func():return host.game.oxygen==100.0 and float(host.profiles[identity]["oxygen"])==100.0 and guest.game.oxygen==100.0 and host.game.health==100 and guest.game.health==100,3.0),"actual normal-speed refill and ENet sample"):return
	host.game.player.position=sub
	guest.game.player.position=sub
	if not check(await wait_until(func():return host_has_pose(host,id,sub,true) and host.game.in_water(host.game.camera.global_position)),"live submersion accepted before controlled interval"):return
	Engine.time_scale=.1
	full_air_fixture(host,identity)
	host._advance_oxygen(12.0)
	var authority_air:float=host.profiles[identity]["oxygen"]
	if not check(is_equal_approx(host.game.oxygen,20.0) and is_equal_approx(float(host.profiles["host"]["oxygen"]),20.0) and is_equal_approx(authority_air,20.0) and host.game.health==100 and int(host.profiles[identity]["health"])==100,"exact 12s authoritative air drain without damage host=%s guest=%s" % [host.game.oxygen,authority_air]):return
	# HUD air is delivered by the existing unreliable ordered pose stream.
	# Wait for a distinct real authority sample, not arbitrary render frames.
	print("OXYGEN AUTHORITY submerged host=",host.game.oxygen," guest=",authority_air," guest HUD before sample=",guest.game.oxygen)
	var got_air:bool=await wait_until(func():return guest.game.oxygen<=authority_air+.01 and guest.game.oxygen>0.0 and guest.game.health==100 and guest.local_drown_serial==int(host.drown_serials.get(id,0)),5.0)
	if not check(got_air and host.game.oxygen<25 and guest.game.oxygen<25 and host.game.health==100 and guest.game.health==100,"both drain without damage host=%s authority=%s guest=%s hp=%s/%s" % [host.game.oxygen,host.profiles[identity]["oxygen"],guest.game.oxygen,host.game.health,guest.game.health]):return
	var report:Dictionary=guest.game.lan_capture_profile()
	report["oxygen"]=100.0
	report["drown_timer"]=.99
	var before:float=host.profiles[identity]["oxygen"]
	host._accept_profile(id,report)
	if not check(host.profiles[identity]["oxygen"]==before and host.profiles[identity]["drown_timer"]<.9,"spoof rejected"): return
	host.game.player.position=surface
	guest.game.player.position=surface
	if not check(await wait_until(func():return host_has_pose(host,id,surface,false) and not host.game.in_water(host.game.camera.global_position)),"authority received actual surfaced guest pose"):return
	host._advance_oxygen(4)
	if not check(host.game.oxygen==100 and float(host.profiles[identity]["oxygen"])==100 and host.game.health==100 and int(host.profiles[identity]["health"])==100,"exact authority surface refill"):return
	if not check(await wait_until(func():return guest.game.oxygen==100 and guest.game.health==100 and guest.local_drown_serial==int(host.drown_serials.get(id,0)),5.0) and host.game.health==100,"surface restores"):return
	host.game.player.position=sub
	guest.game.player.position=sub
	if not check(await wait_until(func():return host_has_pose(host,id,sub,true) and host.game.in_water(host.game.camera.global_position)),"authority received submersion before drowning fixture"):return
	full_air_fixture(host,identity)
	host._advance_oxygen(14.0)
	var expected_air:=100.0-14.0*(100.0/15.0)
	if not check(is_equal_approx(host.game.oxygen,expected_air) and is_equal_approx(float(host.profiles[identity]["oxygen"]),expected_air) and host.game.health==100 and guest.game.health==100 and int(host.profiles[identity]["health"])==100,"no early damage after 14s, exact authority still has oxygen"):return
	# Advance the next exact interval immediately, avoiding double-counting
	# wall-clock time between manually injected intervals. +.05 is a margin
	# for binary rounding at the one-second damage boundary, not another tick.
	var old_report:Dictionary=guest.game.lan_capture_profile()
	old_report["drown_ack"]=guest.local_drown_serial
	var serial_before:=int(host.drown_serials.get(id,0))
	host._advance_oxygen(2.05)
	if not check(host.game.oxygen<.01 and float(host.profiles[identity]["oxygen"])<.01 and host.game.health==90 and int(host.profiles[identity]["health"])==90 and int(host.drown_serials.get(id,0))==serial_before+1,"authority exactly one drowning damage"):return
	# Deliberately arrive with the pre-damage real guest pose/ack in flight.
	host._accept_profile(id,old_report)
	if not check(int(host.profiles[identity]["health"])==90,"no stale overwrite before ack"):return
	var damage_received:bool=await wait_until(func():return guest.game.oxygen<.01 and guest.game.health==90 and guest.local_drown_serial==serial_before+1,3.0)
	if not check(damage_received and host.game.health==90 and int(host.profiles[identity]["health"])==90,"exactly one authoritative damage replicated hp=%s/%s guestair=%s" % [host.game.health,guest.game.health,guest.game.oxygen]):return
	# Stop submersion immediately after the first confirmed damage, so a
	# legitimate second one-second drowning tick cannot race the assertion.
	guest.game.player.position=surface
	host.game.player.position=dry
	if not check(await wait_until(func():return host_has_pose(host,id,surface,false)),"surface pose accepted after damage"):return
	if not check(guest.game.health==90 and int(host.profiles[identity]["health"])==90,"no stale overwrite after ack"):return
	# Start the controlled 1s partial refill from zero again after the pose
	# transition; any real transport time spent resurfaced is not simulation.
	var displayed_before:float=guest.game.oxygen
	host.profiles[identity]["oxygen"]=0.0
	host.profiles[identity]["drown_timer"]=0.0
	host._advance_oxygen(1.0)
	var partial:float=host.profiles[identity]["oxygen"]
	if not check(is_equal_approx(partial,25.0) and int(host.profiles[identity]["health"])==90,"exact authority one-second partial refill"):return
	print("OXYGEN AUTHORITY refill guest=",partial," guest HUD before sample=",guest.game.oxygen)
	var refill_received:bool=await wait_until(func():return guest.game.oxygen>=partial-.01 and guest.game.oxygen<70 and absf(float(guest.game.oxygen)-displayed_before)>.01 and guest.game.health==90 and guest.local_drown_serial==int(host.drown_serials.get(id,0)),5.0)
	if not check(refill_received,"partial refill guest=%s authority=%s hp=%s serial=%s/%s last_host_ms=%s" % [guest.game.oxygen,host.profiles[identity]["oxygen"],guest.game.health,guest.local_drown_serial,host.drown_serials.get(id),Time.get_ticks_msec()-guest.last_host_activity_ms]):return
	guest.game.player.position=sub
	if not check(await wait_until(func():return host_has_pose(host,id,sub,true)),"save pose accepted"):return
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
	# Keep the controlled clock through reconnect so loading two real scenes
	# cannot consume the remaining partial air before its checkpoint is tested.
	await close_peer(guest)
	await create_timer(.3,true,false,true).timeout
	guest=peer(false)
	if not check(guest!=null and await wait_ready(guest),"reconnect"): return
	id=guest.multiplayer.get_unique_id()
	if not check(await wait_until(func():return guest.game.oxygen<=saved_air+1 and guest.game.health==90,5.0),"reconnect air and health"): return
	if not check(await wait_until(func():return host_has_pose(host,id,sub,true)),"reconnected submerged head confirmed"):return
	# Return to normal game speed and verify damage/death through the
	# actual running frame clock. Air/HP are fixture values from the
	# original test; no direct call to _apply_drowning/_advance_oxygen.
	Engine.time_scale=1.0
	host.profiles[identity]["oxygen"]=0.0
	host.profiles[identity]["drown_timer"]=0.0
	host.profiles[identity]["health"]=10
	guest.game.health=10
	var death_serial:=int(host.drown_serials.get(id,0))
	var died:bool=await wait_until(func():return guest.local_drown_serial==death_serial+1 and guest.game.health==100 and guest.game.oxygen==100 and guest.game.player.position.distance_to(dry)<.1 and int(host.profiles[identity]["health"])==100,5.0)
	if not check(died and int(host.drown_serials.get(id,0))==death_serial+1 and guest.game.hit_text.begins_with("Você morreu afogado"),"actual normal-speed drowning death/respawn once"):return
	await close_peer(guest)
	await close_peer(host)
	Engine.time_scale=1.0
	print("LAN OXYGEN OK: solo, natural pond, ENet, surface, authority, reconnect, death")
	quit(0)
