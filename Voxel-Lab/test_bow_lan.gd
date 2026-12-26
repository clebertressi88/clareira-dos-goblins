extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var n:=0
var errors:=0
var prefix:String
var views:Array[SubViewport]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("BOW LAN FAIL: "+msg)
	else:print("BOW LAN OK: "+msg)
	return ok
func scene()->Node:
	n+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="BowLAN"+str(n)
	var view:=SubViewport.new()
	view.name="BowLANView"+str(n)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	views.append(view)
	view.add_child(g)
	g.set_physics_process(false)
	g.goblin_health=0
	g.mob_manager.population_tick=-100.0
	for id:int in g.mob_manager.creatures.keys():g.mob_manager.remove_creature(id)
	return g
func peer(host:bool)->Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest"+str(n)+".json","BowLAN"):return null
	return s
func wait_for(pred:Callable)->bool:
	for i in range(180):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func flat(g:Node)->Vector3:
	for x in range(-12,12):
		for z in range(-12,12):
			var p:Vector3=g.dry_spawn_column(x,z)
			var q:Vector3=g.dry_spawn_column(x+3,z)
			if p.is_finite() and q.is_finite() and absf(p.y-q.y)<.1 and g.lan_mob_clear_path(p+Vector3.UP,q+Vector3.UP*.5):return p
	return Vector3.INF
func grant(host:Node,id:int,arrows:int,uses:int)->void:
	host._give_ground_tool(id,55,uses,1)
	host._stock_add(id,56,arrows)
	host._send_stock(id);host._send_tools(id)

func advance(host:Node)->void:
	for i in range(50):
		await physics_frame
		host._advance_bow_authority(1.0/60)

