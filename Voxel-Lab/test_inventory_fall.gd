extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var prefix:String
var count:=0
func _initialize() -> void: run.call_deferred()
func check(ok:bool,msg:String) -> bool:
	if ok: return true
	printerr("INVENTORY FALL FAIL: "+msg)
	quit(1)
	return false
func peer(hosting:bool) -> Node:
	count+=1
	var game:Node=load("res://lab.tscn").instantiate()
	game.name="FallWorld"+str(count)
	# Simulate different computers: each peer owns an independent physics world.
	# Otherwise the host-side clone of the guest collides with the guest body.
	var view:=SubViewport.new()
	view.name="FallView"+str(count)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	view.add_child(game)
	game.set_physics_process(false)
	game.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),game.get_path())
	var session:=LAN.new()
	session.name="LAN"
	game.add_child(session)
	game.lan=session
	if not session.start(game,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","Fall"): return null
	return session
func close_peer(session:Node) -> void:
	session.set_process(false)
	if is_instance_valid(session.discovery): session.discovery.stop_advertising()
	session.multiplayer.multiplayer_peer.close()
	session.game.get_parent().queue_free()
	await process_frame
func wait_ready(session:Node) -> bool:
	for i in range(100):
		if session.ready_for_play: return true
		await create_timer(.1).timeout
	return false
func key(code:Key,pressed:bool) -> void:
	var e:=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	Input.parse_input_event(e)
	await process_frame
func run() -> void:
	# Match the game’s normal frame cadence while both real ENet peers run here.
	Engine.max_fps=60
	prefix="user://fall_ci_"+STORE.token()
	var host:=peer(true)
	var guest:=peer(false)
	if not check(host!=null and guest!=null and await wait_ready(guest),"actual ENet joined"): return
	var id:int=guest.multiplayer.get_unique_id()
	var identity:String=host.participants[id]
	var x:=4
	var z:=2
	var floor_y:=float(guest.game.height_at(x,z))+1.0
	var drop:=Vector3(float(x)+.5,floor_y+7.0,float(z)+.5)
	guest.game.player.position=drop
	guest.game.player.velocity=Vector3.ZERO
	guest.game.fall_tracking=false
	guest.game.edge_anchor=false
	guest.game.health=100
	# The fixture teleports from spawn, where initial bodies may overlap.
	# Let the real host accept the airborne pose and send a fresh zero-contact
	# snapshot before starting gravity; do not confuse a stale spawn impulse
	# with keyboard motion while the inventory is open.
	var settled:=false
	var clear_samples:=0
	for i in range(40):
		await create_timer(.1).timeout
		if Vector3(host.positions[id]).distance_to(drop)<.01 and Vector3(host.contact_forces.get(id,Vector3.ZERO))==Vector3.ZERO and guest.game.lan_contact_target==Vector3.ZERO:
			clear_samples+=1
			if clear_samples>=3:
				settled=true
				break
		else:
			clear_samples=0
	if not check(settled,"host accepted isolated airborne pose; fresh contact cleared"): return
	guest.game.set_physics_process(true)
	await create_timer(.13).timeout
	var before:float=guest.game.player.position.y
	if not check(before<drop.y and before>floor_y+5.0,"fall started before inventory"): return
	var e:=InputEventKey.new()
	e.keycode=KEY_E
	e.physical_keycode=KEY_E
	e.pressed=true
	guest.game._unhandled_input(e)
	if not check(guest.game.inventory_open,"E opened inventory while falling"): return
	await key(KEY_W,true)
	await key(KEY_SPACE,true)
	await create_timer(.6).timeout
	var after:Vector3=guest.game.player.position
	if not check(after.y<before-.4,"LAN inventory must not freeze gravity: before %.2f after %.2f" % [before,after.y]): return
	if not check(absf(after.x-drop.x)<.1 and absf(after.z-drop.z)<.1,"UI blocks horizontal movement despite held W"): return
	var remote:Vector3=host.positions[id]
	if not check(remote.y<before-.2 and remote.distance_to(after)<2.0,"host sees falling rather than floating"): return
	for i in range(60):
		if guest.game.player.is_on_floor(): break
		await create_timer(.05).timeout
	if not check(guest.game.player.is_on_floor() and guest.game.inventory_open and absf(guest.game.player.position.y-floor_y)<.1,"landed while E stays open"): return
	if not check(guest.game.health==60,"seven-block fall damage applied exactly once: "+str(guest.game.health)): return
	await create_timer(.35).timeout
	if not check(guest.game.player.is_on_floor() and guest.game.health==60 and int(host.profiles[identity]["health"])==60 and absf(host.positions[id].y-floor_y)<.15,"held Space did not jump, repeated damage absent, host sees landing"): return
	await key(KEY_W,false)
	await key(KEY_SPACE,false)
	guest.game.set_inventory(false)
	# Solo still pauses when E is open; the LAN fix does not change that.
	var solo:Node=load("res://lab.tscn").instantiate()
	root.add_child(solo)
	solo.player.position=drop+Vector3(5,0,0)
	solo.player.velocity=Vector3.ZERO
	solo.set_inventory(true)
	var solo_before:Vector3=solo.player.position
	await create_timer(.35).timeout
	if not check(solo.player.position.is_equal_approx(solo_before),"solo inventory intentional pause preserved"): return
	solo.queue_free()
	await close_peer(guest)
	await close_peer(host)
	print("INVENTORY FALL OK: real LAN guest E midair, gravity, no movement/jump, landing damage, host pose/health, solo pause")
	quit(0)
