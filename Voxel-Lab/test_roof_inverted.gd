extends SceneTree
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
var errors:=0
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,message:String)->void:
	if not ok:errors+=1;printerr("ROOF INVERT FAIL: "+message)
	else:print("ROOF INVERT OK: "+message)
func wait_until(predicate:Callable,seconds:=15.0)->bool:
	for i in range(ceili(seconds*10.0)):
		if predicate.call():return true
		await create_timer(.1).timeout
	return predicate.call()
func settle()->void:
	await process_frame
	await physics_frame
	await physics_frame
func mesh(g:Node,turn:int)->ArrayMesh:
	var s:=SurfaceTool.new();s.begin(Mesh.PRIMITIVE_TRIANGLES)
	g.append_roof_mesh(s,Vector3i.ZERO,turn)
	return s.commit()
func ray(g:Node,from:Vector3,to:Vector3)->Dictionary:
	return g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1,[g.player.get_rid()]))
func create_game()->Node3D:
	var g:Node3D=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	return g
func fixture(g:Node,p:Vector3i)->void:
	for x:int in range(-2,3):
		for z:int in range(-2,3):
			for y:int in range(-1,3):
				g.changes[p+Vector3i(x,y,z)]=3 if y==-1 else 0
	g.changes[p]=10
	g.build_sector(g.sector_at(p))
func click_at(g:Node,p:Vector3i,y:float,lan:bool)->void:
	g.player.position=Vector3(p)+Vector3(.5,0,-2.0)
	g.player.rotation.y=PI
	g.camera.look_at(Vector3(p)+Vector3(.5,y,0),Vector3.UP)
	await settle()
	if lan:
		g.lan_right_click(false)
	else:
		var event:=InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_RIGHT;event.pressed=true
		g._unhandled_input(event)
		# Headless may not allow mouse capture, so assert the physical ray
		# and use the same placement function/selector if this is the case.
		if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			var hit:=ray(g,g.camera.global_position,g.camera.global_position-g.camera.global_transform.basis.z*5.0)
			if hit.is_empty():check(false,"camera sees clicked plank");return
			check(absf(hit.position.y-(p.y+y))<.03,"actual camera hit height")
			g.place_block(g.build_target(hit.position,hit.normal),49,g.placement_mount(49,hit.position,hit.normal))
func peer(hosting:bool)->Node:
	var g:=create_game();g.name="RoofHost" if hosting else "RoofGuest";g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,hosting,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","RoofInvert"):return null
	return s
