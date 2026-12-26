extends SceneTree
const I=preload("res://inferno_generator.gd")
const SEEDS=preload("res://world_seeds.gd")
const SOLO=preload("res://solo_store.gd")
const STORE=preload("res://lan_store.gd")
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->void:
	if not ok:
		errors+=1
		printerr("INFERNO GENERATION FAIL: "+why)
func until(fn:Callable,seconds:=30.0)->bool:
	for _n in range(ceili(seconds*10.0)):
		if fn.call():return true
		await create_timer(.1).timeout
	return fn.call()
func fingerprint(g:Node)->Array:
	var result:Array=[]
	for x:int in [-144,-64,-17,0,5,8,31,63,65,130,253]:
		for z:int in [-93,-17,0,2,17,64,132]:
			var c:Vector4i=g.inferno_column(x,z)
			result.append(c)
			for y:int in [-12,-6,-3,-1,0,2,7,11,16,20,23,24]:
				var p:=Vector3i(x,y,z)
				result.append(g.solid_at(p))
				result.append(g.inferno_lava_cell(p))
				result.append(g.natural_water_source_cell(p))
	return result
func pure_proof()->void:
	var fingerprints:Array[int]=[]
	var started:=Time.get_ticks_usec()
	for seed:int in [1,12345678,2147483647]:
		var kinds:Dictionary={};var fluids:Dictionary={};var ores:Dictionary={};var heights:Dictionary={}
		var f:Array=[]
		for z:int in range(-288,289,8):
			for x:int in range(-288,289,8):
				var c:=I.describe_column(x,z,seed)
				check(c==I.describe_column(x,z,seed),"pure repeat")
				kinds[c.z]=true;fluids[c.w]=int(fluids.get(c.w,0))+1;heights[c.x]=true
				f.append(c)
				check(c.y-c.x>=10 and c.y<=20 and c.x>=-7,"room dimensions")
				check(I.block_for_column(x,I.MIN_Y,z,seed,c)==I.BEDROCK and I.block_for_column(x,I.MAX_Y,z,seed,c)==I.BEDROCK,"sealed floor/ceiling")
				for y:int in [c.x-1,c.x,c.y,c.y+1]:
					var k:=I.block_for_column(x,y,z,seed,c)
					if k in [I.COAL,I.IRON]:ores[k]=true
				if c.w==I.LAVA:
					check(c.x<I.LAVA_Y and I.block_for_column(x,I.LAVA_Y,z,seed,c)==I.LAVA and I.block_for_column(x,I.LAVA_Y+1,z,seed,c)==I.AIR,"contained lava")
		check(kinds.size()==4 and heights.size()>=8,"all four biomes and relief per seed")
		check(fluids.has(I.LAVA) and int(fluids[I.LAVA])<f.size()/2,"lava pools not all terrain")
		check(ores.has(I.COAL) and ores.has(I.IRON),"ore access")
		check(I.tree_site(-6,5,seed,I.describe_column(-6,5,seed)) and I.tree_site(8,6,seed,I.describe_column(8,6,seed)),"starter wood")
		for p:Vector3i in I.spring_cells(Vector2i.ZERO,seed):
			check(I.block_at(p.x,p.y,p.z,seed)==I.WATER and I.spring_source(p,seed),"starter spring source")
		fingerprints.append(hash(f))
		print("INFERNO SEED ",seed," fingerprint=",fingerprints.back()," fluids=",fluids," heights=",heights.size())
	check(fingerprints[0]!=fingerprints[1] and fingerprints[1]!=fingerprints[2] and fingerprints[0]!=fingerprints[2],"different seeds change geometry")
	var elapsed:float=(Time.get_ticks_usec()-started)/1000.0
	check(elapsed<10000.0,"bounded pure generation")
	print("INFERNO PURE elapsed_ms=",elapsed)
