extends SceneTree
const LAN=preload("res://lan_session.gd")
const STORE=preload("res://lan_store.gd")
const WATER_GEOMETRY=preload("res://biome_water.gd")
const CLASSIC_EDIT:=Vector3i(-180,20,7)
const CAVERN_EDIT:=Vector3i(-179,20,7)
const BIOME_EDIT:=Vector3i(132,19,9)
const CANDIDATES: Array=[[
	Vector2i(0,-5),Vector2i(1,-5),Vector2i(0,-6),Vector2i(-7,0),Vector2i(-3,-4)
],[
	Vector2i(0,2),Vector2i(2,0),Vector2i(-3,0),Vector2i(0,3),Vector2i(1,2)
],[
	Vector2i(-13,0),Vector2i(-12,-1),Vector2i(-11,-2),Vector2i(-10,-3),Vector2i(-14,0)
],[
	Vector2i(8,0),Vector2i(2,-7),Vector2i(3,-6),Vector2i(4,-5),Vector2i(9,0)
],[
	Vector2i(-6,13),Vector2i(-5,14),Vector2i(-4,15),Vector2i(-3,16),Vector2i(-2,17)
]]
func _initialize() -> void: run.call_deferred()
func check(ok: bool,why: String) -> bool:
	if not ok: printerr("BIOME LAN FAIL: "+why); quit(1)
	return ok
func wait_for(test: Callable,seconds:=20.0) -> bool:
	for i in range(ceili(seconds*10.0)):
		if test.call(): return true
		await create_timer(.1).timeout
	return test.call()
func fixture(path:String,terrain:int,cell:Vector3i) -> bool:
	if FileAccess.file_exists(path): return true
	var profile:Dictionary={"pose":[.5,5.0,.5,0.0,0.0],"health":100,"slots":STORE.DEFAULT_SLOTS.duplicate(),"selected":1,"inventory":[]}
	var world:Dictionary={"format":STORE.FORMAT,"world_id":STORE.token(),"generation":0,"day_clock":10.0,"edits":[[cell.x,cell.y,cell.z,5]],"crops":[],"profiles":{"host":profile}}
	if terrain!=1: world["terrain_generation"]=terrain
	return STORE.write_atomic(path,world,false,terrain)
func inspect_biomes(game:Node) -> Array:
	var keys:Array[Vector2i]=[]
	for i in range(5):
		var choice:=Vector2i(99999,99999)
		for key:Vector2i in CANDIDATES[i]:
			if game.is_camp_sector(key): continue
			if i==1:
				var wet:=false
				for dz in [3,12]:
					for dx in [3,12]:
						if game.biome_water_regions.has(key*16+Vector2i(dx,dz)): wet=true
				if wet: continue
			if i==2:
				var high:=false
				for dz in range(0,16):
					for dx in range(0,16):
						if game.biome_at(key.x*16+dx,key.y*16+dz)==2 and game.height_at(key.x*16+dx,key.y*16+dz)>=4: high=true
				if not high: continue
			choice=key
			break
		if not check(choice.x!=99999,"sample for biome "+str(i)): return []
		game.ensure_dynamic_tree(choice)
		keys.append(choice)
	var blocks:=PackedInt32Array()
	var shape: Array=[]
	for i in range(5):
		var key:=keys[i]
		var center:=Vector2i(key.x*16+8,key.y*16+8)
		if not check(game.biome_at(center.x,center.y)==i,"biome coordinate"): return []
		var trees:Array=game.dynamic_trees[key]
		if not check((trees.size()==4 if i==1 else trees.size()==0 if i==3 else trees.size()<=1),"vegetation density "+str([i,trees])): return []
		var counts:Dictionary={}
		for dz in range(16):
			for dx in range(16):
				var x:=key.x*16+dx
				var z:=key.y*16+dz
				var h:int=game.height_at(x,z)
				var top:int=game.solid_at(Vector3i(x,h,z))
				counts[top]=int(counts.get(top,0))+1
				blocks.append(h)
				for y in range(-11,18): blocks.append(game.solid_at(Vector3i(x,y,z)))
		if not check((int(counts.get(game.SAND,0))>=196 if i==3 else int(counts.get(game.STONE,0))>0 if i==2 else int(counts.get(game.GRASS,0))>0),"distinct physical surface "+str([i,counts])): return []
		if i==4:
			if not check(trees.size()==1 and game.tree_records[trees[0]]["trunks"].size()>=5,"cold conifer high trunk"): return []
			var trunk:Array=game.tree_records[trees[0]]["trunks"]
			var leaves:Array=game.tree_records[trees[0]]["leaves"]
			if not check(leaves.any(func(p): return p.y<trunk.back().y-1) and leaves.has(trunk.back()+Vector3i.UP),"cold tapered tall canopy"): return []
		game.build_sector(key)
		var node:MeshInstance3D=game.chunks[key].get_node("Mesh")
		var combined:=PackedVector3Array()
		for j in range(node.mesh.get_surface_count()): combined.append_array(node.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX])
		shape.append([i,trees.size(),combined.size(),hash(combined),hash(counts)])
	print("BIOME LAN DISTINCT OK: region samples ",shape)
	return [hash(blocks),shape]

