extends SceneTree
const V=preload("res://village_generator.gd")
const SEEDS=preload("res://world_seeds.gd")
const STORE=preload("res://lan_store.gd")
const SOLO=preload("res://solo_store.gd")
const SEED:=324553
var errors:=0
func _initialize()->void:run.call_deferred()
func check(ok:bool,msg:String)->bool:
	if not ok:errors+=1;printerr("VILLAGE ROOF FAIL: "+msg)
	else:print("VILLAGE ROOF OK: "+msg)
	return ok
func find_village(g:Node)->Dictionary:
	for x in range(-5,6):
		for z in range(-5,6):
			var plan:Dictionary=g.village_plan(Vector2i(x,z))
			if not plan.is_empty():return plan
	return {}
func roof_high(turn:int)->Vector2i:
	return [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][turn]
func plan_valid(plan:Dictionary)->bool:
	if plan.is_empty() or plan.houses.size() not in [4,5] or not plan.has("roof_turns"):return false
	var roof_claimed:Dictionary={}
	for h:Dictionary in plan.houses:
		var center:Vector2i=h.center
		var right:Vector2i=h.right
		var facing:Vector2i=h.facing
		var side_max:int=h.side_max
		var width:int=h.width
		var depth:int=h.depth
		var floor_y:int=h.floor
		if h.roof.size()!=(2*width+2)*(2*depth+3) or h.columns.size()!=2*width*(2*depth+1):return false
		var left_peak:=int(h.roof[center-right][0])
		if left_peak!=int(h.roof[center][0]) or left_peak<=int(h.roof[center-right*(width+1)][0]):return false
		for side in range(-width-1,width+1):
			for front in range(-depth-1,depth+2):
				var column:=center+right*side+facing*front
				if roof_claimed.has(column):return false
				roof_claimed[column]=true
				var info:Array=h.roof[column]
				var c:=V.cell(column,int(info[0]))
				if plan.blocks.get(c,0)!=49 or plan.roof_turns.get(c,-1)!=int(info[1]) or roof_high(int(info[1]))!=(right if side<0 else -right):return false
				if not V.reserves_tree(plan,column) or not V.reserves_tree(plan,column+Vector2i(2,2)):return false
				# Every sloped row climbs exactly one voxel toward its ridge.
				if side< -1 and int(h.roof[column+right][0])!=int(info[0])+1:return false
				if side>0 and int(h.roof[column-right][0])!=int(info[0])+1:return false
				# The end gables have no holes below the actual inclined roof.
				if side>=-width and side<=side_max and absi(front)==depth:
					for y in range(floor_y+int(h.wall_height)+1,int(info[0])):
						if plan.blocks.get(V.cell(column,y),0) not in [5,10]:return false
		if plan.blocks.get(V.cell(h.door,floor_y+1),0)!=0 or plan.blocks.get(V.cell(h.door,floor_y+2),0)!=0:return false
		if abs(int(plan.paths[h.approach])-floor_y)>1:return false
	return plan.roof_turns.size()==roof_claimed.size()
func real_roof_rays(g:Node,plan:Dictionary)->bool:
	# Two opposing incline directions in an actual generated sector collision.
	var h:Dictionary=plan.houses[0]
	var center:Vector2i=h.center
	var right:Vector2i=h.right
	for p:Vector2i in [center-right,center]:
		var info:Array=h.roof[p]
		var c:=V.cell(p,int(info[0]))
		g.build_sector(g.sector_at(c))
		await physics_frame;await physics_frame;await process_frame
		var direction:=Vector3(roof_high(int(info[1])).x,0,roof_high(int(info[1])).y)
		var middle:=Vector3(c)+Vector3(.5,0,.5)
		var points:Array[Vector3]=[middle-direction*.3,middle+direction*.3]
		var hit_y:Array[float]=[]
		for point:Vector3 in points:
			var ray:=PhysicsRayQueryParameters3D.create(point+Vector3.UP*1.8,point+Vector3.DOWN*.1,1)
			var hit:Dictionary=g.get_world_3d().direct_space_state.intersect_ray(ray)
			if hit.is_empty():return false
			hit_y.append(float(hit.position.y))
		if absf(hit_y[0]-(float(c.y)+.296))>.055 or absf(hit_y[1]-(float(c.y)+.824))>.055:return false
		if g.village_roof_turn(c)!=int(info[1]) or g.changes.has(c) or g.structure_orientation.has(c):return false
	return true
