extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
var nodes:Array[SubViewport]=[]
var sequence:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:
		errors+=1
		printerr("PLACE FAIL: "+msg)
	else:print("PLACE OK: "+msg)
func peer(hosting:bool)->Node:
	sequence+=1
	var view:=SubViewport.new()
	view.name="PlacementView"+str(sequence)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	nodes.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="PlacementWorld"+str(sequence)
	view.add_child(g)
	g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	var identity:=prefix+"_guest_"+str(sequence)+".json"
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",identity,"Placement"+str(sequence)):return null
	s.set_physics_process(false)
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false

func field(g:Node)->void:
	for x in range(-3,10):
		for z in range(-2,4):
			g.changes[Vector3i(x,19,z)]=3
			for y in [20,21,22,23]:g.changes[Vector3i(x,y,z)]=0
	g.rebuild_around(Vector3i(3,20,0),5)
func walk_into(g:Node)->void:
	for i in range(10):
		await physics_frame
		g.player.velocity=Vector3(5.7,-.05,0)
		g.player.move_and_slide()
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	field(g)
	g.player.position=Vector3(2.5,20.96,.5)
	g.change_stock(g.DIRT,10)
	var stock:int=g.stock(g.DIRT)
	var p:=Vector3i(2,20,0)
	check(not g.place_block(p,g.DIRT) and g.block_at(p)==0 and g.stock(g.DIRT)==stock,"solo rejects block partly inside foot")
	if g.block_at(p)!=0: g.changes[p]=0;g.rebuild_around(p);g.change_stock(g.DIRT,1)
	g.player.position=Vector3(2.5,21.02,.5)
	check(g.place_block(p,g.DIRT) and g.stock(g.DIRT)==stock-1,"solo safe jumping pillar accepted")
	for i in range(4):
		await physics_frame
		g.player.velocity=Vector3(0,-.2,0)
		g.player.move_and_slide()
	check(absf(g.player.position.x-2.5)<.02,"solo pillar settles no lateral shift")
	g.queue_free();await process_frame
	prefix="user://placement_guard_"+STORE.token()
	var h:=peer(true);var j:=peer(false);var k:=peer(false)
	if h==null or j==null or k==null:check(false,"peer creation");quit(1);return
	check(await wait_ready(j) and await wait_ready(k),"real ENet host and two guests")
	var jid:int=j.multiplayer.get_unique_id()
	var kid:int=k.multiplayer.get_unique_id()
	var a:Node=h.game;var b:Node=j.game;var c:Node=k.game
	for world:Node in [a,b,c]:field(world)
	a.player.position=Vector3(7.5,20.02,2.5)
	b.player.position=Vector3(1.25,20.02,.5)
	c.player.position=Vector3(7.5,20.02,.5)
	h._stock_add(jid,2,10)
	h._stock_add(kid,2,10)
	await create_timer(.5).timeout
	check(h.positions[jid].distance_to(b.player.position)<.05,"initial periodic guest pose synchronized")
	# Simulate one delayed/lost unreliable pose report. Reliable block requests
	# continue to arrive normally over ENet. Actual movement into target.
	j.set_process(false)
	await walk_into(b)
	var before:Vector3=b.player.position
	var cell:=Vector3i(2,20,0)
	var initial:int=h.inventories[jid].get(2,0)
	print("PLACE actual ",before," official ",h.positions[jid])
	check(before.x>1.95 and h.positions[jid].x<1.5,"guest walked into next cell while host pose stale")
	for i in range(4):
		j.request_block(true,cell,2)
		await create_timer(.09).timeout
	print("PLACE after ",b.player.position," block ",a.block_at(cell))
	check(a.block_at(cell)==0 and b.block_at(cell)==0 and c.block_at(cell)==0 and h.inventories[jid].get(2,0)==initial,"rapid placement inside own body rejected on all peers with no inventory cost")
	check(b.player.position.distance_to(before)<.03,"no lateral placement teleport")
	# Host must also reject a direct actual reliable RPC, bypassing UI.
	j._block_request.rpc_id(1,true,cell,2,4,b.player.position)
	await create_timer(.2).timeout
	check(a.block_at(cell)==0 and h.inventories[jid].get(2,0)==initial,"host independently denies clicked body overlap with stale periodic pose")
	j._block_request.rpc_id(1,true,cell,2,4,Vector3.INF)
	await create_timer(.2).timeout
	check(a.block_at(cell)==0,"host denies malformed placement pose")
	j.set_process(true)
	await create_timer(.4).timeout
	# Remote target cannot build around another player's body. Safe neighbouring
	# construction and a jump pillar still work.
	var other:=Vector3i(2,20,0)
	c.player.position=Vector3(4.5,20.02,.5)
	await create_timer(.4).timeout
	k.request_block(true,other,2)
	await create_timer(.3).timeout
	check(a.block_at(other)==0,"other guest cannot place into remote body")
	b.player.position=Vector3(2.5,21.12,.5)
	await create_timer(.4).timeout
	j.request_block(true,cell,2)
	await create_timer(.3).timeout
	check(a.block_at(cell)==2 and b.block_at(cell)==2 and c.block_at(cell)==2,"safe guest jump pillar accepted and replicated")
	check(absf(b.player.position.x-2.5)<.02,"LAN pillar does not shift horizontally")
	var neighbor:=Vector3i(1,20,0)
	# Use the side of the placed pillar away from the other guest. A
	# just-completed jump can temporarily reserve a nearby cell in the
	# host's swept-pose safety corridor. Wait for that corridor to clear,
	# then send exactly one ordinary placement and observe all replicas.
	for i in range(30):
		if not h._occupied(neighbor,jid):break
		await create_timer(.1).timeout
	check(not h._occupied(neighbor,jid),"ordinary adjacent cell clear after recent movement")
	var before_neighbor:int=h.inventories[jid].get(2,0)
	j.request_block(true,neighbor,2)
	for i in range(30):
		if a.block_at(neighbor)==2 and b.block_at(neighbor)==2 and c.block_at(neighbor)==2:break
		await create_timer(.1).timeout
	check(a.block_at(neighbor)==2 and b.block_at(neighbor)==2 and c.block_at(neighbor)==2 and h.inventories[jid].get(2,0)==before_neighbor-1,"ordinary adjacent placement still works exactly once")
	h.set_process(false);j.set_process(false);k.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();k.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	for view:SubViewport in nodes:view.queue_free()
	await process_frame
	print("PLACE ERRORS ",errors)
	quit(1 if errors else 0)
