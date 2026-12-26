extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const SOLO=preload("res://solo_store.gd")
const SUPPORT:=Vector3i(4,20,4)
const GROUND:=Vector3i(7,20,7)
var failures:=0
var prefix:String
var views:Array[SubViewport]=[]
var seq:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,what:String)->void:
	if ok:print("WALL SIGN OK: ",what)
	else:failures+=1;printerr("WALL SIGN FAIL: ",what)
func game()->Node:
	seq+=1
	var v:=SubViewport.new();v.name="SignView"+str(seq);v.own_world_3d=true;v.size=Vector2i(640,360)
	root.add_child(v);views.append(v)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="SignWorld"+str(seq);v.add_child(g);g.set_physics_process(false)
	return g
func field(g:Node)->void:
	for x in range(0,10):
		for z in range(0,10):
			g.changes[Vector3i(x,19,z)]=3
			for y in [20,21,22]:g.changes[Vector3i(x,y,z)]=0
	g.changes[SUPPORT]=10
	g.rebuild_around(SUPPORT,5)
func peer(host:bool)->Node:
	var g:=game();g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json",("Host" if host else "Guest")):return null
	s.set_physics_process(false)
	return s
func close_peer(s:Node)->void:
	s.set_process(false)
	if is_instance_valid(s.discovery):s.discovery.stop_advertising()
	s.multiplayer.multiplayer_peer.close()
	s.game.get_parent().queue_free()
	await process_frame
