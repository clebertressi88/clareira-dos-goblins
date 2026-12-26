extends SceneTree
const PREF=preload("res://graphics_preferences.gd")
const SEEDS=preload("res://world_seeds.gd")
const SEED:=412557
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("VIEW DISTANCE FAIL: "+msg)
	else:print("VIEW DISTANCE OK: "+msg)
	return ok
func boot(args:PackedStringArray)->Node:
	root.set_meta("reino_world_boot_args",args);change_scene_to_file("res://lab.tscn");await scene_changed
	current_scene.set_physics_process(false);return current_scene
func drain(g:Node)->bool:
	for i in range(2500):
		if g.stream_queue.is_empty() and g.stream_job.is_empty():return true
		g.stream_step(1.0/60.0)
	return false
func select(g:Node,radius:int)->void:
	for i in range(g.view_distance_choice.item_count):
		if g.view_distance_choice.get_item_id(i)==radius:
			g.view_distance_choice.select(i);g.view_distance_choice.item_selected.emit(i);return
func snapshot_chunks(g:Node)->Dictionary:
	var data:Dictionary={}
	for key:Vector2i in g.chunks:
		var body:StaticBody3D=g.chunks[key];var shape:Shape3D=body.get_node("Collision").shape
		data[key]=[body.get_instance_id(),shape.get_instance_id() if shape!=null else 0]
	return data
func wait_for(pred:Callable,seconds:float=45)->bool:
	for i in range(ceili(seconds*10)):
		if pred.call():return true
		await create_timer(.1).timeout
	return pred.call()
func finish(marker:String)->void:
	print(marker," errors=",errors);quit(1 if errors else 0)
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty() and args[0]=="--view-host":await host_case();return
	if not args.is_empty() and args[0]=="--lan-join":await guest_case();return
	if not args.is_empty() and args[0]=="--view-reopen":
		var fresh:=await boot(PackedStringArray([SEEDS.solo_arg(SEEDS.NEW_PROFILE),str(SEED)]))
		check(fresh.view_distance_radius==1 and fresh.terrain_seed==SEED and fresh.chunks.size()==9 and fresh.camera.far==18.0,"preference fresh process; initial collision ring")
		check(drain(fresh) and fresh.chunks.size()==49 and fresh.visible_sector_count()==9,"complete simulation after gradual startup")
		finish("VIEW DISTANCE REOPEN");return
	var g:=await boot(PackedStringArray([SEEDS.solo_arg(SEEDS.NEW_PROFILE),str(SEED)]))
	check(g.view_distance_radius==3 and g.camera.far==96.0 and g.chunks.size()==49 and g.visible_sector_count()==49,"default current quality")
	var center:Vector2i=g.stream_center;var original:=snapshot_chunks(g)
	g.set_menu(true);select(g,2)
	check(g.view_distance_radius==2 and g.visible_sector_count()==25 and g.chunks.size()==49 and snapshot_chunks(g)==original and g.camera.far==36.0,"Leve actual menu: 25 visible, same collisions")
	select(g,1)
	check(g.view_distance_radius==1 and g.visible_sector_count()==9 and g.chunks.size()==49 and snapshot_chunks(g)==original and g.camera.far==18.0 and g.day_environment.fog_depth_end==14.0,"Muito leve 9 visible, no remesh/unload")
	check(PREF.load_radius()==1,"local preference saved")
	await process_frame;print("VIEW DISTANCE MENU SIZE ",g.pause_panel.get_combined_minimum_size());check(g.pause_panel.get_combined_minimum_size().x<=700 and g.pause_panel.get_combined_minimum_size().y<=700,"native menu fits viewport")
	g.set_menu(false)
	var far_key:=center+Vector2i(2,0);var at:=Vector3i(far_key.x*g.SIZE+1,18,far_key.y*g.SIZE+1)
	g.changes[at]=g.STONE;g.changes[at+Vector3i.UP]=g.AIR;g.changes[at+Vector3i.UP*2]=g.AIR;g.build_sector(far_key)
	await physics_frame;await physics_frame
	var ray:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at)+Vector3(.5,2.8,.5),Vector3(at)+Vector3(.5,.1,.5),1))
	check(not g.chunks[far_key].visible and not ray.is_empty() and ray.collider==g.chunks[far_key] and g.block_at(at)==g.STONE,"hidden terrain still real collision/ray")
	var wet:=at+Vector3i(1,1,0);g.changes[wet]=g.AIR;g.flooded[wet]=true;g.index_flooded_cell(wet);g.water_level[wet]=0;g.build_water_sector(far_key)
	check(g.water_meshes.has(far_key) and not g.water_meshes[far_key].visible and g.in_water(Vector3(wet)+Vector3(.5,.2,.5)),"hidden water remains swimmable")
	g.unload_sector(far_key);g.stream_queue.clear();g.stream_queue.append(far_key);g.stream_step(1.0/60.0)
	check(not g.stream_job.is_empty() and int(g.stream_job["col"])==far_key.x*g.SIZE+g.SIZE/2,"far slice half-row")
	g.set_local_view_distance(3,false);check(drain(g) and g.chunks.has(far_key),"switch during partial stream job")
	var staged:Array=g.chunks[far_key].get_node("Mesh").mesh.surface_get_arrays(0);g.build_sector(far_key)
	check(staged==g.chunks[far_key].get_node("Mesh").mesh.surface_get_arrays(0),"mixed slice arrays identical to full synchronous")
	g.set_local_view_distance(1,false)
	var edge_x:int=(center.x+1)*g.SIZE;var z:int=center.y*g.SIZE+1;var near:=Vector2i(center.x+1,center.y)
	for x in range(edge_x-2,edge_x+3):
		for y in [20,21,22]:g.changes[Vector3i(x,y,z)]=g.AIR
		g.changes[Vector3i(x,19,z)]=g.STONE
	g.build_sector(center);g.unload_sector(near);g.player.position=Vector3(edge_x-.35,20.02,z+.5);g.player.velocity=Vector3(7.5,-.05,0)
	check(g.protect_local_stream_motion(.1) and g.chunks.has(near) and g.player.velocity.x==0,"late collision sector built once, no move into void")
	await physics_frame;await physics_frame
	for i in range(12):
		await physics_frame;g.player.velocity=Vector3(5.7,-.05,0);g.protect_local_stream_motion(1.0/60.0);g.move_player_with_step(1.0/60.0,false)
	check(g.player.position.x>float(edge_x)+.2 and g.player.position.y>19.9,"real body crossed loaded boundary")
	g.refresh_stream(near);check(drain(g) and g.chunks.size()==49 and g.visible_sector_count()==9,"center moves, full ring restored")
	check(g.save_lab(),"world save after boundary")
	var path:String=g.active_save_path();var before:=FileAccess.get_file_as_bytes(path);select(g,2);select(g,1)
	check(FileAccess.get_file_as_bytes(path)==before and PREF.load_radius()==1,"settings never write world save")
	var same:=await boot(PackedStringArray([SEEDS.solo_arg(SEEDS.NEW_PROFILE),str(SEED)]))
	check(same.view_distance_radius==1 and same.chunks.size()==9 and same.stream_queue.size()==40 and same.terrain_seed==SEED,"light startup collision ring + 40 queued")
	check(drain(same) and same.chunks.size()==49 and same.visible_sector_count()==9,"eventual full simulation")
	finish("VIEW DISTANCE SOLO")
