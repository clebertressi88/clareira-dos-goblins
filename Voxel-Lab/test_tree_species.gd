extends SceneTree
const LAB=preload("res://lab.gd")
const SPECIES=preload("res://wood_species.gd")
const SHAPE=preload("res://tree_species_shape.gd")
const SEEDS=preload("res://world_seeds.gd")
const LOOT=preload("res://tree_loot.gd")
const STORE=preload("res://lan_store.gd")
var fails:=0
var counts:Dictionary={}
var forms:Dictionary={}
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if ok:print("TREE SPECIES PASS: ",msg)
	else:fails+=1;printerr("TREE SPECIES FAIL: ",msg)
func world(profile:int,seed:int)->Node:
	var g:Node=LAB.new()
	g.terrain_generation=profile
	g.terrain_seed=seed
	g.world_biomes=profile>=3
	g.prepare_biome_water()
	g.make_trees()
	return g
func run()->void:
	for seed:int in [11123,324553,987654321]:
		var g:=world(10,seed)
		var legacy:=world(9,seed)
		var local_bad:=0
		var collected:=0
		var begin:=Time.get_ticks_msec()
		for x in range(-13,14):
			for z in range(-13,14):
				var key:=Vector2i(x,z)
				g.ensure_dynamic_tree(key)
				legacy.ensure_dynamic_tree(key)
				for pos:Vector2i in g.dynamic_trees.get(key,[]):
					if not g.tree_records.has(pos):continue
					var record:Dictionary=g.tree_records[pos]
					var species:int=record["species"]
					var trunks:Array=record["trunks"]
					var leaves:Array=record["leaves"]
					var biome:int=g.biome_at(pos.x,pos.y)
					var base:int=record["base"]
					counts[[biome,species]]=int(counts.get([biome,species],0))+1
					forms[[species,trunks.size(),leaves.size()]]=true
					collected+=1
					if species!=SHAPE.natural_species(pos,biome,seed) or g.block_at(trunks[0]+Vector3i.DOWN) not in [g.GRASS,g.DIRT] or g.village_wet_at(pos):local_bad+=1
					for p:Vector3i in trunks:
						if g.block_at(p)!=SPECIES.WOODS[species]:local_bad+=1
					for p:Vector3i in leaves:
						if g.leaf_tree_owner.get(p)==pos and (g.block_at(p)!=SPECIES.LEAVES[species] or not SHAPE.canopy_has(pos,base,species,p)):local_bad+=1
					var loot:Dictionary=g.tree_sapling_selection(pos)
					var n:=0
					for p:Vector3i in leaves:
						var drops:Array=g.natural_leaf_loot(p)
						n+=drops.count(SPECIES.SAPLINGS[species])
						if species!=0 and (8 in drops or 9 in drops):local_bad+=1
					if n!=loot["sites"].size() or n>3:local_bad+=1
					if not LOOT.valid_rows(LOOT.encode({pos:loot})):local_bad+=1
					if legacy.height_at(pos.x,pos.y)!=g.height_at(pos.x,pos.y):local_bad+=1
				for pos:Vector2i in legacy.dynamic_trees.get(key,[]):
					if legacy.tree_records.has(pos) and int(legacy.tree_records[pos]["species"])!=0:local_bad+=1
				g.unload_sector(key)
				legacy.unload_sector(key)
		check(local_bad==0 and collected>50,"seed %s: typed logs/leaves, soil and height; quota and valid save, %d trees, %dms"%[seed,collected,Time.get_ticks_msec()-begin])
		g.free();legacy.free()
	check(forms.size()>=4 and counts.has([4,2]) and counts.has([1,0]) and counts.has([1,1]),"recognizable species and canopy variation across forest/cold biomes")
	print("SPECIES FORMS ",forms.size()," COUNTS ",counts)
	var g:=world(10,11123)
	var origin:=Vector3i(1,15,1)
	for species in [1,2]:
		var p:=origin+Vector3i(species*5,0,0)
		for dx in range(-2,3):
			for dz in range(-2,3):
				g.changes[p+Vector3i(dx,-1,dz)]=g.GRASS
				for y in range(8):g.changes[p+Vector3i(dx,y,dz)]=g.AIR
		g.sapling_species[p]=species;g.plantings[p]=0.0
		var shape:Array=g.dense_canopy_rows(p)
		check(not shape.is_empty() and LOOT.valid_dense_canopy(Vector2i(p.x,p.z),p.y,shape,species),"typed accepted planted canopy validates")
		g.lan_apply_sapling_state(p,-2.0,shape,species)
		check(g.block_at(p)==SPECIES.WOODS[species] and not g.plantings.has(p),"typed sapling grows actual typed trunk")
		var rows:Array=g.lan_sapling_rows()
		check(STORE.valid_sapling_rows(rows[0],rows[1]),"typed mature tree row schema")
		var peer:=world(10,11123)
		peer.lan_apply_planted_rows(rows[1],rows[0])
		check(peer.block_at(p)==SPECIES.WOODS[species],"typed mature snapshot reconstructs species")
		peer.free()
		g.changes[p]=g.AIR
		for c:Vector3i in g.tree_records[Vector2i(p.x,p.z)]["trunks"]:g.changes[c]=g.AIR
		g.queue_tree_decay(Vector2i(p.x,p.z))
		check(g.lan_next_leaf_decay(1.4) is Vector3i,"species canopy enters normal independent leaf decay")
	g.free()
	check(SEEDS.NEW_PROFILE==10 and SEEDS.path_for(1,false,9)!=SEEDS.path_for(1,false,10) and SEEDS.path_for(1,true,9)!=SEEDS.path_for(1,true,10),"new profile tagged and isolated from old save")
	print("TREE SPECIES ERRORS ",fails)
	quit(1 if fails else 0)
