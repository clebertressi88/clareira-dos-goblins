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
		printerr("RUG FAIL: "+msg)
	else:print("RUG OK: "+msg)
func peer(hosting:bool)->Node:
	sequence+=1
	var view:=SubViewport.new()
	view.name="RabbitRugView"+str(sequence)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	nodes.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="RabbitRugWorld"+str(sequence)
	view.add_child(g)
	g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	var identity:=prefix+"_guest_"+str(sequence)+".json"
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",identity,"RabbitRug"+str(sequence)):return null
	s.set_physics_process(false)
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func field(g:Node)->void:
	for x in range(-3,9):
		for z in range(-3,9):
			g.changes[Vector3i(x,19,z)]=3
			for y in [20,21,22,23]:g.changes[Vector3i(x,y,z)]=0
	g.rebuild_around(Vector3i(3,20,3),5)
func wait()->void:await create_timer(.35).timeout
func rug_count(g:Node)->int:
	var n:=0
	for id:int in g.drop_kinds:
		if g.drop_kinds[id]==STORE.RABBIT_RUG:n+=int(g.drop_amounts.get(id,1))
	return n
func ground_rugs(h:Node)->int:
	var n:=0
	for r:Dictionary in h.ground_drops.values():
		if int(r.get("kind",0))==STORE.RABBIT_RUG:n+=int(r.get("amount",1))
	return n
