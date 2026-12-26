extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
var views:Array[SubViewport]=[]
var prefix:String
func _initialize()->void:run.call_deferred()
func check(ok:bool,label:String)->bool:
	if ok:print("CAMERA OK: "+label)
	else:errors+=1;printerr("CAMERA FAIL: "+label)
	return ok
func scene()->Node:
	var v:=SubViewport.new()
	v.own_world_3d=true
	v.size=Vector2i(960,540)
	root.add_child(v)
	views.append(v)
	var g:Node=load("res://lab.tscn").instantiate()
	v.add_child(g)
	g.set_physics_process(false)
	g.goblin_health=0
	return g
func pose(g:Node,pos:Vector3,yaw:float=0,pitch:float=0)->void:
	g.player.position=pos
	g.player.rotation.y=yaw
	g.look_pitch=pitch
	g.camera.rotation.x=pitch
	g.camera.position=Vector3(0,1.52,0)
func f5(g:Node,echo:bool=false)->void:
	var e:=InputEventKey.new()
	e.keycode=KEY_F5
	e.pressed=true
	e.echo=echo
	g._unhandled_input(e)
func tick(g:Node,n:int=1)->void:
	for i in range(n):
		await physics_frame
		g.local_camera_view.update_view(1.0/60.0)
func edit(g:Node,cells:Dictionary)->void:
	for p:Vector3i in cells:g.changes[p]=cells[p]
	g.rebuild_around(cells.keys()[0])
	await physics_frame
	await physics_frame
func wall(kind:int,z:int)->Dictionary:
	var a:Dictionary={}
	for x in range(-1,3):
		for y in range(20,24):a[Vector3i(x,y,z)]=kind
	return a
func camera_clear(g:Node)->bool:
	var rig:Node=g.local_camera_view
	if not rig.active:return true
	var q:=PhysicsShapeQueryParameters3D.new()
	var sphere:=SphereShape3D.new();sphere.radius=rig.RADIUS
	q.shape=sphere;q.collision_mask=1;q.exclude=[g.player.get_rid()]
	q.transform=Transform3D(Basis.IDENTITY,rig.view.global_position)
	return g.get_world_3d().direct_space_state.intersect_shape(q,1).is_empty()
func peer(host:bool)->Node:
	var g:=scene();g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new();s.name="LAN";g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_device"+str(views.size())+".json","CameraPeer"):return null
	return s
func until(pred:Callable)->bool:
	for i in range(180):
		if pred.call():return true
		await create_timer(.1).timeout
	return false
