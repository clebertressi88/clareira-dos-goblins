extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const GEN=preload("res://biome_transition_prototype.gd")
const VILLAGES=preload("res://village_generator.gd")
const WATER=preload("res://biome_water.gd")
func _initialize()->void: run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok: printerr("VILLAGES LAN FAIL: "+msg); quit(1)
	return ok
func wait_for(test:Callable,seconds:float=25)->bool:
	for i in range(ceili(seconds*10)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func fixture(path:String,profile:int,cell:Vector3i)->bool:
	if FileAccess.file_exists(path): return true
	var p:Dictionary={"pose":[.5,5.0,.5,0.0,0.0],"health":100,"slots":STORE.DEFAULT_SLOTS.duplicate(),"selected":1,"inventory":[]}
	var world:Dictionary={"format":STORE.FORMAT,"world_id":STORE.token(),"generation":0,"day_clock":10.0,"edits":[[cell.x,cell.y,cell.z,5]],"crops":[],"profiles":{"host":p}}
	if profile!=1: world["terrain_generation"]=profile
	return STORE.write_atomic(path,world,false,profile)
func find_village(g:Node)->Dictionary:
	for rz in range(-2,3):
		for rx in range(-2,3):
			var plan:Dictionary=g.village_plan(Vector2i(rx,rz))
			if not plan.is_empty(): return plan
	return {}
func stable_plan_hash(plan:Dictionary)->int:
	var keys:Array=plan.blocks.keys()
	keys.sort_custom(func(a:Vector3i,b:Vector3i): return a.x<b.x if a.x!=b.x else a.y<b.y if a.y!=b.y else a.z<b.z)
	var rows:=PackedInt32Array()
	for p:Vector3i in keys: rows.append_array([p.x,p.y,p.z,int(plan.blocks[p])])
	return hash(rows)
func inspect_terrain(g:Node)->Array:
	var values:=PackedInt32Array()
	var max_step:=0
	for z in range(-196,-145):
		for x in range(60,111):
			var h:int=g.height_at(x,z)
			values.append(h)
			values.append(g.biome_at(x,z))
			max_step=maxi(max_step,absi(h-int(g.height_at(x+1,z))))
			max_step=maxi(max_step,absi(h-int(g.height_at(x,z+1))))
	if not check(max_step<=2 and g.height_at(88,-175)==g.height_at(89,-175),"cliff softened in actual profile4 geometry"): return []
	if not check(GEN.tree_density(10,-31)>0 and GEN.tree_density(10,-32)>GEN.tree_density(10,-31),"spawn blend works"): return []
	g.recompute_water({},true)
	if not check(g.biome_water_beds.size()==916,"same bounded natural water geometry"): return []
	for lake:Vector4i in WATER.LAKES:
		var p:=Vector3i(lake.x,0,lake.y)
		if not check(g.is_natural_water_source(p) and g.block_at(p)==g.WATER and g.block_at(p+Vector3i.DOWN)==g.WATER,"actual new world lake"): return []
		var key:Vector2i=g.sector_at(p)
		g.build_sector(key)
		if not check(g.water_meshes.has(key) and g.water_meshes[key].mesh!=null,"lake actual water mesh"): return []
	for x in range(WATER.RIVER_START,WATER.RIVER_END+1):
		var p:=Vector3i(x,0,WATER.river_z(x))
		if not check(g.is_natural_water_source(p) and g.block_at(p)==g.WATER,"continuous river"): return []
	print("VILLAGES TERRAIN OK: max_step=",max_step," water_sources=",g.biome_water_beds.size()," fingerprint=",hash(values))
	return [hash(values),max_step,g.biome_water_beds.size()]
func run()->void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host-vilas"
	var resume:bool="resume" in args
	var paths:Array[String]=[LAN.HOST_SAVE,LAN.HOST_CAVERN_SAVE,LAN.HOST_BIOMES_SAVE]
	var before:Array[String]=[]
	if host:
		for i in range(3):
			if not check(fixture(paths[i],i+1,Vector3i(-181+i,20,7)),"legacy world fixture"): return
			before.append(FileAccess.get_file_as_string(paths[i]))
			if not check(not STORE.load_recovery(paths[i],false,4).get("ok",false),"old profile rejected as 4"): return
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	var l:Node=g.lan
	if not host:
		if not check(g.terrain_generation==0 and g.chunks.is_empty(),"no guessed chunks before descriptor"): return
		if not check(await wait_for(func():return l.ready_for_play,40),"guest descriptor delivered"): return
	if not check(g.terrain_generation==4 and l.terrain_generation==4 and l.terrain_seed==GEN.SEED and l.terrain_descriptor_received,"host profile and seed locked before terrain"): return
	var terrain:=inspect_terrain(g)
	if terrain.is_empty(): return
	var plan:=find_village(g)
	if not check(not plan.is_empty() and plan.houses.size() in [4,5] and g.block_at(plan.bench)==g.WORKBENCH,"actual village houses and functional bench without loading chunks"): return
	var house:Dictionary=plan.houses[0]
	var center:Vector2i=house.center
	var front:Vector2i=house.door
	var side:Vector2i=house.right
	var approach:Vector2i=house.approach
	var floor_y:=int(house.floor)
	var target:=Vector3i(front.x+side.x,floor_y+1,front.y+side.y)
	if not check(plan.blocks.get(target)==g.PLANKS,"village edit cell in wall"): return
	var mesh_keys:Array=plan.sectors.keys()
	mesh_keys.sort_custom(func(a:Vector2i,b:Vector2i):return a.x<b.x if a.x!=b.x else a.y<b.y)
	for key:Vector2i in mesh_keys:
		g.ensure_dynamic_tree(key)
		for origin:Vector2i in g.dynamic_trees.get(key,[]):
			if not check(not VILLAGES.reserves_tree(plan,origin),"trees do not invade buildings or roads"): return
		g.build_sector(key)
		if not check(g.chunks.has(key) and g.chunks[key].get_node("Mesh").mesh!=null,"actual village chunk mesh"): return
		for p:Vector3i in plan.sectors[key]:
			if p==target and resume: continue
			if not check(g.block_at(p)==plan.blocks[p],"pure generated house/path block exactly matches plan"): return
	for path:Vector2i in plan.paths:
		for direction:Vector2i in VILLAGES.CARDINALS:
			if plan.paths.has(path+direction) and not check(absi(int(plan.paths[path])-int(plan.paths[path+direction]))<=1,"walkable paths"): return
	if not check(g.block_at(Vector3i(front.x,floor_y+1,front.y))==g.AIR and g.block_at(Vector3i(front.x,floor_y+2,front.y))==g.AIR,"open doorway"): return
	if not check(g.block_at(target)==(g.AIR if resume else g.PLANKS),"edited house wall persists after restart"): return
	var key:Vector2i=g.sector_at(target)
	g.unload_sector(key)
	if not check(g.block_at(target)==(g.AIR if resume else g.PLANKS),"village geometry independent of loaded sectors"): return
	g.village_region_cache.clear()
	g.village_sector_cache.clear()
	g.build_sector(key)
	var again:Dictionary=g.village_plan(plan.region)
	if not check(stable_plan_hash(again)==stable_plan_hash(plan),"deterministic regenerate after eviction"): return
	print("VILLAGES PLAN OK: region=",plan.region," houses=",plan.houses.size()," mesh_sectors=",mesh_keys.size()," blocks=",plan.blocks.size()," hash=",stable_plan_hash(plan)," world=",l.world_id," terrain=",terrain)
	if host:
		if not check(l.world_path==LAN.HOST_VILLAGES_SAVE and l.save_now(),"profile4 separate save path"): return
		var saved:Dictionary=STORE.load_recovery(LAN.HOST_VILLAGES_SAVE,false,4).get("data",{})
		if not check(int(saved.get("terrain_seed",0))==GEN.SEED and int(saved.get("terrain_generation",0))==4,"saved seed marker"): return
		var invalid:Dictionary=saved.duplicate(true)
		invalid["terrain_seed"]=GEN.SEED+1
		if not check(not STORE.valid_world(invalid,4) and not STORE.valid_world(saved,3),"reject mismatched seed and profile"): return
		print("VILLAGES LAN HOST READY")
		if not check(await wait_for(func():return l.participants.size()==2,50),"guest admitted"): return
		if not check(await wait_for(func():return l.participants.size()==1,50),"guest left"): return
		if not check(g.block_at(target)==g.AIR and g.changes.get(target,-1)==g.AIR and l.save_now(),"guest mined generated block and host saved override"): return
		for i in range(3):
			if not check(FileAccess.get_file_as_string(paths[i])==before[i],"legacy saves byte exact"): return
		print("VILLAGES LAN HOST OK")
	else:
		if not resume:
			var pos:=Vector3(approach.x+.5,int(plan.paths[approach])+1.05,approach.y+.5)
			if not check(g.position_is_clear(pos),"safe accessible village approach"): return
			g.player.position=pos
			g.ensure_near(pos)
			await create_timer(.5).timeout
			var token:int=l.request_mining_begin(target,0)
			if not check(token>0 and await wait_for(func():return l.mining_feedback_for(token).get("status","")=="begun",10),"host acknowledged generated wall ticket"): return
			if not check(await wait_for(func():return Time.get_ticks_msec()>=int(l.mining_feedback_for(token).get("ready_at",0)),10),"host wall duration elapsed"): return
			l.request_mining_finish(target,0,token)
			if not check(await wait_for(func():return g.block_at(target)==g.AIR and l.mining_feedback_for(token).get("status","")=="done",10),"real ENet mines generated wall block exactly once"): return
		l.begin_leave()
		if not check(await wait_for(func():return l.leave_finished,10) and l.leave_ok,"guest leave acknowledged"): return
		for path:String in paths+[LAN.HOST_VILLAGES_SAVE,g.SAVE_PATH]:
			if not check(not FileAccess.file_exists(path),"guest never writes world save"): return
		print("VILLAGES LAN GUEST OK")
	quit(0)
