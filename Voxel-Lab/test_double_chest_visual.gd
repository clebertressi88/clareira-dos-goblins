extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var prefix:String
var a:=Vector3i(15,20,8)
var b:=Vector3i(16,20,8)
var c:=Vector3i(17,20,8)
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->void:
	if not ok:errors+=1;printerr("CHEST VISUAL FAIL: "+label)
	else:print("CHEST VISUAL OK: "+label)
func settle()->void:
	await process_frame
	await physics_frame
func build_pair_mesh(g:Node,p:Vector3i,q:Vector3i,turn:int,opened:bool)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if opened:
		g.append_chest_body(st,p,true,turn,g._chest_local_side(p,q,turn))
		g.append_chest_body(st,q,true,turn,g._chest_local_side(q,p,turn))
	else:
		g.append_structure_mesh(st,p,30,turn,true)
		g.append_structure_mesh(st,q,30,turn,true)
	return st.commit()
func seam_faces(mesh:ArrayMesh,p:Vector3i,q:Vector3i)->int:
	var arr:=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=arr[Mesh.ARRAY_NORMAL]
	var xaxis:=p.x!=q.x
	var seam:=float(maxi(p.x,q.x) if xaxis else maxi(p.z,q.z))
	var count:=0
	for i in range(0,v.size(),3):
		var on:=true
		for j in range(3):
			var pt:Vector3=v[i+j]
			var normal:Vector3=n[i+j]
			if absf((pt.x if xaxis else pt.z)-seam)>.002 or absf(normal.x if xaxis else normal.z)<.9:on=false
		if on:count+=1
	return count
func latch_vertices(mesh:ArrayMesh,atlas_width:float)->int:
	var arr:=mesh.surface_get_arrays(0)
	var uvs:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
	var count:=0
	for uv:Vector2 in uvs:
		if uv.x>=96.0/atlas_width and uv.x<128.0/atlas_width:count+=1
	return count
func lid_mesh(g:Node,cell:Vector3i)->ArrayMesh:
	var entry:Dictionary=g.chest_lids[g._chest_visual_anchor(cell)]
	var hinge:Node3D=entry["hinge"]
	return (hinge.get_child(0) as MeshInstance3D).mesh
func place_fixture(g:Node,p:Vector3i,q:Vector3i,turn:int)->void:
	g.changes[p]=30;g.changes[q]=30
	g.structure_orientation[p]=turn;g.structure_orientation[q]=turn
func peer(hosting:bool)->Node:
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="ChestHost" if hosting else "ChestGuest"
	root.add_child(g);g.set_physics_process(false);g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","ChestVisual"):return null
	return s
