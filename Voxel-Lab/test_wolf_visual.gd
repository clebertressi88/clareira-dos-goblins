extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
var n:=0
var errors:=0
var prefix:String
var views:Array[SubViewport]=[]
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("WOLF VISUAL FAIL: "+msg)
	else:print("WOLF VISUAL OK: "+msg)
	return ok
func scene()->Node:
	n+=1
	var g:Node=load("res://lab.tscn").instantiate()
	g.name="WolfVisual"+str(n)
	var view:=SubViewport.new()
	view.name="WolfVisualView"+str(n)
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
func peer(host:bool)->Node:
	var g:=scene()
	g.lan_mode=true
	set_multiplayer(SceneMultiplayer.new(),g.get_path())
	var s:=LAN.new()
	s.name="LAN"
	g.add_child(s);g.lan=s
	if not s.start(g,host,"127.0.0.1",false,prefix+"_host.json",prefix+"_guest.json","WolfVisual"):return null
	return s
func wait_for(pred:Callable)->bool:
	for i in range(100):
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
func mesh_checks(mesh:ArrayMesh)->void:
	var bounds:=mesh.get_aabb()
	var arrays:=mesh.surface_get_arrays(0)
	var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
	var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
	var tris:=vertices.size()/3
	print("WOLF VISUAL triangles=",tris," AABB=",bounds)
	check(mesh.get_surface_count()==1 and tris<=760 and tris>200,"single draw surface, bounded low-poly geometry")
	check(bounds.position.y>=-.02 and bounds.position.y<.08 and bounds.end.y>=1.02 and bounds.end.y<=1.12 and bounds.size.x>=.44 and bounds.size.x<=.55 and bounds.size.z>=1.7 and bounds.size.z<=1.95,"original adult dimensions and feet on ground")
	var palette:Dictionary={}
	var min_luma:=1.0;var max_luma:=0.0
	var points_valid:=true
	for i:int in range(vertices.size()):
		palette[colors[i]]=true
		var luma:=colors[i].get_luminance()
		min_luma=minf(min_luma,luma);max_luma=maxf(max_luma,luma)
		if not vertices[i].is_finite() or not normals[i].is_finite() or absf(normals[i].length()-1.0)>.01:points_valid=false
	check(points_valid and palette.size()>=8 and max_luma-min_luma>.5,"finite geometry and normals, strong light/dark fur contrast")
func run()->void:
	prefix="user://wolf_visual_"+STORE.token()
	var g:=scene();await physics_frame
	var m:Node=g.mob_manager
	mesh_checks(m.meshes["wolf"])
	var p:=flat(g)
	if not check(p.is_finite(),"natural flat movement site"):quit(1);return
	g.player.position=p
	var w:CharacterBody3D=m.create_creature("wolf",p+Vector3(3,0,0))
	var id:int=w.get_meta("creature_id")
	var model:MeshInstance3D=m.creatures[id].model
	var shape:CapsuleShape3D=w.get_child(0).shape
	check(model.mesh==m.meshes["wolf"] and model.get_child_count()==0 and w.get_child_count()==2 and model.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"shared mesh, no bones or added scene nodes/shadows")
	check(is_equal_approx(shape.radius,.32) and is_equal_approx(shape.height,.92) and w.collision_mask==3 and m.creatures[id].hp==70,"original adult hitbox and health")
	var start:float=w.position.distance_to(g.player.position)
	for i in range(55):
		await physics_frame
		m.advance(1.0/60)
	check(w.position.distance_to(g.player.position)<start-.35,"solo hostile chase still works")
	check(model.position.y>0.0 and absf(w.rotation.y)>.1,"existing bob/turn animation works")
	var prior:int=g.next_apple_id
	check(m.hurt_creature(w,70,true) and not m.creatures.has(id) and m.corpses.has(id) and g.next_apple_id==prior+1 and g.drop_kinds[prior]==67,"lethal transition and one pelt preserved")
	g.queue_free();await process_frame
	var host:=peer(true);var guest:=peer(false)
	if host==null or guest==null:check(false,"LAN start");quit(1);return
	if not check(await wait_for(func():return guest.ready_for_play),"real ENet guest ready"):quit(1);return
	var hg:Node=host.game;var gg:Node=guest.game;m=hg.mob_manager
	host.set_physics_process(false)
	p=flat(hg)
	hg.player.position=p+Vector3(0,0,4);gg.player.position=p
	var gid:int=guest.multiplayer.get_unique_id()
	if not check(await wait_for(func():return host.positions.has(gid) and Vector3(host.positions[gid]).distance_to(p)<.10),"host received guest target pose"):quit(1);return
	w=m.create_creature("wolf",p+Vector3(3,0,0));id=int(w.get_meta("creature_id"))
	var gm:Node=gg.mob_manager
	if not check(await wait_for(func():return gm.creatures.has(id)),"guest gets authoritative visual wolf"):quit(1);return
	var remote:CharacterBody3D=gm.creatures[id].body
	check(remote.collision_mask==0 and gm.creatures[id].model.mesh==gm.meshes["wolf"] and gm.meshes["wolf"].get_surface_count()==1,"guest same shared mesh with original remote collision")
	check(w.get_world_3d()!=remote.get_world_3d(),"each peer has a separate physics world")
	var before:float=w.position.distance_to(gg.player.position)
	for i in range(45):
		await physics_frame;m.advance(1.0/60,{1:hg.player.position,gid:host.positions[gid]})
	check(w.position.distance_to(gg.player.position)<before-.3,"LAN authority pursues guest normally")
	check(m.hurt_creature(w,70,true),"host defeat accepted")
	check(await wait_for(func():return gm.corpses.has(id) and not gm.creatures.has(id)),"guest sees defeat animation state")
	var total:=0
	for row:Dictionary in host.ground_drops.values():
		if int(row.kind)==67:total+=int(row.amount)
	check(total==1,"one authority pelt, no guest duplication")
	guest.set_process(false);host.set_process(false)
	if is_instance_valid(host.discovery):host.discovery.stop_advertising()
	guest.multiplayer.multiplayer_peer.close();host.multiplayer.multiplayer_peer.close()
	for view:SubViewport in views:view.queue_free()
	await process_frame
	print("WOLF VISUAL ERRORS ",errors)
	quit(1 if errors else 0)
