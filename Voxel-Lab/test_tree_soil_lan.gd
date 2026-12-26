extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const STORE=preload("res://lan_store.gd")
const LAN=preload("res://lan_session.gd")
const SEED:=324553
const RIVER=preload("res://river_valleys.gd")
const SOLO_SEED:=178248
const EDIT:=Vector3i(7,15,8)
const BIOME=preload("res://biome_transition_prototype.gd")
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("TREE ROOT LAN FAIL: "+why);quit(1)
	return ok
func wait_for(test:Callable,seconds:float=45)->bool:
	for i in range(ceili(seconds*10)):
		if test.call():return true
		await create_timer(.1).timeout
	return test.call()
func fingerprint(g:Node)->int:
	var values:=PackedInt32Array()
	for x in range(-96,97,9):
		for z in range(-96,97,13):
			values.append(g.height_at(x,z))
			values.append(g.biome_at(x,z))
			for y in range(-11,-3):values.append(g.solid_at(Vector3i(x,y,z)))
	var water:Array=g.biome_water_beds.keys()
	water.sort()
	for p:Vector2i in water:values.append_array([p.x,p.y,g.biome_water_beds[p],g.biome_water_levels.get(p,0)])
	return hash(values)
func rooted_site(g:Node)->Vector3i:
	for x in range(-12,13):
		for z in range(-12,13):
			for dx in [3,12]:
				for dz in [3,12]:
					var p:=Vector2i(x*16+dx,z*16+dz)
					var top:int=g.height_at(p.x,p.y)
					if g.natural_tree_site_v3(p,top) and BIOME.surface_kind(p.x,p.y,top,SEED)==g.STONE:return Vector3i(p.x,top,p.y)
	return Vector3i(0,-999,0)
func marker_for(g:Node)->Vector3i:
	var keys:Array=g.biome_water_levels.keys()
	keys.sort_custom(func(a:Vector2i,b:Vector2i):return a.x<b.x or (a.x==b.x and a.y<b.y))
	for p:Vector2i in keys:
		if int(g.biome_water_levels[p])!=0:return Vector3i(p.x,g.biome_water_levels[p],p.y)
	return Vector3i.ZERO
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:bool=args[0]=="--lan-host-seed-v3"
	var resume:bool="resume" in args
	root.set_meta("reino_return_solo_args",PackedStringArray(["--world-seed-v3",str(SOLO_SEED)]))
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	var g:Node=current_scene
	g.set_physics_process(false)
	var l:Node=g.lan
	if not host:
		if not check(g.terrain_generation==0 and g.chunks.is_empty(),"guest stays unconfigured until host seed"):return
		if not check(await wait_for(func():return l.ready_for_play),"guest receives descriptor"):return
	if not check(g.terrain_generation==7 and g.terrain_seed==SEED and l.terrain_seed==SEED and l.terrain_generation==7 and l.ready_for_play,"same seed locked in host and guest"):return
	var root_cell:=rooted_site(g)
	if not check(root_cell.y!=-999,"same deterministic rocky tree site"):return
	g.ensure_dynamic_tree(g.sector_at(root_cell))
	if not check(g.solid_at(root_cell+Vector3i.UP)==g.WOOD,"rocky tree actual trunk above natural soil"):return
	print("TREE ROOT LAN FINGERPRINT ",fingerprint(g)," root=",root_cell," soil=",g.solid_at(root_cell)," world=",l.world_id)
	if host:
		var path:=SEEDS.path_for(SEED,true,7)
		var marker:=marker_for(g)
		if not check(l.world_path==path,"dedicated LAN seed save"):return
		if resume:
			if not check(g.changes.get(EDIT,0)==g.WOOD and g.removed_water_sources.has(marker) and g.solid_at(root_cell)==g.AIR,"same-seed edits and non-zero river source removal persisted"):return
		else:
			if not check(g.solid_at(root_cell)==g.DIRT,"new profile7 rocky root is dirt"):return
			g.changes[root_cell]=g.AIR
			g.changes[EDIT]=g.WOOD
			if not check(g.bucket_water_edit(marker,true),"native bucket removes river source"):return
		if not check(l.save_now(),"host saved snapshot"):return
		var data:Dictionary=STORE.read_valid(path,false,7,SEED)
		if not check(not data.is_empty() and STORE.read_valid(path,false,7,SEED+1).is_empty() and STORE.read_valid(path,false,6,SEED).is_empty() and STORE.read_valid(path,false,5,SEED).is_empty() and STORE.read_valid(path,false,4).is_empty(),"wrong-seed and legacy reads safely rejected"):return
		# CI must not launch the real guest before the host has finished
		# generating the world and committed the expected edits. A bounded
		# readiness marker avoids relying on runner CPU speed.
		var marker_file:=FileAccess.open("res://.godot/tree-soil-ready-"+("resume" if resume else "fresh"),FileAccess.WRITE)
		if not check(marker_file!=null,"host readiness marker"):return
		marker_file.store_string(l.world_id)
		marker_file.close()
		print("TREE ROOT LAN HOST READY")
		if not check(await wait_for(func():return l.participants.size()==2),"actual guest authenticated"):return
		if not check(await wait_for(func():return l.participants.size()==1),"actual guest acknowledged and left"):return
		var pid:=OS.get_process_id()
		g.leave_lan_session(true)
		await scene_changed
		g=current_scene
		g.set_physics_process(false)
		if not check(OS.get_process_id()==pid and not g.lan_mode and g.terrain_seed==SOLO_SEED,"host same process returns to saved solo seed"):return
		if not check(FileAccess.file_exists(path) and not FileAccess.file_exists(LAN.HOST_SAVE) and not FileAccess.file_exists(SEEDS.path_for(SEED,true,5)) and not FileAccess.file_exists(SEEDS.path_for(SEED,true,6)),"old LAN file never touched"):return
		print("TREE ROOT LAN HOST OK")
	else:
		if not check(g.changes.get(EDIT,0)==g.WOOD and g.removed_water_sources.has(marker_for(g)) and g.solid_at(root_cell)==g.AIR,"host edits and actual-height water marker synchronized"):return
		var pid:=OS.get_process_id()
		g.leave_lan_session(true)
		await scene_changed
		g=current_scene
		g.set_physics_process(false)
		if not check(OS.get_process_id()==pid and not g.lan_mode and g.terrain_seed==SOLO_SEED,"guest leaves LAN without restarting game"):return
		if not check(not FileAccess.file_exists(SEEDS.path_for(SEED,true,7)) and not FileAccess.file_exists(LAN.HOST_SAVE),"guest never writes host save"):return
		print("TREE ROOT LAN GUEST OK")
	quit(0)
