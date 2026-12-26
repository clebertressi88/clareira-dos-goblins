extends SceneTree
const W=preload("res://distributed_water.gd")
const SEEDS=preload("res://world_seeds.gd")
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const SEED:=1705441059
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:printerr("DISTRIBUTED LAN FAIL: "+msg);quit(1)
	else:print("DISTRIBUTED LAN PASS: "+msg)
	return ok
func until(test:Callable,seconds:float=35.0)->bool:
	var deadline:=Time.get_ticks_msec()+int(seconds*1000)
	while Time.get_ticks_msec()<deadline:
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func fingerprint(g:Node)->int:
	var rows:Array=[]
	for key in [Vector2i(-2,-1),Vector2i(-13,12),Vector2i(3,3),Vector2i(-4,-4)]:
		var data:Dictionary=g.distributed_water.geometry(key)
		var cells:Array=data["levels"].keys()
		cells.sort()
		for p:Vector2i in cells:rows.append([p,data["levels"][p],g.height_at(p.x,p.y),g.solid_at(Vector3i(p.x,int(data["beds"][p]),p.y))])
	return hash(rows)
func marker(g:Node)->Vector3i:
	var d:Dictionary=g.distributed_water.geometry(Vector2i(-2,-1))
	var cells:Array=d["levels"].keys()
	cells.sort()
	var p:Vector2i=cells[0]
	return Vector3i(p.x,int(d["levels"][p]),p.y)
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host-seed-v5"
	var resume:=args.has("resume")
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	var g:Node=current_scene
	g.set_physics_process(false)
	var l:Node=g.lan
	if not host:
		if not check(g.terrain_generation==0 and g.chunks.is_empty(),"guest waits for seed descriptor"):return
		if not check(await until(func():return l.ready_for_play),"actual host descriptor received"):return
	if not check(g.terrain_generation==9 and g.terrain_seed==SEED and l.terrain_generation==9 and l.terrain_seed==SEED,"profile9 authoritative exact seed"):return
	var cell:=marker(g)
	var key:=W.key_for(Vector2i(cell.x,cell.z))
	print("DISTRIBUTED LAN FINGERPRINT ",fingerprint(g)," world=",l.world_id," source=",cell)
	var path:=SEEDS.path_for(SEED,true,9)
	if host:
		if not check(l.world_path==path and not FileAccess.file_exists(SEEDS.path_for(SEED,true,8)),"dedicated path, old profile untouched"):return
		if resume and not check(g.removed_water_sources.has(cell),"host restored distant source edit"):return
		var ready:=FileAccess.open("res://.godot/distributed-water-ready-"+("resume" if resume else "fresh"),FileAccess.WRITE)
		if not check(ready!=null,"CI readiness marker"):return
		ready.store_string(l.world_id);ready.close()
		if not check(await until(func():return l.participants.size()==2),"authenticated guest joined"):return
		var id:=0
		for p:int in l.participants:
			if p!=1:id=p
		if not resume:
			if not check(l._give_ground_tool(id,12,4,1),"one real guest bucket granted"):return
			l._send_stock(id);l._send_tools(id)
			if not check(await until(func():return l.positions[id].distance_to(Vector3(cell))<5.0 and g.distributed_active.has(key) and g.flooded.has(cell)),"distant guest water simulated on host without moving host"):return
			if not check(await until(func():return g.removed_water_sources.has(cell) and int(l.inventories[id].get(13,0))==1),"real bucket RPC changed source and converted one tool"):return
		else:
			if not check(await until(func():return l.positions[id].distance_to(Vector3(cell))<5.0 and g.distributed_active.has(key)),"distant guest restored and water region active"):return
			if not check(int(l.inventories[id].get(13,0))==1,"guest bucket state restored"):return
		if not check(l.save_now() and not STORE.read_valid(path,false,9,SEED).is_empty() and STORE.read_valid(path,false,8,SEED).is_empty() and STORE.read_valid(path,false,9,SEED+1).is_empty(),"validated new save, wrong profile/seed denied"):return
		if not check(await until(func():return l.participants.size()==1),"guest leaves real ENet session"):return
		if not check(l.save_now(),"host saves after disconnect"):return
		print("DISTRIBUTED LAN HOST OK")
	else:
		var pos:=Vector3(cell)+Vector3(.5,.2,.5)
		g.player.position=pos
		g.player.velocity=Vector3.ZERO
		g.ensure_near(pos)
		if not check(g.distributed_active.has(key) and g.water_meshes.has(g.sector_at(cell)),"guest builds distant natural water mesh"):return
		if not resume:
			if not check(g.in_water(pos) and g.block_at(cell)==g.WATER,"guest actual distant swimming water"):return
			if not check(await until(func():return g.stock(12)==1),"bucket received"):return
			if not check(g.assign_slot(1,12) and await until(func():return not l.hotbar_pending and g.selected_material()==12),"real bucket selected"):return
			await create_timer(.8).timeout
			l.request_bucket(cell,12)
			if not check(await until(func():return not l.bucket_pending and g.stock(13)==1 and g.stock(12)==0 and g.removed_water_sources.has(cell)),"guest native bucket and source sync confirmed"):return
		else:
			if not check(g.removed_water_sources.has(cell) and g.stock(13)==1 and g.stock(12)==0,"guest source edit and tool persist on rejoin"):return
		if not check(not FileAccess.file_exists(path),"guest never creates host save"):return
		await create_timer(1.2).timeout
		print("DISTRIBUTED LAN GUEST OK")
		g.leave_lan_session(false)
		await create_timer(2.0).timeout
		quit(0)
		return
	quit(0)
