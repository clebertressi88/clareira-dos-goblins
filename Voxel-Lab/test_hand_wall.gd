extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var n:=0
var views:Array[SubViewport]=[]
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if ok:print("HAND WALL OK: "+label)
	else:errors+=1;printerr("HAND WALL FAIL: "+label)
	return ok
func scene()->Node:
	n+=1
	var view:=SubViewport.new()
	view.name="HandWallView"+str(n);view.own_world_3d=true;view.size=Vector2i(960,540)
	root.add_child(view);views.append(view)
	var g:Node=load("res://lab.tscn").instantiate()
	view.add_child(g);g.set_physics_process(false);g.goblin_health=0
	g.mob_manager.population_tick=-100.0
	for id:int in g.mob_manager.creatures.keys():g.mob_manager.remove_creature(id)
	return g
func peer(host:bool)->Node:
	var g:=scene();g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_device"+str(n)+".json","HandWall"):return null
	return s
func until(pred:Callable)->bool:
	for i in range(180):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func pose(g:Node,pos:Vector3,yaw:float=0.0,pitch:float=0.0)->void:
	g.player.position=pos;g.player.rotation.y=yaw
	g.look_pitch=pitch;g.camera.rotation.x=pitch
	g.camera.position=Vector3(0,1.52,0)
func tick(g:Node,n_ticks:int=20)->void:
	for i in range(n_ticks):
		await physics_frame;g.update_mining_view_pose(1.0/60)
func edit(g:Node,cells:Dictionary)->void:
	for p:Vector3i in cells:
		g.changes[p]=cells[p]
	g.rebuild_around(cells.keys()[0])
	await physics_frame;await physics_frame
func mesh_clear(g:Node)->bool:
	if not g.mining_view.visible:return true
	var bounds:AABB=g.mining_view.transform*(g.mining_view_arm.transform*g.mining_view_arm.mesh.get_aabb())
	if g.mining_view_tool.visible and g.mining_view_tool.mesh!=null:
		bounds=bounds.merge(g.mining_view.transform*(g.mining_view_tool.transform*g.mining_view_tool.mesh.get_aabb()))
	var shape:=BoxShape3D.new();shape.size=bounds.size
	var q:=PhysicsShapeQueryParameters3D.new();q.shape=shape;q.collision_mask=1;q.exclude=[g.player.get_rid()]
	q.transform=g.camera.global_transform*Transform3D(Basis.IDENTITY,bounds.get_center())
	return g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func wall_cells(kind:int)->Dictionary:
	var rows:Dictionary={}
	for x in range(-1,3):
		for y in range(20,23):rows[Vector3i(x,y,2)]=kind
	return rows