func real_door(g:Node,plan:Dictionary)->bool:
	var h:Dictionary=plan.houses[0]
	var c:=V.cell(h.door,int(h.floor)+1)
	g.build_sector(g.sector_at(c))
	await physics_frame;await process_frame
	var d:=Vector3(h.facing.x,0,h.facing.y)
	var point:=Vector3(c)+Vector3(.5,.4,.5)
	var ray:=PhysicsRayQueryParameters3D.create(point+d*.8,point-d*.8,1)
	return g.get_world_3d().direct_space_state.intersect_ray(ray).is_empty() and g.block_at(c)==0 and g.block_at(c+Vector3i.UP)==0
func run()->void:
	# Pure flat ground lets us inspect every offset/variant and count villages,
	# separately from a single game's real terrain.
	var elevation:=func(_x:int,_z:int):return 2
	var dry:=func(_p:Vector2i):return false
	var biome:=func(_x:int,_z:int):return 0
	var old_count:=0;var new_count:=0;var four:=false;var five:=false;var variants:Dictionary={}
	for x in range(-5,6):
		for z in range(-5,6):
			var region:=Vector2i(x,z)
			var old:=V.plan_region(region,elevation,dry,biome,Callable(),SEED)
			var current:=V.plan_region(region,elevation,dry,biome,Callable(),SEED,true)
			if not old.is_empty():
				old_count+=1
				if old.has("roof_turns") or 49 in old.blocks.values():check(false,"legacy generated roof changed")
			if current.is_empty():continue
			new_count+=1
			if not plan_valid(current):check(false,"valid pure plan "+str(region))
			four=four or current.houses.size()==4;five=five or current.houses.size()==5
			for h:Dictionary in current.houses:variants[h.variant]=true
	check(new_count>0 and new_count>=old_count*.8 and four and five and variants.size()==3,"rarity preserved, both four/five homes and three variants")
	print("VILLAGE ROOF counts flat old=",old_count," new=",new_count)
	var test_house:=V.plan_house(Vector2i(300,300),Vector2i.RIGHT,0,elevation,dry,true)
	var wet_beiral:=func(p:Vector2i):return p==Vector2i(300,297)
	check(not test_house.is_empty() and V.plan_house(Vector2i(300,300),Vector2i.RIGHT,0,elevation,wet_beiral,true).is_empty(),"overhang rejects water even outside footprint")
	# Actual public boot path, not direct injection of a plan.
	root.set_meta("reino_world_boot_args",PackedStringArray(["--world-seed-v4",str(SEED)]))
	change_scene_to_file("res://lab.tscn");await scene_changed
	var g:Node=current_scene;g.set_physics_process(false)
	if not check(g.terrain_generation==8 and g.terrain_seed==SEED and g.active_save_path()==SEEDS.path_for(SEED,false,8),"new profile8 boot and dedicated path"):quit(1);return
	var plan:=find_village(g)
	if not check(plan_valid(plan),"actual seeded world village"):quit(1);return
	check(plan==g.village_plan(plan.region),"deterministic actual plan")
	for col:Vector2i in plan.houses[0].roof:
		if g.village_wet_at(col) or g.natural_tree_site_v3(col,g.height_at(col.x,col.y)):check(false,"roof reservation against water/trees")
	check(await real_roof_rays(g,plan),"actual generated opposite slope mesh/collision in world")
	check(await real_door(g,plan),"actual accessible doorway collision")
	var h:Dictionary=plan.houses[0]
	var col:Vector2i=h.center
	var c:=V.cell(col,int(h.roof[col][0]))
	g.player.position=Vector3(c)+Vector3(.5,-.5,.5)
	check(g.player_dig_block(c)==49 and g.block_at(c)==0,"generated roof break edits one cell")
	check(g.save_lab(),"solo profile8 save")
	var saved:=SOLO.read_valid(SEEDS.path_for(SEED,false,8),true,8,SEED)
	check(not saved.is_empty() and SOLO.read_valid(SEEDS.path_for(SEED,false,8),true,7,SEED).is_empty() and SOLO.read_valid(SEEDS.path_for(SEED,false,8),true,8,SEED+1).is_empty(),"profile and seed locked in save")
	g.load_lab(true)
	check(g.block_at(c)==0 and g.village_roof_turn(c)==0 and g.block_at(c+Vector3i(0,0,0))==0,"saved natural roof removal remains")
	check(SEEDS.path_for(SEED,false,7)!=SEEDS.path_for(SEED,false,8) and SEEDS.path_for(SEED,true,7)!=SEEDS.path_for(SEED,true,8),"no world path alias")
	print("VILLAGE ROOF ERRORS ",errors)
	quit(0 if errors==0 else 1)