func inspect_water(game:Node) -> Array:
	var count:int=game.biome_water_beds.size()
	if not check(count>500 and count<=WATER_GEOMETRY.MAX_SOURCES and game.biome_water_regions.size()<10000,"bounded water geometry "+str(count)): return []
	var start:=Time.get_ticks_usec()
	game.recompute_water({},true)
	var elapsed:=Time.get_ticks_usec()-start
	var vertices:=PackedInt32Array()
	for lake:Vector4i in WATER_GEOMETRY.LAKES:
		var p:=Vector3i(lake.x,0,lake.y)
		if not check(game.natural_water_source_cell(p) and game.is_natural_water_source(p) and game.block_at(p)==game.WATER and game.block_at(p+Vector3i.DOWN)==game.WATER,"real lake depth"): return []
		var key:Vector2i=game.sector_at(p)
		game.build_sector(key)
		if not check(game.water_meshes.has(key) and game.water_meshes[key].mesh!=null,"actual visible lake mesh"): return []
	for x in range(WATER_GEOMETRY.RIVER_START,WATER_GEOMETRY.RIVER_END+1):
		var p:=Vector3i(x,0,WATER_GEOMETRY.river_z(x))
		if not check(game.block_at(p)==game.WATER and game.natural_water_source_cell(p),"continuous river centre"): return []
		vertices.append(p.z)
	var flooded:int=game.flooded.size()
	if not check(flooded<16000 and not game.natural_water_source_cell(Vector3i(10000,0,10000)),"finite source budget, distant dry"): return []
	for x in range(-84,130):
		for z in range(-55,80):
			if game.biome_water_beds.has(Vector2i(x,z)):
				for y in [-2,-1,0]: vertices.append(game.block_at(Vector3i(x,y,z)))
	print("BIOME LAN WATER OK: 3 lakes, continuous river length=133, sources=",count," flooded=",flooded," recompute_usec=",elapsed)
	return [count,flooded,hash(vertices)]

