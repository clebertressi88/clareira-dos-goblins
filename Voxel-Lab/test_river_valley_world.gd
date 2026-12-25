extends SceneTree
const SEEDS=preload("res://world_seeds.gd")
const RIVER=preload("res://river_valleys.gd")
const OLD=preload("res://biome_water.gd")
const LAND=preload("res://biome_transition_prototype.gd")
const STORE=preload("res://lan_store.gd")
const SOLO=preload("res://solo_store.gd")
const SEED:=324553
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->void:
	if not ok:errors+=1;printerr("RIVER WORLD FAIL: "+msg)
func open(args:PackedStringArray)->Node:
	root.set_meta("reino_world_boot_args",args)
	change_scene_to_file("res://lab.tscn")
	await scene_changed
	current_scene.set_physics_process(false)
	return current_scene
func fingerprint(g:Node)->Array:
	var entries:Array=[]
	for p:Vector2i in g.biome_water_beds:
		entries.append([p,g.height_at(p.x,p.y),int(g.biome_water_levels.get(p,0))])
	return entries
func key(k:Key,down:bool)->void:
	var e:=InputEventKey.new()
	e.physical_keycode=k;e.keycode=k;e.pressed=down
	Input.parse_input_event(e)
func swim_out(g:Node,wet:Vector2i,d:Vector2i,level:int)->bool:
	var flat:=Vector3(d.x,0,d.y)
	var q:=wet+d
	g.player.position=Vector3(wet.x+.5,level+.05,wet.y+.5)
	g.player.rotation.y=atan2(-flat.x,-flat.z)
	g.player.velocity=Vector3.ZERO
	g.ensure_near(g.player.position)
	g.build_sector(g.sector_at(Vector3i(wet.x,level,wet.y)))
	g.build_sector(g.sector_at(Vector3i(q.x,level,q.y)))
	g.menu_open=false;g.inventory_open=false;g.command_open=false
	g.set_physics_process(true)
	await create_timer(.14).timeout
	key(KEY_W,true);key(KEY_SPACE,true)
	var escaped:=false
	for i in range(60):
		await create_timer(.05).timeout
		var pos:Vector3=g.player.position
		if (pos-Vector3(wet.x+.5,level+.05,wet.y+.5)).dot(flat)>.8 and pos.y>=level+.94:
			escaped=true;break
	key(KEY_W,false);key(KEY_SPACE,false)
	g.set_physics_process(false)
	return escaped
func assess(g:Node,seed:int)->void:
	var geometry:=RIVER.prepare(seed)
	check(g.biome_water_levels==geometry.levels,"actual source placement equals pure geometry")
	var wet_edges:=0
	var leak:=0
	var crossings:=0
	var source_checks:=0
	for p:Vector2i in geometry.levels:
		var level:int=geometry.levels[p]
		var source:=Vector3i(p.x,level,p.y)
		if g.block_at(source)!=g.WATER or not g.is_natural_water_source(source):source_checks+=1
		for d:Vector2i in RIVER.DIRECTIONS:
			var q:=p+d
			if geometry.levels.has(q):continue
			wet_edges+=1
			if g.solid_at(Vector3i(q.x,level,q.y))==g.AIR:leak+=1
			if g.height_at(q.x,q.y)==level and g.height_at(p.x,p.y)>=level-2:crossings+=1
	check(source_checks==0,"all generated sources filled, no ghost cells")
	check(leak==0,"no water side suspended over lower bare land")
	check(crossings>wet_edges/2,"shallow accessible shores")
	# The actual flood engine must not create an initial lateral vertical
	# curtain elsewhere: all river flood columns are inside the wet map.
	var spill:=0
	for cell:Vector3i in g.flooded:
		if Vector2(cell.x-g.POND.x,cell.z-g.POND.y).length()<8:continue
		if not geometry.levels.has(Vector2i(cell.x,cell.z)):spill+=1
	check(spill==0,"no flow outside initial waterway footprint")
	# Chunk boundary crossing, adjacent bank source and water mesh generated.
	var cross_chunk:=false
	var anchor:=Vector3i.ZERO
	for p:Vector2i in geometry.levels:
		var q:=p+Vector2i.RIGHT
		if geometry.levels.has(q) and g.sector_at(Vector3i(p.x,0,p.y))!=g.sector_at(Vector3i(q.x,0,q.y)):
			cross_chunk=true;anchor=Vector3i(p.x,geometry.levels[p],p.y);break
	check(cross_chunk,"river crosses chunk boundary")
	if cross_chunk:
		g.player.position=Vector3(anchor)+Vector3(.5,1.5,.5)
		g.ensure_near(g.player.position)
		g.build_sector(g.sector_at(anchor))
		g.build_sector(g.sector_at(anchor+Vector3i.RIGHT))
		check(g.chunks.has(g.sector_at(anchor)) and g.chunks.has(g.sector_at(anchor+Vector3i.RIGHT)),"both boundary chunk meshes build")
	# Actual native movement from water to generated dry shore, using
	# the player's ordinary W + Space controls, not a teleport across it.
	var tried:=0
	var previous_x:=-10000
	var positions:Array=geometry.levels.keys()
	positions.sort_custom(func(a:Vector2i,b:Vector2i):return a.x<b.x or (a.x==b.x and a.y<b.y))
	for p:Vector2i in positions:
		if p.x-previous_x<30:continue
		var level:int=geometry.levels[p]
		for d:Vector2i in RIVER.DIRECTIONS:
			var q:=p+d
			var r:=q+d
			if geometry.levels.has(q) or geometry.levels.has(r) or g.height_at(q.x,q.y)!=level or g.height_at(r.x,r.y)>level+1:continue
			if g.solid_at(Vector3i(q.x,level+1,q.y))!=g.AIR or g.solid_at(Vector3i(r.x,level+2,r.y))!=g.AIR:continue
			check(await swim_out(g,p,d,level),"native swim exit at "+str(p)+" bank "+str(q))
			tried+=1;previous_x=p.x
			break
		if tried>=3:break
	check(tried==3,"three widely separated generated-shore traversals")
	print("RIVER WORLD seed=",seed," sources=",geometry.levels.size()," bank_edges=",wet_edges," traversable_edges=",crossings," spill=",spill)