func run()->void:
	var g:=create_game()
	await settle()
	for turn in range(4):
		var a:=mesh(g,turn).surface_get_arrays(0)
		var b:=mesh(g,turn+4).surface_get_arrays(0)
		var expected:Dictionary={}
		var vv:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		for p:Vector3 in vv:expected[Vector3i(roundi(p.x*100),roundi((1-p.y)*100),roundi(p.z*100))]=true
		var actual:Dictionary={}
		var verts:PackedVector3Array=b[Mesh.ARRAY_VERTEX]
		var normals:PackedVector3Array=b[Mesh.ARRAY_NORMAL]
		for p:Vector3 in verts:actual[Vector3i(roundi(p.x*100),roundi(p.y*100),roundi(p.z*100))]=true
		check(expected==actual,"reflected geometry cardinal "+str(turn))
		var winding:=true
		for i in range(0,verts.size(),3):
			if (verts[i+1]-verts[i]).cross(verts[i+2]-verts[i]).dot(normals[i])>=0:winding=false
		check(winding,"outward winding "+str(turn))
	var lower:=Vector3i(8,20,8);var upper:=Vector3i(12,20,8)
	for p:Vector3i in [lower,upper]:fixture(g,p)
	g.change_stock(49,2);g.assign_slot(1,49);g.selected=1
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	await click_at(g,lower,.25,false)
	await click_at(g,upper,.75,false)
	var old:=lower+Vector3i.FORWARD;var inv:=upper+Vector3i.FORWARD
	check(g.block_at(old)==49 and int(g.structure_orientation.get(old,-1))==0,"solo lower click normal")
	check(g.block_at(inv)==49 and int(g.structure_orientation.get(inv,-1))==4,"solo upper click inverted")
	check(g.stock(49)==0,"same item debited twice")
	check(g.placement_mount(49,Vector3(upper)+Vector3(.5,1,.5),Vector3.UP)==9 and g.placement_mount(49,Vector3(upper)+Vector3(.5,0,.5),Vector3.DOWN)==4,"top and bottom faces")
	await settle()
	var top:=ray(g,Vector3(inv)+Vector3(.5,2,.25),Vector3(inv)+Vector3(.5,.4,.25))
	var bottom:=ray(g,Vector3(inv)+Vector3(.5,.2,.25),Vector3(inv)+Vector3(.5,.95,.25))
	check(not top.is_empty() and absf(top.position.y-(inv.y+1.0))<.03 and top.normal.y>.9,"physical flat top")
	check(not bottom.is_empty() and absf(bottom.position.y-(inv.y+.75))<.015 and bottom.normal.y<-.6,"physical downward diagonal")
	check(not g.suffocation_solid_point(Vector3(inv)+Vector3(.5,.3,.25)) and g.suffocation_solid_point(Vector3(inv)+Vector3(.5,.9,.25)),"head collision matches inverted volume")
	check(g.save_lab(),"solo disk save")
	g.structure_orientation[inv]=0
	g.load_lab(true)
	check(int(g.structure_orientation.get(inv,-1))==4 and int(g.structure_orientation.get(old,-1))==0,"solo saved both orientation formats")
	check(g.dig_block(inv)==49 and g.stock(49)==1 and not g.structure_orientation.has(inv),"break returns existing roof item")
	g.queue_free();await process_frame
	prefix="user://roof_invert_"+STORE.token()
	var h:=peer(true)
	var j:=peer(false)
	if h==null or j==null:check(false,"LAN startup");quit(1);return
	if not check_ready(await wait_until(func():return j.ready_for_play and h.participants.size()==2)):return
	var anchor:=Vector3i(8,20,8);var place:=anchor+Vector3i.FORWARD
	h._commit_structure_rows([[anchor,10,-1]],1,0,0)
	var id:int=h.participants.keys().filter(func(k):return k!=1)[0]
	h._stock_add(id,49,2);h._send_stock(id)
	await wait_until(func():return j.game.block_at(anchor)==10 and j.game.stock(49)==2)
	j.game.assign_slot(1,49);j.game.selected=1
	j.game.player.position=Vector3(anchor)+Vector3(.5,0,-2)
	j.game.player.rotation.y=PI
	await create_timer(.6).timeout
	await click_at(j.game,anchor,.75,true)
	check(await wait_until(func():return h.orientations.get(place,-1)==4 and j.orientations.get(place,-1)==4 and j.game.structure_orientation.get(place,-1)==4),"LAN real guest camera click and host/guest orientation")
	check(h.save_now(),"LAN save")
	var saved:Dictionary=STORE.load_recovery(h.world_path,false).get("data",{})
	check(saved.get("orientations",[]).any(func(row):return int(row[0])==place.x and int(row[1])==place.y and int(row[2])==place.z and int(row[3])==4),"LAN persisted inversion")
	var before:int=h.ground_item_total
	await create_timer(.3).timeout
	j.request_block(false,place,0)
	check(await wait_until(func():return h.game.block_at(place)==0 and j.game.block_at(place)==0),"LAN breaks inverted block")
	check(h.ground_item_total==before+1 and h.ground_drops.values().any(func(row):return int(row.kind)==49),"LAN correct single physical drop")
	print("ROOF INVERT errors=",errors)
	quit(0 if errors==0 else 1)
func check_ready(ok:bool)->bool:
	check(ok,"real ENet ready")
	if not ok:quit(1)
	return ok
