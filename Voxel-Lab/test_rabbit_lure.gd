extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("LURE FAIL: "+msg)
	else:print("LURE OK: "+msg)
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="LureHost" if hosting else "LureGuest"
	root.add_child(g)
	g.set_physics_process(false)
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s)
	g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","LureTest"):return null
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func find_pair(g:Node)->Array:
	for x in range(-5,6):
		for z in range(-5,6):
			var a:Vector3=g.dry_spawn_column(x,z)
			var b:Vector3=g.dry_spawn_column(x+3,z)
			if a.is_finite() and b.is_finite() and absf(a.y-b.y)<.1 and g.lan_mob_clear_path(a+Vector3.UP,b+Vector3.UP*.35):return [a,b]
	return []
func aim(g:Node,pos:Vector3)->void:
	g.camera.look_at(pos+Vector3.UP*.35,Vector3.UP)
func settle()->void:
	await physics_frame
	await process_frame
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	await settle()
	var pair:=find_pair(g)
	if pair.is_empty():check(false,"flat test positions");quit(1);return
	g.player.position=pair[0]
	var m:Node=g.mob_manager
	for id:int in m.creatures.keys():m.remove_creature(id)
	m.population_tick=-100.0
	g.goblin_health=0
	var rabbit:Node=m.create_creature("rabbit",pair[1])
	var id:int=rabbit.get_meta("creature_id")
	g.change_stock(45,3)
	g.assign_slot(1,45);g.selected=1
	await settle()
	aim(g,rabbit.position)
	await settle()
	check(g.try_carrot_lure() and int(m.creatures[id].get("lure_peer",0))==1 and g.stock(45)==3,"solo camera ray interaction preserves carrot")
	var start:float=rabbit.position.distance_to(g.player.position)
	for i in range(40):
		await physics_frame
		m.advance(1.0/60.0)
	check(rabbit.position.distance_to(g.player.position)<start-.3,"physical follow without teleport")
	for i in range(100):
		await physics_frame
		m.advance(1.0/60.0)
	check(rabbit.position.distance_to(g.player.position)>.9,"stops at personal space")
	g.selected=2
	await physics_frame;m.advance(1.0/60.0)
	check(not m.creatures[id].has("lure_peer"),"switch item releases")
	g.selected=1;g.camera.rotation.x=1.2
	check(not g.try_carrot_lure(),"empty aim does not intercept food")
	g.hunger=50.0
	check(g.eat_carrot() and g.stock(45)==2,"ordinary carrot consumption still works")
	g.queue_free();await process_frame
	prefix="user://rabbit_lure_"+STORE.token()
	var host:=peer(true);var guest:=peer(false)
	if host==null or guest==null:check(false,"LAN boot");quit(1);return
	check(await wait_ready(guest),"real ENet ready")
	var guest_id:int=guest.multiplayer.get_unique_id()
	var hg:Node=host.game;var gg:Node=guest.game
	host.set_physics_process(false)
	hg.goblin_health=0
	var hm:Node=hg.mob_manager
	for rid:int in hm.creatures.keys():hm.remove_creature(rid)
	hm.population_tick=-100.0
	pair=find_pair(hg)
	if pair.is_empty():check(false,"LAN spawn");quit(1);return
	gg.player.position=pair[0];hg.player.position=Vector3(pair[0])+Vector3(0,0,5)
	host.inventories[guest_id][45]=3
	host.profiles[host.participants[guest_id]]["inventory"]=STORE.inventory_rows(host.inventories[guest_id])
	host._send_stock(guest_id)
	await create_timer(.3).timeout
	gg.assign_slot(1,45);gg.selected=1
	await create_timer(.5).timeout
	var r:Node=hm.create_creature("rabbit",pair[1])
	var rid:int=r.get_meta("creature_id")
	await create_timer(.5).timeout
	var gm:Node=gg.mob_manager
	var present:bool=gm.creatures.has(rid)
	print("LURE PROBE at .5s present=",present," host row=",hg.lan_mob_rows()[1]," guest IDs=",gm.creatures.keys()," age=",gg.lan_mob_snapshot_age," ready=",guest.ready_for_play," host pose timer=",host.pose_timer," guest pos=",gg.player.position)
	check(present,"remote rabbit replicated")
	if not present:
		var started:=Time.get_ticks_msec()
		for i in range(50):
			if gm.creatures.has(rid):break
			await create_timer(.1).timeout
		print("LURE PROBE later present=",gm.creatures.has(rid)," waited_ms=",Time.get_ticks_msec()-started," host row=",hg.lan_mob_rows()[1]," guest IDs=",gm.creatures.keys()," age=",gg.lan_mob_snapshot_age)
		quit(1);return
	aim(gg,gm.creatures[rid]["body"].position)
	await settle()
	gg.lan_right_click(false)
	await create_timer(.4).timeout
	check(int(hm.creatures[rid].get("lure_peer",0))==guest_id and gg.stock(45)==3,"guest right-click authoritative lure, no carrot consumed")
	start=r.position.distance_to(gg.player.position)
	for i in range(50):
		await physics_frame
		hm.advance(1.0/60.0,{1:hg.player.position,guest_id:gg.player.position})
	check(r.position.distance_to(gg.player.position)<start-.3,"LAN rabbit follows guest not host")
	check(not host._apply_rabbit_lure(1,rid),"unarmed host cannot steal follower")
	gg.selected=2
	await create_timer(.35).timeout
	await physics_frame;hm.advance(1.0/60.0,{1:hg.player.position,guest_id:gg.player.position})
	check(not hm.creatures[rid].has("lure_peer"),"guest switch releases")
	# Relure, then losing the guest from the authoritative targets must release.
	gg.selected=1
	await create_timer(.35).timeout
	check(host._apply_rabbit_lure(guest_id,rid),"guest can invite again")
	await physics_frame;hm.advance(1.0/60.0,{1:hg.player.position})
	check(not hm.creatures[rid].has("lure_peer"),"guest absent from active targets releases")
	# A missing selection, a wolf, and a remote out-of-reach creature are refused.
	check(not hm.invite_rabbit(rid,guest_id,r.position+Vector3(20,0,0)),"distant request refused")
	var wolf:Node=hm.create_creature("wolf",r.position+Vector3(16,0,0))
	if wolf!=null:check(not hm.invite_rabbit(int(wolf.get_meta("creature_id")),guest_id,wolf.position),"wolf cannot be lured")
	host.set_process(false);guest.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	guest.game.queue_free();host.game.queue_free()
	await process_frame
	print("LURE TEST ERRORS ",errors)
	quit(1 if errors else 0)