func run() -> void:
	var args:=OS.get_cmdline_user_args()
	var host:=args[0]=="--lan-host-biomas"
	var resume:bool="resume" in args
	var before1:=""
	var before2:=""
	if host:
		if not check(fixture(LAN.HOST_SAVE,1,CLASSIC_EDIT) and fixture(LAN.HOST_CAVERN_SAVE,2,CAVERN_EDIT),"legacy fixtures"): return
		before1=FileAccess.get_file_as_string(LAN.HOST_SAVE)
		before2=FileAccess.get_file_as_string(LAN.HOST_CAVERN_SAVE)
		if not check(not STORE.load_recovery(LAN.HOST_SAVE,false,3).get("ok",false) and not STORE.load_recovery(LAN.HOST_CAVERN_SAVE,false,3).get("ok",false),"profile guards"): return
	var game:Node=load("res://lab.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	var lan:Node=game.lan
	if not host:
		if not check(game.terrain_generation==0 and not game.world_biomes and game.chunks.is_empty() and not lan.ready_for_play,"guest has no provisional generation"): return
		game.build_sector(Vector2i.ZERO)
		if not check(game.chunks.is_empty(),"no rendering before host descriptor"): return
	if host:
		if not check(lan.ready_for_play and lan.world_path==LAN.HOST_BIOMES_SAVE,"separate biome host file"): return
		if not check(not game.changes.has(CLASSIC_EDIT) and not game.changes.has(CAVERN_EDIT),"old terrain edits never imported"): return
		if resume:
			if not check(game.changes.get(BIOME_EDIT,-1)==game.WOOD,"resumed biome edit"): return
		else: game.changes[BIOME_EDIT]=game.WOOD
	else:
		if not check(await wait_for(func(): return lan.ready_for_play,30),"guest descriptor ready "+lan.status): return
		if not check(game.changes.get(BIOME_EDIT,-1)==game.WOOD and not game.changes.has(CLASSIC_EDIT) and not game.changes.has(CAVERN_EDIT),"guest receives biome edits only"): return
	if not check(game.terrain_generation==3 and game.world_biomes and lan.terrain_generation==3 and lan.terrain_descriptor_received,"authoritative biome generation"): return
	var fingerprint:=inspect_biomes(game)
	if fingerprint.is_empty(): return
	var water:=inspect_water(game)
	if water.is_empty(): return
	fingerprint.append(water)
	var position:=Vector3(136.5,20.0,8.5)
	game.player.position=position
	game.ensure_near(position)
	game.hud_update()
	if not check(game.hud.text.contains("Bioma: Deserto"),"HUD name at desert"): return
	if host:
		if not check(lan.save_now(),"biome save"): return
		var world:Dictionary=STORE.load_recovery(LAN.HOST_BIOMES_SAVE,false,3).get("data",{})
		if not check(world.get("terrain_generation")==3 and not STORE.load_recovery(LAN.HOST_BIOMES_SAVE,false,1).get("ok",false) and not STORE.load_recovery(LAN.HOST_BIOMES_SAVE,false,2).get("ok",false),"biome marker"): return
		if not check(FileAccess.get_file_as_string(LAN.HOST_SAVE)==before1 and FileAccess.get_file_as_string(LAN.HOST_CAVERN_SAVE)==before2,"legacy saves unchanged"): return
		print("BIOME LAN HOST READY: terrain=3 world=",lan.world_id," fingerprint=",fingerprint)
		if not check(await wait_for(func(): return lan.participants.size()==2,30),"host sees guest"): return
		if not check(await wait_for(func(): return lan.participants.size()==1,30),"guest departed"): return
		if not check(lan.profiles.size()>=2 and lan.save_now(),"guest saved by host"): return
		if not check(FileAccess.get_file_as_string(LAN.HOST_SAVE)==before1 and FileAccess.get_file_as_string(LAN.HOST_CAVERN_SAVE)==before2,"classic/cavern still untouched"): return
		print("BIOME LAN HOST OK: world=",lan.world_id)
	else:
		print("BIOME LAN GUEST READY: terrain=3 world=",lan.world_id," fingerprint=",fingerprint)
		await create_timer(.5).timeout
		lan.begin_leave()
		if not check(await wait_for(func(): return lan.leave_finished,12) and lan.leave_ok,"host confirms guest save"): return
		if not check(not FileAccess.file_exists(LAN.HOST_SAVE) and not FileAccess.file_exists(LAN.HOST_CAVERN_SAVE) and not FileAccess.file_exists(LAN.HOST_BIOMES_SAVE) and not FileAccess.file_exists(game.SAVE_PATH),"guest writes no world"): return
		print("BIOME LAN GUEST OK: world=",lan.world_id)
	quit(0)