func run()->void:
	Engine.max_fps=60
	var args:=OS.get_cmdline_user_args()
	if args.is_empty():
		pure_proof()
		print("INFERNO PURE errors=",errors);quit(0 if errors==0 else 1);return
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_physics_process(false)
	await process_frame
	if g.lan_mode:
		if g.lan.hosting and g.lan.ready_for_play:
			var suffix:="resume" if "resume" in args else "fresh"
			var ready:=FileAccess.open("res://.godot/inferno-generation-ready-"+suffix,FileAccess.WRITE)
			ready.store_string(g.lan.world_id);ready.close()
		if not await until(func():return g.lan.ready_for_play and (g.lan.participants.size()==2 if g.lan.hosting else g.lan.avatars.has(1))):
			check(false,"LAN ready");quit(1);return
		check(g.terrain_generation==11 and g.terrain_seed==987654,"descriptor correct")
		check(g.position_is_clear(g.player.position) and g.player.position.y<I.MAX_Y-2,"LAN spawn below cap")
		var mark:=hash(fingerprint(g))
		print("INFERNO LAN FINGERPRINT ",mark," world=",g.lan.world_id)
		var host:bool=g.lan.hosting
		var path:=SEEDS.path_for(987654,true,11)
		if host:
			check(g.lan.world_path==path and g.lan.save_now(),"LAN persistent host save")
			var rec:=STORE.load_recovery(path,false,11,987654)
			check(bool(rec.get("ok",false)) and bool(rec.get("exists",false)),"LAN save valid")
			check(not STORE.valid_world(rec.get("data",{}),10,987654),"LAN profile cannot alias normal")
			await create_timer(2.0).timeout
		else:
			check(g.lan.terrain_generation==11,"guest authoritative generation")
			await create_timer(.6).timeout
		print("INFERNO LAN ",("host" if host else "guest")," errors=",errors)
		quit(0 if errors==0 else 1);return
	check(g.terrain_generation==11 and g.terrain_seed==987654,"solo launch profile")
	check(g.player.position.y<I.MAX_Y-2 and g.position_is_clear(g.player.position),"solo spawn inside cavern")
	check(g.camera_sky_exposure()==0.0 and g.day_sun.light_energy==0.0,"no outdoor skylight")
	check(g.block_at(Vector3i(5,-1,2))==I.WATER,"actual water visible")
	check(g.feature_blocks.has(Vector3i(-6,1,5)) and g.block_at(Vector3i(-6,1,5))==5,"actual starter tree")
	check(g.solid_at(Vector3i(0,I.MAX_Y,0))==I.BEDROCK and not g.position_is_clear(Vector3(.5,25.0,.5)),"unbreakable ceiling cap")
	var before:=hash(fingerprint(g))
	g.inferno_columns.clear()
	check(hash(fingerprint(g))==before,"cache eviction stable")
	var started:=Time.get_ticks_usec()
	for z:int in range(-1,2):
		for x:int in range(-1,2):g.build_sector(Vector2i(x,z))
	var elapsed:=float(Time.get_ticks_usec()-started)/1000.0
	print("INFERNO CHUNKS 9 elapsed_ms=",elapsed)
	check(elapsed<15000.0 and g.inferno_columns.size()<=32768,"bounded mesh and cache")
	var source:=Vector3i(5,-1,2)
	check(g.bucket_water_edit(source,true) and g.removed_water_sources.has(source),"natural spring bucket mechanism")
	var cell:=Vector3i(3,3,3)
	g.change_stock(g.PLANKS,1)
	check(g.place_block(cell,g.PLANKS),"build in cavern")
	check(g.save_lab(),"solo save")
	var path:=SEEDS.path_for(987654,false,11)
	check(path!=SEEDS.path_for(987654,true,11) and path!=SEEDS.path_for(987654,false,10),"independent world paths")
	check(g.active_save_path()==path and bool(SOLO.recover(path,true,11,987654).get("exists",false)),"solo save valid")
	check(not SOLO.valid_data(SOLO.recover(path,true,11,987654).get("data",{}),true,10,987654),"solo profile cannot alias normal")
	g.changes.erase(cell)
	g.removed_water_sources.erase(source)
	g.load_lab(true)
	check(g.block_at(cell)==g.PLANKS,"reload exact placed edit")
	check(g.removed_water_sources.has(source),"removed natural source persisted")
	print("INFERNO SOLO errors=",errors)
	quit(0 if errors==0 else 1)
