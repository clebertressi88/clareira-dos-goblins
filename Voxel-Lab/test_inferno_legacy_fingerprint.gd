extends SceneTree
## Run against untouched .111 and Inferno candidate: these exact rows must
## match for every old terrain profile. No generated save is written.
const EXPECTED:=[288022093,2532724055,2973399846,3794389351,4169067786,4071340552,4071340552,4071340552,4071340552,4071340552,4071340552]
func _initialize()->void:run.call_deferred()
func run()->void:
	var g:Node=load("res://lab.tscn").instantiate()
	root.add_child(g);g.set_process(false);g.set_physics_process(false)
	await process_frame
	var errors:=0
	for variant:int in range(11):
		var profile:=1 if variant==0 else variant
		g.terrain_generation=profile
		g.terrain_seed=987654 if profile>=5 else 0
		g.world_biomes=variant==0 or profile>=3
		g.changes.clear();g.feature_blocks.clear();g.dynamic_trees.clear();g.tree_records.clear()
		g.trunk_tree_owner.clear();g.leaf_tree_owner.clear();g.suppressed_trees.clear()
		g.height_cache.clear();g.biome_cache.clear();g.cavern_mask_cache.clear();g.cavern_tile_cache.clear()
		g.village_region_cache.clear();g.village_sector_cache.clear()
		g.prepare_biome_water()
		var rows:Array=[]
		for x:int in [-257,-64,-33,-17,0,17,112,231,384]:
			for z:int in [-177,-69,-34,0,19,33,192]:
				rows.append([x,z,g.height_at(x,z),g.biome_at(x,z)])
				for y:int in range(-12,25):
					var p:=Vector3i(x,y,z)
					rows.append(g.solid_at(p))
					if y<=0:rows.append(g.natural_water_source_cell(p))
		var result:=hash(rows)
		print("LEGACY PROFILE ",profile," biomes=",g.world_biomes," fingerprint=",result)
		if result!=EXPECTED[variant]:
			errors+=1
			printerr("LEGACY FINGERPRINT MISMATCH: profile ",profile)
	print("LEGACY FINGERPRINT errors=",errors)
	quit(0 if errors==0 else 1)