func run()->void:
	Engine.max_fps=60
	prefix="user://bow_lan_"+STORE.token()
	var host:=peer(true);var guest:=peer(false);var other:=peer(false)
	if host==null or guest==null or other==null:check(false,"LAN start");quit(1);return
	if not check(await wait_for(func():return guest.ready_for_play and other.ready_for_play and host.participants.size()==3),"three real ENet peers"):quit(1);return
	host.set_physics_process(false)
	var hg:Node=host.game;var gg:Node=guest.game;var og:Node=other.game
	var p:=Vector3(.5,20,3.5)
	hg.player.position=Vector3(8.5,20,3.5);gg.player.position=p;og.player.position=Vector3(.5,20,-2.5)
	var gid:int=guest.multiplayer.get_unique_id();var oid:int=other.multiplayer.get_unique_id()
	for x in range(-1,10):
		for z in range(-5,6):hg.changes[Vector3i(x,19,z)]=3
	hg.rebuild_around(Vector3i(0,19,0))
	if not check(await wait_for(func():return host.positions.has(gid) and host.positions.has(oid) and host.positions[gid].distance_to(p)<.1 and host.positions[oid].distance_to(og.player.position)<.1),"authoritative positions"):quit(1);return
	grant(host,gid,5,4)
	if not check(await wait_for(func():return gg.stock(55)==1 and gg.stock(56)==5),"bow and ammo synchronized"):quit(1);return
	gg.assign_slot(1,55)
	if not check(await wait_for(func():return host._selected_source(gid,55)==1),"selected real bow token"):quit(1);return
	gg.player.rotation.y=0;gg.look_pitch=0
	guest.request_bow_fire(0,1.7)
	await create_timer(.2).timeout
	check(host.inventories[gid].get(56)==5,"invalid aim not debited")
	var initial:int=host.profiles[host.participants[oid]].health
	check(gg.launch_bow(gg.player.position,Vector3.FORWARD),"guest launches via gameplay")
	if not check(await wait_for(func():return host.bow_shots.size()==1 and gg.lan_bow_visuals.size()==1 and og.lan_bow_visuals.size()==1),"host and both guests see projectile"):quit(1);return
	gg.launch_bow(gg.player.position,Vector3.FORWARD)
	await create_timer(.1).timeout
	check(host.inventories[gid].get(56)==4,"one ammo debit and cooldown")
	await advance(host)
	check(host.profiles[host.participants[oid]].health==initial and host.bow_shots.is_empty(),"PvP off absorbs arrow without player damage")
	check(await wait_for(func():return og.lan_bow_visuals.is_empty()),"replicated projectile removal")
	host.set_pvp_enabled(true);await create_timer(.8).timeout
	gg.launch_bow(gg.player.position,Vector3.FORWARD)
	await wait_for(func():return host.bow_shots.size()==1)
	await advance(host)
	check(host.profiles[host.participants[oid]].health==initial-28,"PvP enabled authority applies 28 damage")
	await create_timer(.8).timeout
	hg.changes[Vector3i(0,21,1)]=3;hg.rebuild_around(Vector3i(0,21,1))
	await physics_frame
	gg.launch_bow(gg.player.position,Vector3.FORWARD)
	await wait_for(func():return host.bow_shots.size()==1)
	await advance(host)
	check(host.profiles[host.participants[oid]].health==initial-28,"solid wall blocks shot")
	await create_timer(.8).timeout
	hg.changes[Vector3i(0,21,1)]=0;hg.rebuild_around(Vector3i(0,21,1))
	await physics_frame
	var w:CharacterBody3D=hg.mob_manager.create_creature("wolf",Vector3(.5,20,.5))
	var wid:int=w.get_meta("creature_id")
	gg.look_pitch=-.33
	gg.launch_bow(gg.player.position,Vector3.FORWARD)
	await wait_for(func():return host.bow_shots.size()==1)
	await advance(host)
	check(hg.mob_manager.creatures[wid].hp==42,"wolf receives authority 28 damage")
	check(host.inventories[gid].get(55,0)==0 and host.inventories[gid].get(56,0)==1,"last bow use breaks, exact ammo remains")
	check(await wait_for(func():return gg.stock(55)==0 and gg.stock(56)==1),"guest stock agrees")
	# Integrated shield + bow: the ranged hit must use the same authority
	# reduction as melee, not bypass blocking or spend more than one use.
	hg.mob_manager.remove_creature(wid)
	host._give_ground_tool(gid,55,1,1);host._send_stock(gid);host._send_tools(gid)
	host._give_ground_tool(oid,54,2,1);host._send_stock(oid);host._send_tools(oid)
	check(await wait_for(func():return gg.stock(55)==1 and og.stock(54)==1),"new bow and shield replicated")
	gg.assign_slot(1,55);og.assign_slot(1,54);og.player.rotation.y=PI;gg.look_pitch=0
	check(await wait_for(func():return host._selected_source(gid,55)==1 and host._selected_source(oid,54)==1 and absf(float(host.rotations[oid])-PI)<.02),"shield frontal stance is at authoritative angle")
	var right:=InputEventMouseButton.new();right.button_index=MOUSE_BUTTON_RIGHT;right.pressed=true;Input.parse_input_event(right)
	check(await wait_for(func():return host._shield_active(oid)),"shield active by actual right-button pose")
	await create_timer(.8).timeout
	check(gg.launch_bow(gg.player.position,Vector3.FORWARD),"arrow launched at shield")
	check(await wait_for(func():return host.bow_shots.size()==1),"shield test projectile accepted")
	# Sample immediately before the impact step, rather than counting
	# background hunger regeneration during flight or cooldown as damage.
	var before_shield:int=host.profiles[host.participants[oid]].health
	for i in range(50):
		await physics_frame
		if host.bow_shots.is_empty():break
		before_shield=int(host.profiles[host.participants[oid]].health)
		host._advance_bow_authority(1.0/60)
		if host.bow_shots.is_empty():break
	check(host.bow_shots.is_empty() and host.profiles[host.participants[oid]].health==before_shield-9 and STORE.tools_from_rows(host.profiles[host.participants[oid]].get("tools",[])).get(54,[])==[1],"arrow 28 -> 9 front shield, exactly one wear")
	check(await wait_for(func():return gg.stock(55)==0 and gg.stock(56)==0 and og.tool_remaining(54)==1),"combined final stock and shield durability synchronized")
	right.pressed=false;Input.parse_input_event(right)
	guest.set_process(false);other.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();other.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	print("BOW LAN ERRORS ",errors);quit(1 if errors else 0)