func run()->void:
	var rug:=STORE.RABBIT_RUG
	check(LAN.craft_preview(STORE.RUG_PATTERN)==Vector2i(rug,1) and LAN.craft_preview([0,0,0,0,66,66,0,0,0])==Vector2i(rug,1),"horizontal recipe and shifted recipe")
	check(LAN.craft_preview([66,0,0,66,0,0,0,0,0])==Vector2i.ZERO and LAN.craft_preview([66,66,0,0])==Vector2i.ZERO and STORE.inventory_stack_size(rug)==64,"vertical/basic recipe refused, stacks 64")
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	field(g)
	g.change_stock(66,6);g.craft_at_bench=true
	g.craft_cells.assign(STORE.RUG_PATTERN);g.craft_amounts.assign([1,1,0,0,0,0,0,0,0])
	check(g.craft_grid_result()==Vector2i(rug,1),"solo crafting UI preview")
	g.craft_cells.fill(0);g.craft_amounts.fill(0)
	check(g.craft_recipe(rug) and g.stock(66)==4 and g.stock(rug)==1,"solo craft 2 hides")
	g.change_stock(rug,3)
	var p:=Vector3i(2,20,2)
	g.player.position=Vector3(p)+Vector3(.5,.02,.5)
	check(g.place_block(p,rug) and g.stock(rug)==3 and g.block_at(p)==rug and g.solid_at(p)==0,"place under standing player, decorative but no solid")
	check(not g.place_block(p,rug),"no stacked carpet or double debit")
	var adj:=p+Vector3i.RIGHT
	check(g.place_block(adj,rug) and g.block_at(adj)==rug,"adjacent rug tiles")
	var floating:=Vector3i(4,21,2)
	check(not g.place_block(floating,rug),"no floating or stacked rug")
	await physics_frame;await physics_frame
	var body:StaticBody3D=g.chunks[g.sector_at(p)]
	var selector:StaticBody3D=body.get_node("TorchSelection")
	check(selector.collision_layer==g.TORCH_RAY_LAYER and selector.collision_mask==0 and selector.get_node("Mesh").mesh.get_aabb().size.y<=.039,"thin batched ray-only mesh")
	var from:=Vector3(p)+Vector3(.5,1.3,.5)
	var to:=Vector3(p)+Vector3(.5,-.5,.5)
	var rq:=PhysicsRayQueryParameters3D.create(from,to,1|g.TORCH_RAY_LAYER,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(rq)
	check(not hit.is_empty() and hit.collider==selector and hit.position.y>20.03 and hit.position.y<20.04,"selection ray hits actual rug")
	rq.collision_mask=1
	hit=g.get_world_3d().direct_space_state.intersect_ray(rq)
	check(not hit.is_empty() and hit.collider==body and absf(hit.position.y-20.0)<.01,"physical floor ray ignores rug")
	var origin:Vector3=g.player.position
	for i in range(12):
		await physics_frame
		g.player.velocity=Vector3(4.8,-.05,0)
		g.player.move_and_slide()
	check(g.player.position.x>origin.x+.8 and absf(g.player.position.y-20.0)<.04,"actual walking across adjacent rugs unaffected")
	var doorway:=p+Vector3i.BACK
	g.player.position=Vector3(6.5,20.02,5.5)
	g.player.rotation.y=PI
	g.change_stock(24,1)
	check(g.place_block(doorway,24) and g.toggle_structure(doorway) and g.toggle_structure(doorway),"adjacent rug does not obstruct doors")
	var count:=rug_count(g)
	check(g.bucket_water_edit(p,false),"water can occupy rug overlay without dam")
	g.recompute_water({},true)
	check(g.water_target.has(p) and g.in_water(Vector3(p)+Vector3(.5,.3,.5)) and g.block_at(p)==rug,"water and rug coexist; physical swimming unchanged")
	check(g.bucket_water_edit(p,true),"water source removable above rug")
	g.recompute_water({},true)
	check(g.dig_block(p,true)==rug and rug_count(g)==count+1 and g.block_at(p)==0,"direct rug break one physical item")
	count=rug_count(g)
	check(g.dig_block(adj+Vector3i.DOWN,true)==3 and g.block_at(adj)==0 and rug_count(g)==count+1,"support break detaches one rug")
	check(g.dig_block(adj,true)==0 and rug_count(g)==count+1,"repeated break no duplication")
	var sandy:=Vector3i(5,21,2)
	g.changes[sandy+Vector3i.DOWN]=g.SAND
	g.changes[sandy+Vector3i.DOWN*2]=g.AIR
	g.changes[sandy+Vector3i.DOWN*3]=g.STONE
	g.rebuild_around(sandy)
	check(g.place_block(sandy,rug),"sandbox support valid")
	count=rug_count(g)
	g.sand_apply_final(sandy+Vector3i.DOWN,sandy+Vector3i.DOWN*2)
	check(g.block_at(sandy)==0 and rug_count(g)==count+1,"falling sand support drops rug once")
	var persisted:=Vector3i(2,20,5)
	check(g.place_block(persisted,rug) and g.save_lab(),"solo rug saved")
	var data:Dictionary=preload("res://solo_store.gd").read_valid(g.active_save_path(),false)
	check(not data.is_empty(),"solo save validator accepts rug")
	var bad:=data.duplicate(true)
	for row:Array in bad["edits"]:
		if row[0]==persisted.x and row[1]==persisted.y-1 and row[2]==persisted.z:row[3]=0
	check(not preload("res://solo_store.gd").valid_data(bad,false),"solo corrupt explicitly absent support rejected")
	g.changes.erase(persisted)
	g.load_lab(true)
	check(g.block_at(persisted)==rug and g.solid_at(persisted)==0,"actual solo reload rug")
	g.queue_free();await process_frame
	prefix="user://rabbit_rug_"+STORE.token()
	var h:=peer(true);var j:=peer(false)
	if h==null or j==null:check(false,"peer boot");quit(1);return
	check(await wait_ready(j),"real ENet host guest")
	var jid:int=j.multiplayer.get_unique_id()
	var a:Node=h.game;var b:Node=j.game
	for world:Node in [a,b]:field(world)
	a.player.position=Vector3(6.5,20.02,6.5)
	b.player.position=Vector3(2.5,20.02,2.5)
	var bench:=Vector3i(2,20,4)
	for world:Node in [a,b]:world.changes[bench]=15;world.rebuild_around(bench)
	await wait()
	h._stock_add(jid,66,6);h._send_stock(jid);await wait()
	j.request_craft(STORE.RUG_PATTERN,1);await wait()
	check(b.stock(rug)==0 and b.stock(66)==6,"host denies craft without actual bench")
	j.request_craft(STORE.RUG_PATTERN,3,bench);await wait()
	check(b.stock(rug)==3 and b.stock(66)==0,"real guest craft 3 rugs")
	j.request_block(true,p,rug);await wait()
	check(a.block_at(p)==rug and b.block_at(p)==rug and h.inventories[jid].get(rug,0)==2,"guest places under own feet without displacement")
	check(absf(b.player.position.x-2.5)<.02 and absf(b.player.position.y-20.02)<.02,"no LAN lateral teleport or height change")
	j.request_block(true,adj,rug);await wait()
	check(a.block_at(adj)==rug and b.block_at(adj)==rug,"adjacent guest placement sync")
	j.request_block(true,floating,rug);await wait()
	check(a.block_at(floating)==0 and h.inventories[jid].get(rug,0)==1,"floating LAN rug denied no cost")
	b.player.position=Vector3(4.5,20.02,3.5);await wait()
	j.request_block(false,p,rug);await wait()
	check(a.block_at(p)==0 and b.block_at(p)==0 and ground_rugs(h)==1,"LAN direct rug break yields one physical item")
	# Use dirt floor support with no mining tool; exact support drop and rug
	# drop are sent atomically from the host, never a client-side duplicate.
	var sup:=adj+Vector3i.DOWN
	for world:Node in [a,b]:world.changes[sup]=2;world.rebuild_around(sup)
	j.request_block(false,sup,2);await wait()
	check(a.block_at(adj)==0 and b.block_at(adj)==0 and ground_rugs(h)==2,"LAN support break detaches one rug")
	j.request_block(false,adj,rug);await wait()
	check(ground_rugs(h)==2,"no duplicate support-removal drop")
	j.request_block(true,persisted,rug);await wait()
	check(a.block_at(persisted)==rug and b.block_at(persisted)==rug,"last rug placed")
	check(h.save_now() and not STORE.read_valid(prefix+"_host.json",false).is_empty(),"LAN save valid")
	var bad_lan:=STORE.read_valid(prefix+"_host.json",false)
	for row:Array in bad_lan["edits"]:
		if row[0]==persisted.x and row[1]==persisted.y-1 and row[2]==persisted.z:row[3]=0
	check(not STORE.valid_world(bad_lan),"LAN corrupt explicitly absent support rejected")
	j.multiplayer.multiplayer_peer.close();await wait()
	var k:=peer(false)
	check(k!=null and await wait_ready(k),"new guest rejoin")
	check(k.game.block_at(persisted)==rug and k.game.solid_at(persisted)==0,"rejoin receives decorative rug")
	# Isolated gravity test: rug supported by source grain, another rug
	# occupies landing cell on stone. Reserve both drops before moving sand.
	var source:=Vector3i(7,22,7);var destination:=Vector3i(7,20,7)
	for world:Node in [a,b,k.game]:
		world.changes[source]=46
		world.changes[source+Vector3i.UP]=rug
		world.changes[source+Vector3i.DOWN]=0
		world.changes[destination]=rug
		world.changes[destination+Vector3i.DOWN]=3
		world.rebuild_around(source)
	var before_gravity:=ground_rugs(h)
	check(h.commit_sand_move(source,destination),"LAN actual sand gravity with rugs")
	await wait()
	check(a.block_at(source+Vector3i.UP)==0 and a.block_at(destination)==46 and k.game.block_at(source+Vector3i.UP)==0 and k.game.block_at(destination)==46 and ground_rugs(h)==before_gravity+2,"LAN both sand-source and destination rugs each drop once")
	h.set_process(false);j.set_process(false);k.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	k.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	for view:SubViewport in nodes:view.queue_free()
	await process_frame
	print("RUG ERRORS ",errors)
	quit(1 if errors else 0)