func run()->void:
	Engine.max_fps=60
	prefix="user://camera_"+STORE.token()
	var g:=scene();await physics_frame
	var rig:Node=g.local_camera_view
	pose(g,Vector3(.5,20,3.5))
	await tick(g)
	var eye_world:Transform3D=g.camera.global_transform
	var pose_world:Transform3D=g.player.global_transform
	check(rig.mode==0 and g.camera.current and not rig.active,"first person default; no auxiliary body")
	await edit(g,wall(3,0))
	var aimed:Dictionary=g.mining_ray()
	check(not aimed.is_empty(),"first person eye ray hits the real stone wall")
	f5(g);await tick(g)
	check(rig.mode==1 and rig.active and rig.view.current and not g.camera.current and rig.body.visible and not g.mining_view.visible,"F5 behind, visible model and no first-person ghost")
	check(rig.view.global_position.z>eye_world.origin.z+2.0 and camera_clear(g),"behind camera clear at normal distance")
	check(g.camera.global_transform==eye_world and g.player.global_transform==pose_world and g.mining_ray().get("position")==aimed.get("position"),"eye and player transforms and real reach unchanged")
	f5(g,true);await tick(g)
	check(rig.mode==1,"held F5 echo does not cycle")
	g.worn_armor[50]=80
	g.equipment_items(18).append(90);g.assign_slot(1,18)
	await tick(g)
	check(rig.mesh_mask==16 and rig.held.visible and rig.body.mesh!=null,"real armor and held pickaxe render on local avatar")
	g.lan_crouching=true;await tick(g,12)
	check(rig.body.scale.y<.98,"crouching local avatar")
	g.lan_crouching=false
	await edit(g,wall(0,0))
	f5(g);await tick(g,30)
	check(rig.mode==2 and rig.active and rig.view.global_position.z<eye_world.origin.z-2.0 and not rig.cursor.visible,"third-person front, no misleading reticle")
	check(g.camera.global_transform==eye_world and g.player.global_transform==pose_world,"front never inverts body/eye aim")
	f5(g);await tick(g)
	check(rig.mode==0 and g.camera.current and not rig.body.visible and rig.cursor.visible,"third F5 restores first-person presentation")
	# Cross-check independent camera clipping in each direction with real terrain.
	f5(g)
	await edit(g,wall(3,5));await tick(g)
	check(rig.active and rig.distance<1.4 and camera_clear(g),"rear stone wall retracts camera immediately")
	pose(g,Vector3(.5,20,4.65));await tick(g)
	check(not rig.active and rig.mode==1 and g.camera.current and not rig.body.visible,"too close wall falls back without changing requested mode")
	await edit(g,wall(0,5));await tick(g,35)
	check(rig.active and rig.mode==1 and rig.distance>3.0,"camera eases back out when wall removed")
	f5(g)
	await edit(g,wall(3,2));await tick(g)
	check(rig.active and rig.distance<1.7 and camera_clear(g),"front stone wall retracts camera")
	await edit(g,wall(0,2));pose(g,Vector3(.5,20,4.65),0,1.52);await tick(g,35)
	check(rig.active and rig.view.global_transform.basis.is_finite() and camera_clear(g),"extreme pitch remains finite and clear")
	g.sleep_phase=1;rig.update_view(0)
	check(g.camera.current and not rig.body.visible,"sleep keeps original cinematic camera")
	g.sleep_phase=0
	f5(g);await tick(g)
	check(rig.mode==0 and g.camera.current,"cycle restored")
	g.inventory_open=true;f5(g);g.inventory_open=false
	check(rig.mode==0,"F5 ignored while inventory modal open")
	for v:SubViewport in views.duplicate():v.queue_free()
	views.clear();await process_frame
	var host:=peer(true);var guest:=peer(false)
	if host==null or guest==null:check(false,"LAN startup");quit(1);return
	if not check(await until(func():return guest.ready_for_play),"real LAN guest ready"):quit(1);return
	var gg:Node=guest.game;var hg:Node=host.game
	pose(hg,Vector3(6.5,20,6.5));pose(gg,Vector3(.5,20,3.5))
	var guest_eye:Transform3D=gg.camera.global_transform
	var host_eye:Transform3D=hg.camera.global_transform
	f5(gg);await tick(gg,25)
	check(gg.local_camera_view.mode==1 and gg.local_camera_view.active and hg.local_camera_view.mode==0 and hg.camera.current,"LAN guest chooses camera locally only")
	check(gg.camera.global_transform==guest_eye and hg.camera.global_transform==host_eye,"LAN eye transforms untouched")
	check(gg.local_camera_view.mesh_slot==guest.local_slot and gg.local_camera_view.label.text==guest.local_label,"guest local model uses authoritative slot/nickname")
	f5(gg);await tick(gg,25)
	check(gg.local_camera_view.mode==2 and gg.local_camera_view.active and guest.ready_for_play,"LAN front mode ready without protocol change")
	f5(gg);await tick(gg)
	check(gg.camera.current and not gg.local_camera_view.body.visible,"LAN can return to ordinary first person")
	guest.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for v:SubViewport in views:v.queue_free()
	await process_frame
	print("CAMERA ERRORS ",errors);quit(1 if errors else 0)
