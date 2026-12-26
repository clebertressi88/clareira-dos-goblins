extends SceneTree
const W=preload("res://distributed_water.gd")
const LAND=preload("res://biome_transition_prototype.gd")
const SEEDS=preload("res://world_seeds.gd")
const STORE=preload("res://lan_store.gd")
const SEED:=1705441059
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("DISTRIBUTED WATER FAIL: "+msg)
	return ok
func fingerprint(plan:Dictionary)->int:
	var keys:Array=plan["levels"].keys()
	keys.sort()
	var rows:Array=[]
	for p:Vector2i in keys:rows.append([p,plan["levels"][p],plan["beds"][p]])
	keys=plan["banks"].keys()
	keys.sort()
	for p:Vector2i in keys:rows.append([p,plan["banks"][p]])
	return hash(rows)
func pure()->void:
	var start:=Time.get_ticks_usec()
	var wet_count:=0
	var dry_count:=0
	var rivers:=0
	var cells:=0
	var max_wet:=0
	var seeds:=[1,324553,SEED,2147483647,9972]
	var regions:Array[Vector2i]=[Vector2i(0,0),Vector2i(-2,-1),Vector2i(3,3),Vector2i(-4,-4),Vector2i(3,-4),Vector2i(-4,3),Vector2i(12,12),Vector2i(-13,-13),Vector2i(12,-13),Vector2i(-13,12)]
	for seed:int in seeds:
		var a:=W.new(seed)
		var b:=W.new(seed)
		var hashes:Dictionary={}
		for key:Vector2i in regions:
			var g:Dictionary=a.geometry(key)
			hashes[key]=fingerprint(g)
			var levels:Dictionary=g["levels"]
			var banks:Dictionary=g["banks"]
			if levels.is_empty():dry_count+=1
			else:wet_count+=1
			if not g["centerline"].is_empty():rivers+=1
			max_wet=maxi(max_wet,levels.size())
			cells+=levels.size()
			for p:Vector2i in levels:
				var h:int=levels[p]
				check(W.key_for(p)==key and W.point_ok(p,key,W.EDGE),"wet geometry owns region and avoids spawn")
				check(int(g["beds"][p])<h and int(g["beds"][p])<=LAND.smooth_height(p.x,p.y,seed),"bed strictly below water, never raised")
				for d:Vector2i in W.DIRS:
					var q:=p+d
					if levels.has(q):check(absi(int(levels[q])-h)<=1,"adjacent water level at most one step")
					else:check(mini(LAND.smooth_height(q.x,q.y,seed),int(banks.get(q,99)))>=h,"dry bank not below water")
			for p:Vector2i in banks:
				check(W.key_for(p)==key and int(banks[p])<=LAND.smooth_height(p.x,p.y,seed),"bank only cut inside owning region")
		for i in range(regions.size()-1,-1,-1):
			var key:Vector2i=regions[i]
			check(fingerprint(b.geometry(key))==hashes[key],"same seed independent of reversed visit order")
		# Force eviction and return to first region, with no map-wide precompute.
		for i in range(70):a.geometry(Vector2i(i+30,-i-50))
		check(a.cache.size()<=W.CACHE_LIMIT and a.order.size()<=W.CACHE_LIMIT and fingerprint(a.geometry(regions[0]))==hashes[regions[0]],"bounded eviction and deterministic revisit")
	check(wet_count>15 and dry_count>5 and rivers>5 and max_wet<800,"varied density and actual distant waterways")
	print("DISTRIBUTED PURE regions=",regions.size()*seeds.size()," wet=",wet_count," dry=",dry_count," rivers=",rivers," wet_cells=",cells," max_per_region=",max_wet," elapsed_ms=",float(Time.get_ticks_usec()-start)/1000.0)
func source_for(game:Node,key:Vector2i)->Vector3i:
	var g:Dictionary=game.distributed_water.geometry(key)
	for p:Vector2i in g["levels"]:
		return Vector3i(p.x,int(g["levels"][p]),p.y)
	return Vector3i(0,-999,0)