func run()->void:
	Engine.max_fps=60
	prefix="user://hand_wall_"+STORE.token()
	var g:=scene();await physics_frame
	pose(g,Vector3(.5,20,6.5));await tick(g)
	check(g.mining_view.visible and is_equal_approx(g.mining_view_clearance,1.0),"empty hand full in clear air")
	var cam_before:Transform3D=g.camera.global_transform
	var player_before:Transform3D=g.player.global_transform
	var floor_before:int=g.stock(3)
	await edit(g,wall_cells(3))
	pose(g,Vector3(.5,20,3.45))
	cam_before=g.camera.global_transform;player_before=g.player.global_transform
	await tick(g,1)
	check(g.mining_view_clearance<.75 and mesh_clear(g),"near stone protects actual hand bounds immediately")
	check(g.camera.global_transform==cam_before and g.player.global_transform==player_before and g.stock(3)==floor_before,"camera, player and stock unchanged")
	var close:float=g.mining_view_clearance
	pose(g,Vector3(.5,20,6.5));await tick(g,1)
	check(g.mining_view_clearance>close and g.mining_view_clearance<1.0,"withdrawal recovery eased, not jump")
	await tick(g)
	check(is_equal_approx(g.mining_view_clearance,1.0) and mesh_clear(g),"normal pose restored")
	# Large tool and moving animation use actual mesh bounds, not just fist.
	g.equipment_items(18).append(90);g.assign_slot(1,18)
	pose(g,Vector3(.5,20,3.45));g.mining_kind=3;g.mining_item=18
	var ok:=true
	var previous_position:Vector3=g.mining_view_pose_position
	var varied:=false
	for i in range(36):
		await physics_frame
		g.mining_elapsed=float(i)/60.0;g.update_mining_view_pose(1.0/60)
		ok=ok and mesh_clear(g)
		varied=varied or g.mining_view_pose_position.distance_to(previous_position)>.03
	check(g.mining_view_tool.visible and ok and varied,"pickaxe animated near rock, mesh never overlaps")
	g.mining_kind=0;g.mining_item=0
	await edit(g,wall_cells(0))
	# Collision off the central view ray: side wall.
	var side:Dictionary={}
	for z in range(2,5):
		for y in range(20,23):side[Vector3i(1,y,z)]=3
	await edit(g,side)
	pose(g,Vector3(.70,20,3.5));await tick(g)
	var actual_world:AABB=g.camera.global_transform*(g.mining_view.transform*g.mining_view_local_bounds)
	check(g.mining_view_clearance<.99 and mesh_clear(g) and actual_world.end.x<=1.0,"side wall retracts; actual world mesh bounds remain outside stone")
	for p:Vector3i in side:side[p]=0
	await edit(g,side)
	# Actual partial terrain meshes: half slab, closed door, inclined roof.
	var slab:=Vector3i(0,21,2)
	await edit(g,{slab:48})
	pose(g,Vector3(.5,20,3.45),0.0,-.25);await tick(g)
	check(g.mining_view_clearance<.99 and mesh_clear(g),"half slab real collider")
	await edit(g,{slab:0})
	var door:=Vector3i(0,20,2)
	g.structure_orientation[door]=2;g.structure_orientation[door+Vector3i.UP]=2
	await edit(g,{door:24,door+Vector3i.UP:33})
	pose(g,Vector3(.5,20,3.45));await tick(g)
	check(g.mining_view_clearance<.99 and mesh_clear(g),"closed door real collider")
	await edit(g,{door:0,door+Vector3i.UP:0})
	var roof:=Vector3i(0,21,2)
	g.structure_orientation[roof]=2
	await edit(g,{roof:49})
	pose(g,Vector3(.5,20,3.45),0.0,-.25);await tick(g)
	check(g.mining_view_clearance<.99 and mesh_clear(g),"sloped roof real collider")
	await edit(g,{roof:0})
	pose(g,Vector3(.5,20,3.45));await tick(g)
	var body:CharacterBody3D=g.mob_manager.create_creature("wolf",Vector3(.7,20.4,2.9))
	await physics_frame;await tick(g)
	check(is_equal_approx(g.mining_view_clearance,1.0),"creature collider ignored")
	g.mob_manager.remove_creature(int(body.get_meta("creature_id")))
	await edit(g,wall_cells(7));await tick(g)
	check(is_equal_approx(g.mining_view_clearance,1.0),"water not treated as wall")
	await edit(g,wall_cells(0))
	for view:SubViewport in views.duplicate():view.queue_free()
	views.clear();await process_frame
	var host:=peer(true);var guest:=peer(false)
	if host==null or guest==null:check(false,"LAN startup");quit(1);return
	if not check(await until(func():return guest.ready_for_play),"real LAN guest ready"):quit(1);return
	var gg:Node=guest.game;var hg:Node=host.game
	pose(hg,Vector3(6.5,20,6.5));pose(gg,Vector3(.5,20,3.45))
	var cell:=Vector3i(0,21,2)
	# Send the normal authority block edit; the guest's local terrain collider
	# is the same mesh it uses while playing, not a fake test wall.
	host._apply_block(cell,3,1,0,0)
	host._commit_block.rpc_id(guest.multiplayer.get_unique_id(),cell,3,1,0,0)
	if not check(await until(func():return gg.block_at(cell)==3),"guest receives authority wall"):quit(1);return
	await tick(gg)
	check(gg.mining_view_clearance<.99 and mesh_clear(gg),"guest viewmodel protects mesh against synchronized terrain")
	check(host.game.camera.global_position.distance_to(gg.camera.global_position)>2.0,"guest visual never moves host camera")
	guest.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	print("HAND WALL ERRORS ",errors);quit(1 if errors else 0)