func wait_ready(s:Node)->bool:
	for i in range(100):
		if s.ready_for_play:return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await settle()
	for turn in range(4):
		var p:=Vector3i(2,20,2)
		var q:=p+(Vector3i.RIGHT if turn%2==0 else Vector3i.BACK)
		place_fixture(g,p,q,turn)
		var closed:=build_pair_mesh(g,p,q,turn,false)
		var opened:=build_pair_mesh(g,p,q,turn,true)
		check(seam_faces(closed,p,q)==0 and seam_faces(opened,p,q)==0,"no solid seam or internal divider turn "+str(turn))
		check(latch_vertices(closed,float(g.ATLAS_WIDTH))==36,"exactly one latch turn "+str(turn))
		var bounds:=closed.get_aabb()
		check(absf((bounds.size.x if turn%2==0 else bounds.size.z)-1.90)<.02,"continuous paired width turn "+str(turn))
		g.changes.erase(p);g.changes.erase(q);g.structure_orientation.erase(p);g.structure_orientation.erase(q)
	# Real placed pair straddles x=16 sector boundary; a Shift chest stays single.
	g.change_stock(30,3)
	for p:Vector3i in [a,b,c]:
		g.player.position=Vector3(p)+Vector3(.5,0,-1.5)
		check(g.place_block(p,30,12 if p==c else 4),"solo placement "+str(p))
	check(g.chest_pair_for(a)==b and g.chest_pair_for(c)==c,"pair and Shift separate")
	g.player.position=Vector3(a)+Vector3(.5,0,-1.5)
	g.open_storage(b,30)
	await create_timer(.4).timeout
	check(g.chest_lids.size()==1 and g.chest_lids[a]["cells"]==[a,b],"one animated hinge for both chest halves")
	check(absf(lid_mesh(g,a).get_aabb().size.x-1.90)<.02 and latch_vertices(lid_mesh(g,a),float(g.ATLAS_WIDTH))==36,"one long animated lid with one latch")
	check(float(g.chest_lids[a]["hinge"].rotation.x)>1.0,"long lid visibly opened")
	var inside_ray:=PhysicsRayQueryParameters3D.create(Vector3(a)+Vector3(.5,.35,.5),Vector3(b)+Vector3(.5,.35,.5),1,[g.player.get_rid()])
	check(g.get_world_3d().direct_space_state.intersect_ray(inside_ray).is_empty(),"real collision cavity has no middle wall")
	g.change_stock(5,10)
	check(g.chest_transfer(a,5,true,10)==10 and g.chest_transfer(b,5,false,10)==10,"same contents accessible via both halves")
	check(g.dig_structure(a,30)==30 and g.chest_pair_for(b)==b and g.chest_lids.is_empty(),"empty half removed safely without stale long hinge")
	g.set_inventory(false)
	g.open_storage(b,30)
	await create_timer(.4).timeout
	check(g.chest_lids.size()==1 and g.chest_lids[b]["cells"]==[b] and absf(lid_mesh(g,b).get_aabb().size.x-.90)<.02,"remaining half returns to single lid")
	g.set_inventory(false)
	await create_timer(.35).timeout
	check(g.chest_lids.is_empty(),"single hinge removed when closed")
	g.queue_free();await process_frame
	prefix="user://double_chest_visual_"+STORE.token()
	var h:=peer(true);var j:=peer(false)
	if h==null or j==null:check(false,"LAN initial");quit(1);return
	check(await wait_ready(j),"real ENet ready")
	var id:int=j.multiplayer.get_unique_id()
	h._stock_add(1,30,3);h._send_stock(1)
	for p:Vector3i in [a,b,c]:
		h.game.player.position=Vector3(p)+Vector3(.5,0,-1.5)
		h._capture_host()
		h.request_block(true,p,30,12 if p==c else 4)
		await create_timer(.2).timeout
	check(h.game.chest_pair_for(a)==b and j.game.chest_pair_for(a)==b and j.game.chest_pair_for(c)==c,"pair and Shift synchronized")
	j.game.player.position=Vector3(b)+Vector3(.5,0,-1.5)
	h.game.player.position=Vector3(a)+Vector3(.5,0,-1.5)
	await create_timer(.4).timeout
	j.game.open_storage(b,30)
	await create_timer(.6).timeout
	check(h.game.open_chest_cells.has(a) and j.game.open_chest_cells.has(b) and h.game.chest_lids.size()==1 and j.game.chest_lids.size()==1,"guest opens one synchronized hinge on host and guest")
	check(lid_mesh(j.game,a).get_aabb().size.x>1.89 and latch_vertices(lid_mesh(j.game,a),float(j.game.ATLAS_WIDTH))==36,"guest long lid and central latch")
	j.game.set_inventory(false)
	await create_timer(.6).timeout
	check(h.game.chest_lids.is_empty() and j.game.chest_lids.is_empty(),"guest close synchronized")
	h.set_process(false);j.set_process(false)
	if is_instance_valid(h.discovery):h.discovery.stop_advertising()
	j.multiplayer.multiplayer_peer.close();h.multiplayer.multiplayer_peer.close()
	j.game.queue_free();h.game.queue_free();await process_frame
	print("CHEST VISUAL TEST ERRORS ",errors)
	quit(1 if errors else 0)
