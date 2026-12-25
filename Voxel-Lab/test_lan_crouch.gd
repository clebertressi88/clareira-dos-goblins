extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("LAN CROUCH FAIL: "+why); quit(1)
	return ok
func wait_for(test: Callable,seconds:=10.0) -> bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func key(value: Key,pressed: bool) -> void:
	var event:=InputEventKey.new()
	event.keycode=value
	event.physical_keycode=value
	event.pressed=pressed
	Input.parse_input_event(event)
func remote_scale(lan:Node,id:int) -> float:
	if not lan.avatars.has(id): return -1.0
	return lan.avatars[id].get_node("PlayerVisual").scale.y
# Test-only barriers share the project's .godot directory, keyed by the fresh
# host world and unique ENet guest peer. Never drive avatar state through these.
# Both real clients must witness each phase before either releases/exits.
func phase_marker(lan:Node,guest_id:int,phase:String,host:bool) -> String:
	return "res://.godot/crouch-%s-%d-%s-%s" % [lan.world_id,guest_id,phase,"host" if host else "guest"]
func phase_barrier(lan:Node,guest_id:int,phase:String,host:bool) -> bool:
	var own:=FileAccess.open(phase_marker(lan,guest_id,phase,host),FileAccess.WRITE)
	if own==null: return false
	own.store_string(phase)
	own.close()
	return await wait_for(func(): return FileAccess.file_exists(phase_marker(lan,guest_id,phase,not host)),12)