func host_case()->void:
	check(PREF.save_radius(1),"host local muito leve saved")
	var g:=await boot(PackedStringArray([SEEDS.host_arg(SEEDS.NEW_PROFILE),"127.0.0.1",str(SEED)]))
	if not check(g.lan_mode and g.lan.hosting and g.lan.ready_for_play,"real host ready"):finish("VIEW DISTANCE HOST");return
	check(drain(g) and g.chunks.size()==49 and g.visible_sector_count()==9,"host complete simulation 49, visible 9")
	var id:String=g.lan.world_id;print("VIEW DISTANCE HOST READY ",id)
	# External CI waits for the actual authority to be ready, not an arbitrary sleep.
	var ready:=FileAccess.open("res://.godot/local-view-ready",FileAccess.WRITE)
	if ready!=null:ready.store_string(id);ready.close()
	if not check(await wait_for(func():return g.lan.participants.size()==2),"actual ENet guest joins"):finish("VIEW DISTANCE HOST");return
	var peer:int=0
	for k:int in g.lan.participants:
		if k!=1:peer=k;break
	var far_key:Vector2i=g.stream_center+Vector2i(2,0)
	if not check(await wait_for(func():return g.lan.positions.has(peer) and g.sector_at(Vector3i(floori(g.lan.positions[peer].x),0,floori(g.lan.positions[peer].z)))==far_key),"guest pose in hidden host sector"):finish("VIEW DISTANCE HOST");return
	check(g.chunks.has(far_key) and not g.chunks[far_key].visible,"host hidden terrain remains authoritative")
	var p:Vector3=g.lan.positions[peer]
	for mob_id:int in g.mob_manager.creatures.keys():
		if not bool(g.mob_manager.creatures[mob_id].get("family",false)):g.mob_manager.remove_creature(mob_id)
	var wolf:Node=g.mob_manager.create_creature("wolf",p+Vector3(2,0,0))
	if wolf!=null:
		var mob_id:int=wolf.get_meta("creature_id");g.lan._perf__physics_process(.04)
		check(g.mob_manager.creatures.has(mob_id),"authority mob near guest in hidden sector stays active")
	else:check(false,"wolf fixture")
	check(g.lan.world_id==id and g.terrain_seed==SEED and g.view_distance_radius==1,"guest never changes host local settings or world ID")
	check(await wait_for(func():return g.lan.participants.size()==1),"guest leaves cleanly")
	check(g.lan.save_now(),"host saves retained world descriptor")
	finish("VIEW DISTANCE HOST")
func guest_case()->void:
	check(PREF.save_radius(2),"guest local leve saved")
	root.set_meta("reino_return_solo_args",PackedStringArray(["--classico"]))
	var g:=await boot(PackedStringArray(["--lan-join","127.0.0.1"]))
	if not check(await wait_for(func():return g.lan.ready_for_play),"actual guest descriptor"):finish("VIEW DISTANCE GUEST");return
	check(drain(g) and g.terrain_seed==SEED and g.view_distance_radius==2 and g.chunks.size()==49 and g.visible_sector_count()==25,"guest independent view25 and sim49")
	print("VIEW DISTANCE GUEST WORLD ",g.lan.world_id)
	var key:Vector2i=g.stream_center+Vector2i(2,0);var x:int=key.x*g.SIZE+2;var z:int=key.y*g.SIZE+2
	g.player.position=Vector3(x+.5,g.height_at(x,z)+1.1,z+.5);g.ensure_near(g.player.position)
	check(drain(g) and g.visible_sector_count()==25,"guest center moves and setting retained")
	await create_timer(3.0).timeout;g.leave_lan_session(true);await scene_changed
	check(PREF.load_radius()==2,"preference survives LAN exit")
	finish("VIEW DISTANCE GUEST")