func run()->void:
	pure()
	check(SEEDS.NEW_PROFILE==10 and SEEDS.path_for(1,false,9)!=SEEDS.path_for(1,false,10) and SEEDS.path_for(1,true,9)!=SEEDS.path_for(1,true,10) and SEEDS.world_tag(9)=="unified-v5" and SEEDS.path_for(SEED,false,9)!=SEEDS.path_for(SEED,false,8),"new generation uses separate path")
	root.set_meta("reino_world_boot_args",PackedStringArray(["--world-seed-v5",str(SEED)]))
	var started:=Time.get_ticks_usec()
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	var game:Node=current_scene
	game.set_physics_process(false)
	check(game.terrain_generation==9 and game.terrain_seed==SEED and game.active_save_path()==SEEDS.path_for(SEED,false,9),"actual profile9 entry")
	print("DISTRIBUTED STARTUP ms=",float(Time.get_ticks_usec()-started)/1000.0," active=",game.distributed_active.size()," flooded=",game.flooded.size())
	var near:=source_for(game,Vector2i(-2,-1))
	check(near.y!=-999 and game.natural_water_source_cell(near) and game.block_at(near)==game.WATER and game.solid_at(near)==game.AIR,"distant immutable water query before loading")
	var original:=fingerprint(game.distributed_water.geometry(W.key_for(Vector2i(near.x,near.z))))
	var pos:=Vector3(near)+Vector3(.5,.4,.5)
	game.player.position=pos
	started=Time.get_ticks_usec()
	game.ensure_near(pos)
	print("DISTRIBUTED LOAD near ms=",float(Time.get_ticks_usec()-started)/1000.0," flooded=",game.flooded.size()," cache=",game.distributed_water.cache.size())
	check(game.flooded.has(near) and game.in_water(pos) and game.water_meshes.has(game.sector_at(near)),"loaded lake actually swims and renders")
	check(game.bucket_water_edit(near,true) and game.removed_water_sources.has(near),"native bucket edit far from spawn")
	check(STORE.valid_water_rows([],[[near.x,near.y,near.z]],9,SEED) and not STORE.valid_water_rows([],[[near.x,near.y+1,near.z]],9,SEED),"remote removal validation exact height")
	var final_water:bool=game.water_target.has(near)
	var final_cost:int=int(game.target_levels.get(near,-1))
	check(game.save_lab(),"edited new world saved")
	var far:=source_for(game,Vector2i(-13,12))
	check(far.y!=-999,"second distant lake")
	pos=Vector3(far)+Vector3(.5,.4,.5)
	game.player.position=pos
	started=Time.get_ticks_usec()
	game.ensure_near(pos)
	print("DISTRIBUTED LOAD far ms=",float(Time.get_ticks_usec()-started)/1000.0," flooded=",game.flooded.size()," active=",game.distributed_active.size()," cache=",game.distributed_water.cache.size())
	check(game.flooded.has(far) and game.in_water(pos),"water thousands of blocks from origin loaded")
	check(not game.flooded.has(near) and not game.distributed_active.has(W.key_for(Vector2i(near.x,near.z))),"old simulation water unloaded")
	check((game.block_at(near)==game.WATER)==final_water and game.distributed_inactive_cost(near)==final_cost,"inactive edited source query equals final loaded flow")
	pos=Vector3(near)+Vector3(.5,.4,.5)
	game.player.position=pos
	game.ensure_near(pos)
	check(fingerprint(game.distributed_water.geometry(W.key_for(Vector2i(near.x,near.z))))==original and game.removed_water_sources.has(near),"return reconstructs unchanged natural geometry and retains edit")
	check(game.flooded.has(near)==final_water and int(game.water_level.get(near,-1))==final_cost,"reactivated edited source agrees with inactive query")
	check(game.save_lab(),"returned world saved")
	root.set_meta("reino_world_boot_args",PackedStringArray(["--world-seed-v5",str(SEED)]))
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	game=current_scene
	game.set_physics_process(false)
	check(game.terrain_generation==9 and game.removed_water_sources.has(near) and fingerprint(game.distributed_water.geometry(W.key_for(Vector2i(near.x,near.z))))==original,"solo reopen preserved source edit and shape")
	print("DISTRIBUTED WATER TEST errors=",errors)
	quit(0 if errors==0 else 1)