func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var solo:=args.is_empty()
	var host:=not solo and args[0]=="--lan-host"
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var lan:Node=game.lan if not solo else null
	var floor_cell:=Vector3i(1,18,1) if host or solo else Vector3i(3,18,1)
	var floor2:=Vector3i(3,18,1) if host else Vector3i(1,18,1)
	if solo:
		game.changes[floor_cell]=game.STONE
		game.rebuild_around(floor_cell)
	else:
		if not check(await wait_for(func(): return lan.ready_for_play and (lan.participants.size()==2 if host else lan.avatars.has(1)),20),"real peers admitted"): return
		if host:
			var guest_id:=0
			for id:int in lan.participants:
				if id!=1: guest_id=id
			for cell in [floor_cell,floor2]:
				lan._apply_block(cell,game.STONE,0,0,0)
				lan._commit_block.rpc_id(guest_id,cell,game.STONE,0,0,0)
		else:
			if not check(await wait_for(func(): return game.block_at(floor_cell)==game.STONE),"host-issued floor fixture"): return
	game.player.position=Vector3(floor_cell)+Vector3(.5,1.05,.5)
	game.player.velocity=Vector3.ZERO
	game.set_physics_process(true)
	game.menu_open=false
	game.inventory_open=false
	game.command_open=false
	if not check(await wait_for(func(): return game.player.is_on_floor(),5),"player grounded on genuine collider"): return
	var capsule:CollisionShape3D=game.player.get_child(0)
	var height:float=capsule.shape.height
	key(KEY_SHIFT,true)
	if not check(await wait_for(func(): return game.lan_crouching,4),"real Shift activates existing grounded movement"): return
	if not check(await wait_for(func(): return game.camera.position.y<1.39),"existing camera lowers"): return
	if not check(is_equal_approx(capsule.shape.height,height),"local capsule unchanged"): return
	if solo:
		key(KEY_SHIFT,false)
		if not check(await wait_for(func(): return not game.lan_crouching),"release Shift stands"): return
		# Real water cell makes Shift dive, never report a crouch.
		game.set_physics_process(false)
		var water:=floor_cell+Vector3i.UP
		game.flooded[water]=true
		game.water_level[water]=0
		game.changes[water]=game.AIR
		game.player.position=Vector3(water)+Vector3(.5,.1,.5)
		if not check(game.in_water(game.player.position+Vector3(0,.15,0)) and not game.lan_crouch_pose_valid(game.player.position),"host geometry rejects submerged feet"): return
		game.set_physics_process(true)
		key(KEY_SHIFT,true)
		await create_timer(.25).timeout
		if not check(not game.lan_crouching,"real Shift underwater is diving, not crouch"): return
		key(KEY_SHIFT,false)
		game.set_physics_process(false)
		if not check(not game.lan_crouch_pose_valid(Vector3(5.5,22.0,5.5)),"air pose rejected"): return
		var manager:=LAN.new()
		root.add_child(manager)
		manager.game=game
		if not check(not manager._valid_crouch_report(Vector3(floor_cell)+Vector3(.5,1.015,.5),1),"numeric forged crouch rejected"): return
		manager._update_avatar(99,Vector3.ZERO,0.0,1,"Teste",false)
		manager._advance_avatars(.1)
		manager._update_avatar(99,Vector3.ZERO,0.0,1,"Teste",true)
		manager._advance_avatars(.04)
		var avatar:Node=manager.avatars[99]
		if not check(remote_scale(manager,99)<1.0 and remote_scale(manager,99)>.9,"remote smooth intermediate height"): return
		manager._advance_avatars(.3)
		if not check(is_equal_approx(remote_scale(manager,99),.9) and is_equal_approx(avatar.get_child(0).shape.height,1.65),"remote visual crouch, fixed full capsule"): return
		# A normal repeated network pose must not reset the name above the
		# crouched visual between _advance_avatars frames (bed integration).
		manager._update_avatar(99,Vector3.ZERO,0.0,1,"Teste",true)
		if not check(is_equal_approx(avatar.get_node("PlayerLabel").position.y,2.08-.10*1.75),"crouched label stays anchored immediately after new pose"): return
		manager._update_avatar(99,Vector3.ZERO,0.0,1,"Teste",false)
		manager._advance_avatars(.2)
		if not check(is_equal_approx(remote_scale(manager,99),1.0),"remote animated stand"): return
		print("CROUCH SOLO OK: real Shift ground, camera, local/remote capsule, water/air rejection, smooth visual, strict bool")
		quit(0); return
	var other:=1
	if host:
		for id:int in lan.participants:
			if id!=1: other=id
	if not check(await wait_for(func(): return remote_scale(lan,other)>0.0 and remote_scale(lan,other)<.91,12),"other peer visibly crouches"): return
	var remote:Node=lan.avatars[other]
	if not check(is_equal_approx(remote.get_child(0).shape.height,1.65) and remote.get_node("PlayerLabel").position.y<2.0,"remote capsule fixed and label follows"): return
	if host:
		if not check(bool(lan.crouch_states.get(other,false)) and bool(lan.crouch_states.get(1,false)),"server accepted actual grounded crouch for both"): return
		if not check(lan.save_now(),"host save while crouched"): return
		var stored:Dictionary=STORE.load_recovery(LAN.HOST_SAVE,false).get("data",{})
		for record:Dictionary in stored.get("profiles",{}).values():
			if not check(not record.has("crouching") and record["pose"].size()==5,"cosmetic never persisted"): return
	var guest_id:int=other if host else lan.multiplayer.get_unique_id()
	if not check(await phase_barrier(lan,guest_id,"crouched",host),"both peers observed real crouch before release"): return
	await create_timer(1.0).timeout
	key(KEY_SHIFT,false)
	if not check(await wait_for(func(): return not game.lan_crouching),"local stands after Shift"): return
	if not check(await wait_for(func(): return remote_scale(lan,other)>.99,8),"other peer visibly stands"): return
	if not check(await phase_barrier(lan,guest_id,"standing",host),"both peers observed real stand before exit"): return
	if host: await create_timer(2.0).timeout
	else: await create_timer(.8).timeout
	print("CROUCH LAN OK: "+("host" if host else "guest")+" true Shift, bidirectional smooth crouch/stand, collider fixed")
	quit(0)
