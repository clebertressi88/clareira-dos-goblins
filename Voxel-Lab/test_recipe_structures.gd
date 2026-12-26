extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var n:=0
var errors:=0
var prefix:String
var views:Array[SubViewport]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("RECIPE STRUCTURES FAIL: "+msg)
	else:print("RECIPE STRUCTURES OK: "+msg)
	return ok
func scene()->Node:
	n+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="RecipeStructures"+str(n)
	var view:=SubViewport.new()
	view.name="RecipeStructuresView"+str(n)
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
func peer(host:bool,identity:int=-1)->Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest"+str(n if identity<0 else identity)+".json","RecipeStructures"):return null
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
func run()->void:
	Engine.max_fps=60
	prefix="user://recipe_structures_"+STORE.token()
	var host:=peer(true);var guest:=peer(false);var other:=peer(false)
	if host==null or guest==null or other==null:check(false,"LAN start");quit(1);return
	if not check(await wait_for(func():return guest.ready_for_play and other.ready_for_play and host.participants.size()==3),"3 peers ready"):quit(1);return
	host.set_physics_process(false)
	var hg:Node=host.game;var gg:Node=guest.game;var og:Node=other.game
	var gid:int=guest.multiplayer.get_unique_id();var oid:int=other.multiplayer.get_unique_id()
	hg.player.position=Vector3(4.5,20,2.5);gg.player.position=Vector3(.5,20,2.5);og.player.position=Vector3(-4.5,20,2.5)
	if not check(await wait_for(func():return host.positions.has(gid) and host.positions[gid].distance_to(gg.player.position)<.1),"placement reach"):quit(1);return
	host._stock_add(gid,29,3);host._stock_add(gid,35,4);host._send_stock(gid)
	if not check(await wait_for(func():return gg.stock(29)==3 and gg.stock(35)==4),"crafted structures synced"):quit(1);return
	gg.assign_slot(1,29)
	await wait_for(func():return host._selected_source(gid,29)==1)
	await create_timer(.2).timeout
	var ladder:=Vector3i(0,20,0);var stairs:=Vector3i(2,20,0)
	guest.request_block(true,ladder,29)
	check(await wait_for(func():return hg.block_at(ladder)==29 and gg.block_at(ladder)==29 and og.block_at(ladder)==29),"guest places ladder replicated to all")
	check(gg.ladder_near_position(Vector3(.5,20,.5)),"ladder recognized by movement")
	gg.assign_slot(2,35)
	await wait_for(func():return host._selected_source(gid,35)==2)
	await create_timer(.2).timeout
	guest.request_block(true,stairs,35)
	check(await wait_for(func():return hg.block_at(stairs)==35 and gg.block_at(stairs)==35 and og.block_at(stairs)==35),"guest places stairs replicated to all")
	check(host.orientations.has(ladder) and host.orientations.has(stairs),"orientation authority recorded")
	await physics_frame
	var ray:=PhysicsRayQueryParameters3D.create(Vector3(2.5,22,.5),Vector3(2.5,19,.5),1)
	var hit:Dictionary=hg.get_world_3d().direct_space_state.intersect_ray(ray)
	check(not hit.is_empty() and hit.position.y>20.1 and hit.position.y<=21.01,"stairs have terrain collider")
	check(host._give_ground_tool(gid,55,7,1),"bow fixture exact wear")
	host._stock_add(gid,56,4);host._send_stock(gid);host._send_tools(gid)
	await wait_for(func():return gg.stock(55)==1 and gg.stock(56)==4)
	var identity:String=host.participants[gid]
	check(host.save_now(),"valid atomic host save")
	var saved:=STORE.load_recovery(prefix+"_host.json")
	check(not saved.is_empty(),"saved world reload validates")
	guest.set_process(false);guest.multiplayer.multiplayer_peer.close();gg.queue_free()
	if not check(await wait_for(func():return not host.participants.has(gid)),"guest disconnect"):quit(1);return
	var resumed:=peer(false,2)
	if resumed==null or not check(await wait_for(func():return resumed.ready_for_play),"guest reconnect same installation"):quit(1);return
	var new_id:int=resumed.multiplayer.get_unique_id()
	check(host.participants[new_id]==identity and resumed.game.stock(29)==2 and resumed.game.stock(35)==3 and resumed.game.stock(55)==1 and resumed.game.stock(56)==4 and resumed.game.tool_remaining(55)==7,"reconnect preserves inventory and exact bow wear")
	check(resumed.game.block_at(ladder)==29 and resumed.game.block_at(stairs)==35,"rejoin preserves oriented structures")
	resumed.set_process(false);other.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	resumed.multiplayer.multiplayer_peer.close();other.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	print("RECIPE STRUCTURES ERRORS ",errors);quit(1 if errors else 0)