func run()->void:
	var legacy:Node=await open(PackedStringArray(["--world-seed",str(SEED)]))
	check(legacy.terrain_generation==5 and legacy.biome_water_beds==OLD.prepare(SEED)["beds"],"legacy profile5 unchanged")
	var legacy_fp:=fingerprint(legacy)
	legacy.change_stock(3,9)
	check(legacy.save_lab(),"save legacy seeded world")
	var old_path:=SEEDS.path_for(SEED,false,5)
	# Public player command starts a distinct profile6 even for identical numeric seed.
	check(legacy.world_command(PackedStringArray(["/mundo","novo",str(SEED)]))=="","new public world command")
	await scene_changed
	var g:Node=current_scene
	g.set_physics_process(false)
	check(g.terrain_generation==6 and g.active_save_path()==SEEDS.path_for(SEED,false,6) and g.stock(3)!=9,"distinct save and inventory")
	var old_bytes:=FileAccess.get_file_as_bytes(old_path)
	await assess(g,SEED)
	var fp:=fingerprint(g)
	# Native bucket removes a non-zero-height immutable river source, and
	# server-side source-row validation enforces its exact height.
	var src:=Vector3i.ZERO
	for p:Vector2i in g.biome_water_levels:
		if int(g.biome_water_levels[p])!=0:
			src=Vector3i(p.x,g.biome_water_levels[p],p.y);break
	check(src!=Vector3i.ZERO and g.bucket_water_edit(src,true),"native bucket collects river source at its actual height")
	check(g.removed_water_sources.has(src) and STORE.valid_water_rows([],[[src.x,src.y,src.z]],6,SEED),"authoritative exact source removal accepted")
	check(not STORE.valid_water_rows([],[[src.x,src.y+1,src.z]],6,SEED),"forged source altitude rejected")
	check(g.save_lab(),"save profile6 source edit")
	var new_path:String=g.active_save_path()
	check(not SOLO.read_valid(new_path,true,6,SEED).is_empty() and SOLO.read_valid(new_path,true,5,SEED).is_empty() and SOLO.read_valid(new_path,true,6,SEED+1).is_empty(),"profile and seed collision rejected")
	g=await open(PackedStringArray(["--world-seed-v2",str(SEED)]))
	check(fingerprint(g)==fp and g.removed_water_sources.has(src),"profile6 reload exact geometry and removed source")
	check(FileAccess.get_file_as_bytes(old_path)==old_bytes,"old profile5 bytes untouched")
	legacy=await open(PackedStringArray(["--world-seed",str(SEED)]))
	check(fingerprint(legacy)==legacy_fp and legacy.stock(3)==9,"old profile5 world reload same")
	for seed:int in [1,11123]:
		g=await open(PackedStringArray(["--world-seed-v2",str(seed)]))
		await assess(g,seed)
	print("RIVER WORLD errors=",errors)
	quit(1 if errors else 0)