func until(fn:Callable,seconds:=10.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if fn.call():return true
		await create_timer(.1).timeout
	return fn.call()
func geometry(g:Node,mount:int)->bool:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces:int=g.append_structure_mesh(st,Vector3i.ZERO,57,mount,false)
	var mesh:Mesh=st.commit()
	var box:=mesh.get_aabb()
	if mount==4:return false
	if mount<4:return faces==12 and box.position.y<.001 and box.end.y>.98
	var n:=Vector3(STORE.torch_normal(mount))
	var outward:float=box.size.dot(n.abs())
	var backing:=box.position.dot(n) if n.x+n.z>0 else box.end.dot(n)
	var wall_edge:=0.0 if n.x+n.z>0 else -1.0
	return faces==6 and absf(outward-.108)<.005 and absf(backing-wall_edge-.002)<.003 and absf(box.position.y-.325)<.001
func ray_ok(g:Node,p:Vector3i,mount:int)->bool:
	var n:=Vector3(STORE.torch_normal(mount))
	var wall:=Vector3(p)+Vector3(.5,.5,.5)-n*.5
	var query:=PhysicsRayQueryParameters3D.create(wall+n*1.3,wall-n*.1,1,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():return false
	var at:Vector3=hit["position"];var normal:Vector3=hit["normal"]
	return absf((at-wall).dot(n)-.11)<.015 and normal.dot(n)>.95
func label_ok(g:Node,p:Vector3i,mount:int,text:String)->bool:
	if not g.sign_nodes.has(p):return false
	var l:Label3D=g.sign_nodes[p]
	var n:=Vector3(STORE.torch_normal(mount))
	var wall:=Vector3(p)+Vector3(.5,.5,.5)-n*.5
	return l.text==text and absf((l.position-wall).dot(n)-.117)<.004 and l.basis.z.dot(n)>.95 and not l.no_depth_test
func stock_drops(s:Node)->int:
	var n:=0
	for r:Dictionary in s.ground_drops.values():
		if r["kind"]==57:n+=int(r["amount"])
	return n
func run()->void:
	Engine.max_fps=60
	var g:=game();await process_frame;field(g)
	g.player.position=Vector3(8.5,20,4.5)
	g.change_stock(57,6)
	check(geometry(g,0),"legacy ground sign retains both post and panel")
	for mount in range(5,9):
		var n:=STORE.torch_normal(mount)
		var p:=SUPPORT+n
		var hit:=Vector3(SUPPORT)+Vector3(.5,.5,.5)+Vector3(n)*.5
		check(g.placement_mount(57,hit,Vector3(n))==mount and g.build_target(hit,Vector3(n))==p,"real face maps to wall mounting "+str(mount))
		check(g.place_block(p,57,mount) and g.structure_orientation[p]==mount,"solo wall sign placed "+str(mount))
		check(geometry(g,mount),"single postless panel flush to face "+str(mount))
		check(g.set_sign_text(p,"Parede "+str(mount)),"solo text set")
		await physics_frame;await physics_frame
		g.advance_signs(.7)
		check(ray_ok(g,p,mount) and label_ok(g,p,mount,"Parede "+str(mount)),"actual ray collider + outward label "+str(mount))
	check(g.place_block(GROUND,57,4) and int(g.structure_orientation[GROUND])<=3,"ground still has upright support")
	check(not g.place_block(Vector3i(9,21,9),57,5) and g.stock(57)==1,"unsupported wall refuses without debit")
	check(g.save_lab(),"solo save")
	var saved:=SOLO.read_valid(g.active_save_path(),false)
	check(not saved.is_empty(),"new orientations valid solo")
	var bad:=saved.duplicate(true)
	for row:Array in bad["structure_orientation"]:
		if int(row[3])==5:row[3]=4
	check(not SOLO.valid_data(bad,false),"invalid sign orientation rejected")
	var path:String=g.active_save_path()
	g.get_parent().queue_free();await process_frame
	root.set_meta("reino_world_boot_args",PackedStringArray(["--classico"]))
	g=game();g.player.position=Vector3(8.5,20,4.5);g.ensure_near(g.player.position)
	for mount in range(5,9):
		var p:=SUPPORT+STORE.torch_normal(mount)
		check(int(g.structure_orientation.get(p,-1))==mount and g.sign_texts.get(p)=="Parede "+str(mount),"solo reopen text+wall orientation "+str(mount))
	check(g.dig_block(SUPPORT,true)==10,"solo backing block broken")
	var solo_drops:=0
	for id:int in g.drop_kinds:
		if g.drop_kinds[id]==57:solo_drops+=g.drop_amount(id)
	check(solo_drops==4 and not g.sign_texts.has(SUPPORT+Vector3i.RIGHT) and g.block_at(GROUND)==57,"detaches all four, one each, old ground unchanged")
	check(g.save_lab() and not SOLO.read_valid(path,false).is_empty(),"detached save valid")
	g.get_parent().queue_free();await process_frame
	prefix="user://wall-sign-"+STORE.token()
	var host:=peer(true);var guest:=peer(false)
	check(host!=null and guest!=null and await until(func():return guest.ready_for_play),"real ENet host plus guest")
	if host==null or guest==null or not guest.ready_for_play:quit(1);return
	var id:int=guest.multiplayer.get_unique_id()
	field(host.game);field(guest.game)
	host.game.player.position=Vector3(8.5,20,4.5)
	guest.game.player.position=Vector3(4.5,20,8.2)
	await until(func():return host.positions[id].distance_to(guest.game.player.position)<.1)
	check(host._stock_add(id,57,6),"authority grants six sign items")
	host._send_stock(id)
	await until(func():return guest.game.stock(57)==6)
	for mount in range(5,9):
		var p:=SUPPORT+STORE.torch_normal(mount)
		guest.request_block(true,p,57,mount)
		check(await until(func():return host.game.block_at(p)==57 and guest.game.block_at(p)==57),"native reliable wall placement "+str(mount))
		check(host.orientations.get(p)==mount and guest.orientations.get(p)==mount,"same wall orientation "+str(mount))
		guest.request_sign(p,"LAN "+str(mount))
		check(await until(func():return host.shared_signs.get(p)=="LAN "+str(mount) and guest.shared_signs.get(p)=="LAN "+str(mount)),"same text "+str(mount))
		await create_timer(.15).timeout
	guest.request_block(true,GROUND,57,4)
	check(await until(func():return guest.game.block_at(GROUND)==57 and guest.game.stock(57)==1),"ground sign and exact stock debit")
	guest.request_block(true,Vector3i(6,21,7),57,6)
	await create_timer(.3).timeout
	check(guest.game.stock(57)==1 and host.game.block_at(Vector3i(6,21,7))==0,"invalid wall placement blocked by host")
	check(host.save_now(),"host persists wall signs")
	var saved_lan:=STORE.load_recovery(prefix+"_host.json").get("data",{}) as Dictionary
	check(not saved_lan.is_empty() and STORE.valid_world(saved_lan),"LAN save validator accepts new wall values")
	await close_peer(guest);await close_peer(host);await create_timer(.15).timeout
	host=peer(true);guest=peer(false)
	check(host!=null and guest!=null and await until(func():return guest.ready_for_play),"actual ENet reconnect")
	id=guest.multiplayer.get_unique_id()
	for mount in range(5,9):
		var p:=SUPPORT+STORE.torch_normal(mount)
		check(host.orientations.get(p)==mount and guest.orientations.get(p)==mount and guest.shared_signs.get(p)=="LAN "+str(mount),"rejoin orientation and text "+str(mount))
	host.game.player.position=Vector3(8.5,20,4.5)
	guest.game.player.position=Vector3(4.5,20,8.2)
	await until(func():return host.positions[id].distance_to(guest.game.player.position)<.1)
	guest.request_block(false,SUPPORT,10)
	check(await until(func():return host.game.block_at(SUPPORT)==0 and guest.game.block_at(SUPPORT)==0),"guest breaks wall backing")
	check(stock_drops(host)==4 and host.shared_signs.is_empty() and not host.orientations.has(SUPPORT+Vector3i.RIGHT),"host detaches four signs, exactly one drop each")
	check(await until(func():return guest.game.block_at(SUPPORT+Vector3i.RIGHT)==0 and guest.shared_signs.is_empty()),"guest synchronized detach and clears text")
	check(host.game.block_at(GROUND)==57 and host.save_now(),"other floor sign untouched; final save")
	await close_peer(guest);await close_peer(host)
	print("WALL SIGN ERRORS ",failures)
	quit(1 if failures else 0)
