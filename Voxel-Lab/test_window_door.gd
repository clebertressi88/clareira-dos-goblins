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
		printerr("WINDOW DOOR FAIL: "+msg)
	else:print("WINDOW DOOR OK: "+msg)
func peer(hosting:bool)->Node:
	sequence+=1
	var view:=SubViewport.new()
	view.name="WindowDoorView"+str(sequence)
	view.own_world_3d=true
	view.size=Vector2i(640,360)
	root.add_child(view)
	nodes.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="WindowDoorWorld"+str(sequence)
	view.add_child(g)
	g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	var identity:=prefix+"_guest_"+str(sequence)+".json"
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",identity,"WindowDoor"+str(sequence)):return null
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
func window_ray(g:Node,p:Vector3i,turn:int,opened:bool)->bool:
	var ang:=float(posmod(turn+1 if opened else turn,4))*PI*.5
	var point:=Vector3(p)+Vector3(.5,1.50,.5)
	var axis:=Vector3.FORWARD.rotated(Vector3.UP,ang)
	var ray:=PhysicsRayQueryParameters3D.create(point-axis*1.2,point+axis*1.2,1,[g.player.get_rid()])
	var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():return false
	var normal:Vector3=hit["normal"]
	return absf(normal.dot(axis))>.95 and hit["position"].y>=float(p.y)+1.2
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	field(g)
	g.player.position=Vector3(5.5,20.02,5.5)
	var door:int=STORE.WINDOW_DOOR
	var pattern:Array=STORE.WINDOW_DOOR_PATTERNS[0]
	check(LAN.craft_preview(pattern)==Vector2i(door,1) and LAN.craft_preview(STORE.WINDOW_DOOR_PATTERNS[1])==Vector2i(door,1),"both exact window recipes")
	check(LAN.craft_preview([10,10,0,10,10,0,10,10,0])==Vector2i(24,1),"ordinary door recipe unchanged")
	g.change_stock(10,8);g.change_stock(47,4);g.craft_at_bench=true
	var p_stock:int=g.stock(10);var glass_stock:int=g.stock(47)
	check(g.craft_recipe(door) and g.stock(door)==1 and g.stock(10)==p_stock-4 and g.stock(47)==glass_stock-2,"solo craft consumes exact material")
	check(g.item_name(door).contains("janela") and g.dropped_structure_meshes[door].get_surface_count()==2 and g.dropped_structure_meshes[door].surface_get_material(1)==g.glass_material,"inventory and held item glass")
	var p:=Vector3i(2,20,2)
	for turn in range(4):
		g.player.rotation.y=PI+float(turn)*PI*.5
		check(g.place_block(p,door) and g.block_at(p+Vector3i.UP)==STORE.WINDOW_DOOR_TOP and g.structure_orientation[p]==turn,"solo place variant turn "+str(turn))
		await physics_frame;await physics_frame
		var mesh:Mesh=g.chunks[g.sector_at(p)].get_node("Mesh").mesh
		check(mesh.get_surface_count()>=2 and mesh.surface_get_material(1)==g.glass_material and g.glass_material.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA,"actual sector transparent surface "+str(turn))
		check(window_ray(g,p,turn,false),"actual glass collision/selection closed "+str(turn))
		check(g.toggle_structure(p+Vector3i.UP) and g.block_at(p)==STORE.WINDOW_DOOR_OPEN and g.block_at(p+Vector3i.UP)==STORE.WINDOW_DOOR_TOP_OPEN,"toggle from top "+str(turn))
		await physics_frame;await physics_frame
		check(window_ray(g,p,turn,true),"glass collision rotates open "+str(turn))
		check(g.toggle_structure(p) and g.block_at(p)==door,"close variant "+str(turn))
		check(g.dig_structure(p+Vector3i.UP,STORE.WINDOW_DOOR_TOP)==door and g.stock(door)==1 and g.block_at(p)==0 and g.block_at(p+Vector3i.UP)==0,"break top returns exactly one door "+str(turn))
	# Leave paired variants and old door in saved data; ensure original full
	# mesh unchanged and mixed hinges have transparent top at actual location.
	var old:=p+Vector3i.RIGHT
	g.player.rotation.y=PI
	g.change_stock(24,1)
	check(g.place_block(p,door) and g.place_block(old,24),"mixed pair place")
	check(g.door_pair_hinge(p,0)!=0 and g.door_pair_hinge(old,0)!=0,"mixed door hinged pair")
	var orig:=SurfaceTool.new();orig.begin(Mesh.PRIMITIVE_TRIANGLES)
	check(g.append_structure_mesh(orig,Vector3i.ZERO,33,0)==6 and orig.commit().surface_get_array_len(0)==36,"old door top unchanged opaque panel geometry")
	check(g.save_lab(),"solo save mixed pair")
	var path:String=g.active_save_path()
	var data:Dictionary=preload("res://solo_store.gd").read_valid(path,false)
	check(not data.is_empty(),"solo valid data roundtrip")
	var bad:=data.duplicate(true)
	for row:Array in bad["edits"]:
		if row[0]==p.x and row[1]==p.y+1 and row[2]==p.z:row[3]=33
	check(not preload("res://solo_store.gd").valid_data(bad,false),"solo rejects mixed/malformed variant half")
	g.queue_free();await process_frame
	prefix="user://window_door_"+STORE.token()
	var h:=peer(true);var j:=peer(false)
	if h==null or j==null:check(false,"peer creation");quit(1);return
	check(await wait_ready(j),"real ENet host and guest")
	var jid:int=j.multiplayer.get_unique_id()
	var a:Node=h.game;var b:Node=j.game
	for world:Node in [a,b]:field(world)
	a.player.position=Vector3(6.5,20.02,6.5)
	b.player.position=Vector3(2.5,20.02,5.5)
	b.player.rotation.y=PI
	await create_timer(.5).timeout
	var bench:=Vector3i(3,20,5)
	for world:Node in [a,b]:
		world.changes[bench]=world.WORKBENCH
		world.rebuild_around(bench)
	h._stock_add(jid,10,8)
	h._stock_add(jid,47,4)
	await create_timer(.3).timeout
	var initial_wood:int=h.inventories[jid].get(10,0)
	var initial_glass:int=h.inventories[jid].get(47,0)
	j.request_craft(pattern,1)
	await create_timer(.25).timeout
	check(h.inventories[jid].get(door,0)==0 and h.inventories[jid].get(10,0)==initial_wood,"guest missing bench denied")
	j.request_craft(pattern,2,bench)
	await create_timer(.3).timeout
	check(h.inventories[jid].get(door,0)==2 and b.stock(door)==2 and h.inventories[jid].get(10,0)==initial_wood-8 and h.inventories[jid].get(47,0)==initial_glass-4,"guest real bench crafts two exact ingredients")
	var t:=Vector3i(2,20,3)
	j.request_block(true,t,door)
	await create_timer(.4).timeout
	check(a.block_at(t)==door and b.block_at(t)==door and a.block_at(t+Vector3i.UP)==STORE.WINDOW_DOOR_TOP and b.block_at(t+Vector3i.UP)==STORE.WINDOW_DOOR_TOP and h.inventories[jid].get(door,0)==1,"guest placement synchronized exact single debit")
	j.request_toggle(t+Vector3i.UP)
	await create_timer(.4).timeout
	check(a.block_at(t)==STORE.WINDOW_DOOR_OPEN and b.block_at(t+Vector3i.UP)==STORE.WINDOW_DOOR_TOP_OPEN,"guest top toggle synchronized")
	check(h.save_now(),"LAN host save includes paired variant")
	var saved:=STORE.read_valid(prefix+"_host.json",false)
	check(not saved.is_empty(),"LAN save validates")
	var altered:=saved.duplicate(true)
	for row:Array in altered["edits"]:
		if row[0]==t.x and row[1]==t.y+1 and row[2]==t.z:row[3]=33
	check(not STORE.valid_world(altered),"LAN rejects mismatched half")
	j.multiplayer.multiplayer_peer.close()
	await create_timer(.5).timeout
	var k:=peer(false)
	check(k!=null and await wait_ready(k),"new guest joins saved open variant")
	check(k.game.block_at(t)==STORE.WINDOW_DOOR_OPEN and k.game.block_at(t+Vector3i.UP)==STORE.WINDOW_DOOR_TOP_OPEN,"joined open variant synchronized")
	k.game.player.position=Vector3(2.5,20.02,5.5)
	await create_timer(.4).timeout
	k.request_toggle(t)
	await create_timer(.3).timeout
	check(a.block_at(t)==door and k.game.block_at(t+Vector3i.UP)==STORE.WINDOW_DOOR_TOP,"second guest closes")
	k.request_block(false,t+Vector3i.UP,STORE.WINDOW_DOOR_TOP)
	await create_timer(.4).timeout
	check(a.block_at(t)==0 and a.block_at(t+Vector3i.UP)==0 and k.game.block_at(t)==0,"break part removes both replicated")
	var amount:=0
	for row in h.ground_drops.values():
		if int(row.get("kind",0))==door:amount+=int(row.get("count",row.get("amount",1)))
	check(amount==1,"LAN exactly one physical door drop")
	h.set_process(false);j.set_process(false);k.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	k.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	for view:SubViewport in nodes:view.queue_free()
	await process_frame
	print("WINDOW DOOR ERRORS ",errors)
	quit(1 if errors else 0)
