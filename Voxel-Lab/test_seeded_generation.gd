extends SceneTree
const BIOME=preload("res://biome_transition_prototype.gd")
const VILLAGES=preload("res://village_generator.gd")
const WATER=preload("res://biome_water.gd")
const CAVES=preload("res://cavern_generator.gd")
const LAN=preload("res://lan_store.gd")
func _initialize()->void:run.call_deferred()
func check(ok:bool,why:String)->bool:
	if not ok:printerr("SEEDED GENERATION FAIL: "+why);quit(1)
	return ok
func run()->void:
	var total_regions:=441
	var legacy_count:=0
	var legacy_houses:=0
	var all_new_count:=0
	var all_new_houses:=0
	var opportunity_legacy:=0
	var opportunity_new:=0
	var fingerprints:Array[int]=[]
	for seed:int in [0,11123,324553,987654321]:
		var count:=0
		var homes:=0
		var opportunities:=0
		var centers:Array[Vector2i]=[]
		var source_geometry:=WATER.prepare(seed)
		var source_beds:Dictionary=source_geometry.beds
		var wets:Dictionary=source_geometry.regions
		var height:Callable=func(x:int,z:int):return mini(BIOME.smooth_height(x,z,seed),int(source_beds.get(Vector2i(x,z),99)))
		var wet:Callable=func(p:Vector2i):return wets.has(p)
		var biome:Callable=func(x:int,z:int):return BIOME.dominant(x,z,seed)
		var stable:Callable=func(x:int,z:int):return BIOME.stable_climate(x,z,seed)
		for region_x in range(-10,11):
			for region_z in range(-10,11):
				var region:=Vector2i(region_x,region_z)
				var eligible:=VILLAGES.roll(region,9461,4,0)!=0 if seed==0 else VILLAGES.roll(region,9461,20,seed)<3
				if eligible:opportunities+=1
				var result:=VILLAGES.plan_region(region,height,wet,biome,stable,seed)
				if result.is_empty():continue
				if not check(result.houses.size() in [4,5] and result.paths.size()>20,"each settlement is grouped and walkable, never an isolated house"):return
				for center:Vector2i in centers:
					if not check(center.distance_to(result.center)>=64.0,"settlements do not overlap"):return
				centers.append(result.center)
				count+=1
				homes+=result.houses.size()
		if seed==0:
			legacy_count=count;legacy_houses=homes;opportunity_legacy=opportunities
		else:
			all_new_count+=count;all_new_houses+=homes;opportunity_new+=opportunities
			fingerprints.append(hash(centers))
		print("SEEDED DENSITY seed=",seed," eligible=",opportunities," villages=",count," houses=",homes," regions=",total_regions)
		if seed!=0:
			if not check(count>0 and opportunities>0 and opportunities<total_regions/3,"rare but nonzero grouped villages"):return
			var sample:=Vector3i(source_beds.keys()[0].x,0,source_beds.keys()[0].y)
			if not check(WATER.natural_source_cell(sample,seed) and LAN.valid_water_rows([],[[sample.x,0,sample.z]],5,seed),"seeded water and exact save validation agree"):return
			var cave_mask:=CAVES.column_mask(65,61,5,seed)
			if not check(cave_mask==CAVES.column_mask(65,61,5,seed),"cave deterministic"):return
			for x in range(-8,9):
				for z in range(-8,9):
					var tile:=Vector2i(x,z)
					for d:Vector2i in CAVES.DIRECTIONS:
						if not check(CAVES.edge_enabled(tile,tile+d,seed)==CAVES.edge_enabled(tile+d,tile,seed),"cave edges symmetric across sectors"):return
	if not check(opportunity_new*1.0/(3*opportunity_legacy)<.35,"rare opportunity at least 65% fewer"):return
	if not check(legacy_count>0 and all_new_count*1.0/(3*legacy_count)<.40,"real village density at least 60% fewer"):return
	if not check(fingerprints[0]!=fingerprints[1] and fingerprints[1]!=fingerprints[2],"villages vary by seed"):return
	print("SEEDED GENERATION OK: legacy ",legacy_count," villages/",legacy_houses," homes; new average ",all_new_count/3.0," villages/",all_new_houses/3.0," homes; opportunities reduction ",100.0*(1.0-opportunity_new*1.0/(3*opportunity_legacy)),"%")
	quit(0)
