extends RefCounted
# Pure pilot; not enabled for any existing terrain profile. All inputs are
# deterministic natural terrain callbacks, never edits, loaded chunks or time.
const REGION_SIZE:=128
const CHUNK_SIZE:=16
const REGION_MARGIN:=32
const MAX_ATTEMPTS:=24
const MAX_FOUNDATION:=2
const WORLD_EDGE:=100000
const MAX_Y:=24
const STONE:=3
const WOOD:=5
const PLANKS:=10
const GLASS:=47
const WORKBENCH:=15
const ROOF:=49
const BASE_OFFSETS: Array[Vector2i]=[Vector2i(-8,-6),Vector2i(8,-6),Vector2i(-8,6),Vector2i(8,6),Vector2i(0,-13)]
const BASE_FACING: Array[Vector2i]=[Vector2i.RIGHT,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN]
const CARDINALS: Array[Vector2i]=[Vector2i.RIGHT,Vector2i.LEFT,Vector2i.DOWN,Vector2i.UP]

static func region_at(p:Vector2i)->Vector2i:
	return Vector2i(floori(float(p.x)/REGION_SIZE),floori(float(p.y)/REGION_SIZE))
static func sector_at(p:Vector3i)->Vector2i:
	return Vector2i(floori(float(p.x)/CHUNK_SIZE),floori(float(p.z)/CHUNK_SIZE))
static func sector_region(key:Vector2i)->Vector2i:
	return region_at(key*CHUNK_SIZE)
static func turn(p:Vector2i,rot:int)->Vector2i:
	match posmod(rot,4):
		1: return Vector2i(-p.y,p.x)
		2: return -p
		3: return Vector2i(p.y,-p.x)
		_: return p
static func roll(region:Vector2i,salt:int,limit:int,seed:int=0)->int:
	return posmod(hash(Vector3i(region.x,region.y,salt if seed==0 else salt^seed)),limit)
static func ground(p:Vector2i,height:Callable,wet:Callable)->int:
	if absi(p.x)>=WORLD_EDGE-2 or absi(p.y)>=WORLD_EDGE-2 or bool(wet.call(p)):return -999
	return int(height.call(p.x,p.y))
static func cell(p:Vector2i,y:int)->Vector3i:
	return Vector3i(p.x,y,p.y)

# Footprints only; do not emit geometry until all houses and connected paths pass.
static func plan_house(center:Vector2i,facing:Vector2i,variant:int,height:Callable,wet:Callable,sloped:bool=false)->Dictionary:
	var right:=Vector2i(-facing.y,facing.x)
	var half_width:=3 if variant==1 else 2
	var half_depth:=2
	var side_max:=half_width-1 if sloped else half_width
	var low:=MAX_Y
	var high:=-999
	var columns:Dictionary={}
	for side in range(-half_width,side_max+1):
		for front in range(-half_depth,half_depth+1):
			var p:=center+right*side+facing*front
			var y:=ground(p,height,wet)
			if y==-999:return {}
			low=mini(low,y)
			high=maxi(high,y)
			columns[p]=y
	if high-low>MAX_FOUNDATION or high+8>MAX_Y:return {}
	var floor_y:=high+1
	var door:=center+facing*half_depth
	var approach:=door+facing
	var outside:=ground(approach,height,wet)
	if outside==-999 or absi(floor_y-outside)>MAX_FOUNDATION+1:return {}
	var plan:Dictionary={"center":center,"facing":facing,"right":right,"variant":variant,"width":half_width,"depth":half_depth,"floor":floor_y,"columns":columns,"door":door,"approach":approach}
	if sloped:
		# Even-numbered side columns put the ridge between two opposing
		# wedges. The one-voxel eaves are guaranteed dry, clear and in bounds.
		plan["side_max"]=side_max
		plan["wall_height"]=4 if variant==2 else 3
		var roof:Dictionary={}
		var high_left:=roof_turn(right)
		var high_right:=roof_turn(-right)
		for side in range(-half_width-1,half_width+1):
			var rise:=half_width+1+side if side<0 else half_width-side
			var roof_y:=floor_y+int(plan.wall_height)+rise
			for front in range(-half_depth-1,half_depth+2):
				var p:=center+right*side+facing*front
				var y:=ground(p,height,wet)
				if y==-999 or roof_y<=y or roof_y>MAX_Y or roof_y-y>10:return {}
				roof[p]=[roof_y,high_left if side<0 else high_right]
		plan["roof"]=roof
	return plan

# The roof's unrotated slope rises toward world +Z. Matches the
# existing player's four quarter-turn orientations exactly.
static func roof_turn(high:Vector2i)->int:
	match high:
		Vector2i.RIGHT:return 1
		Vector2i.UP:return 2
		Vector2i.LEFT:return 3
		_:return 0

static func path_add(p:Vector2i,paths:Dictionary,terrain:Dictionary,occupied:Dictionary,height:Callable,wet:Callable)->bool:
	if occupied.has(p):return false
	if paths.has(p):return true
	var y:=ground(p,height,wet)
	if y==-999:return false
	terrain[p]=y
	paths[p]=y
	return true

static func plan_paths(center:Vector2i,rot:int,houses:Array,occupied:Dictionary,height:Callable,wet:Callable)->Dictionary:
	var paths:Dictionary={}
	var terrain:Dictionary={}
	# Two-sided main lane; final optional cabin terminates the north spur.
	for z in range(-10,9):
		for x in range(-1,2):
			if not path_add(center+turn(Vector2i(x,z),rot),paths,terrain,occupied,height,wet):return {}
	for h:Dictionary in houses:
		var approach:Vector2i=h.approach
		if not path_add(approach,paths,terrain,occupied,height,wet):return {}
		var p:=approach
		# Follow inward facing direction until crossing the main lane.
		var inward:Vector2i=h.facing
		for i in range(12):
			if (posmod(rot,2)==0 and p.x==center.x) or (posmod(rot,2)==1 and p.y==center.y):break
			p+=inward
			if not path_add(p,paths,terrain,occupied,height,wet):return {}
		# The north variant faces along the main lane and its approach already
		# meets it. A raised door step is at most one voxel above the path.
		paths[approach]=maxi(int(paths[approach]),int(h.floor)-1)
		if abs(int(paths[approach])-int(h.floor))>1:return {}
	# Minimal grade by raising lower route cells, max two blocks of foundation.
	# Never cut the natural ground or expose a cave.
	for passes in range(12):
		var altered:=false
		for p:Vector2i in paths.keys():
			for d:Vector2i in CARDINALS:
				var q:=p+d
				if not paths.has(q):continue
				var required_y:=int(paths[q])-1
				if int(paths[p])>=required_y:continue
				if required_y-int(terrain[p])>MAX_FOUNDATION:return {}
				paths[p]=required_y
				altered=true
		if not altered:break
	for p:Vector2i in paths:
		if int(paths[p])-int(terrain[p])>MAX_FOUNDATION:return {}
		for d:Vector2i in CARDINALS:
			if paths.has(p+d) and absi(int(paths[p])-int(paths[p+d]))>1:return {}
	for h:Dictionary in houses:
		if absi(int(paths[h.approach])-int(h.floor))>1:return {}
	# At least one public entrance meets the untouched terrain, not a raised
	# platform with an inaccessible cliff at both ends.
	var exits:Array[Vector2i]=[]
	for exit_x in range(-1,2):
		var end:=center+turn(Vector2i(exit_x,8),rot)
		var outside:=center+turn(Vector2i(exit_x,9),rot)
		var outside_y:=ground(outside,height,wet)
		if outside_y!=-999 and not occupied.has(outside) and absi(int(paths[end])-outside_y)<=1:exits.append(outside)
	if exits.is_empty():return {}
	return {"heights":paths,"terrain":terrain,"exits":exits}

static func emit_house(h:Dictionary,blocks:Dictionary)->void:
	var center:Vector2i=h.center
	var right:Vector2i=h.right
	var facing:Vector2i=h.facing
	var floor_y:=int(h.floor)
	var width:=int(h.width)
	var depth:=int(h.depth)
	var variant:=int(h.variant)
	for side in range(-width,width+1):
		for front in range(-depth,depth+1):
			var p:=center+right*side+facing*front
			for y in range(int(h.columns[p])+1,floor_y):blocks[cell(p,y)]=STONE
			blocks[cell(p,floor_y)]=PLANKS
			var edge:=absi(side)==width or absi(front)==depth
			var corner:=absi(side)==width and absi(front)==depth
			var door:bool=p==h.door
			if edge:
				for y in range(1,4):
					if door and y<=2:continue
					var glass:=y==2 and ((absi(side)==width and front==0) or (front==-depth and side==0))
					blocks[cell(p,floor_y+y)]=WOOD if corner else (GLASS if glass else PLANKS)
			var rise:=0 if variant==2 else mini(2,width-absi(side))
			var roof_y:=floor_y+4+rise
			blocks[cell(p,roof_y)]=PLANKS
			# Close the end gables, not the interior air.
			if absi(front)==depth:
				for y in range(floor_y+4,roof_y):blocks[cell(p,y)]=WOOD if side==0 else PLANKS
	# Open, two-block-tall doorway; no stateful door/chest/loot generated.

# Profile 8 only: solid wood eave slopes, uninterrupted apex and filled
# gable ends. Interior remains hollow; doorway remains two blocks high.
static func emit_sloped_house(h:Dictionary,blocks:Dictionary,turns:Dictionary)->void:
	var center:Vector2i=h.center
	var right:Vector2i=h.right
	var facing:Vector2i=h.facing
	var floor_y:=int(h.floor)
	var width:=int(h.width)
	var side_max:=int(h.side_max)
	var depth:=int(h.depth)
	var wall_height:=int(h.wall_height)
	for side in range(-width,side_max+1):
		for front in range(-depth,depth+1):
			var p:=center+right*side+facing*front
			for y in range(int(h.columns[p])+1,floor_y):blocks[cell(p,y)]=STONE
			blocks[cell(p,floor_y)]=PLANKS
			var side_edge:=side in [-width,side_max]
			var front_edge:=absi(front)==depth
			if side_edge or front_edge:
				for y in range(1,wall_height+1):
					if p==h.door and y<=2:continue
					var window:=y==2 and ((side_edge and front==0) or (front==-depth and side==0))
					blocks[cell(p,floor_y+y)]=WOOD if side_edge and front_edge else (GLASS if window else PLANKS)
			if front_edge:
				# Close vertical triangular end wall all the way to its
				# matching wedge; the actual inclined top is not a cube.
				var roof_y:=int(h.roof[p][0])
				for y in range(floor_y+wall_height+1,roof_y):
					blocks[cell(p,y)]=WOOD if side in [-1,0] else PLANKS
	for p:Vector2i in h.roof:
		var info:Array=h.roof[p]
		var roof_cell:=cell(p,int(info[0]))
		blocks[roof_cell]=ROOF
		turns[roof_cell]=int(info[1])

static func plan_region(region:Vector2i,height:Callable,wet:Callable,biome:Callable,stable_climate:Callable=Callable(),seed:int=0,sloped:bool=false)->Dictionary:
	# One opportunity per region, with gaps; minimum inter-region center spacing
	# is at least 65 blocks even when neighboring candidates jitter toward one another.
	# New seeded worlds have rare, clustered settlements: 3/20 eligible
	# regions instead of the legacy 3/4 (80% fewer opportunities).
	if seed==0:
		if roll(region,9461,4)==0:return {}
	elif roll(region,9461,20,seed)>=3:return {}
	var origin:=region*REGION_SIZE
	for attempt in range(MAX_ATTEMPTS):
		var center:=origin+Vector2i(REGION_MARGIN+roll(region,100+attempt*7,REGION_SIZE-2*REGION_MARGIN,seed),REGION_MARGIN+roll(region,103+attempt*7,REGION_SIZE-2*REGION_MARGIN,seed))
		if absi(center.x)<48 and absi(center.y)<48:continue
		var center_biome:=int(biome.call(center.x,center.y))
		if stable_climate.is_valid() and not bool(stable_climate.call(center.x,center.y)):continue
		var rot:=roll(region,710+attempt,4,seed)
		var count:=4+roll(region,792,2,seed)
		var houses:Array=[]
		var occupied:Dictionary={}
		var roof_claimed:Dictionary={}
		var valid:=true
		var variety:=roll(region,880,3,seed)
		for i in range(count):
			var offset:=BASE_OFFSETS[i]
			if i<4:
				offset+=Vector2i(roll(region,1200+attempt*31+i*2,3,seed)-1,roll(region,1201+attempt*31+i*2,3,seed)-1)
			var home_center:=center+turn(offset,rot)
			if stable_climate.is_valid() and (not bool(stable_climate.call(home_center.x,home_center.y)) or int(biome.call(home_center.x,home_center.y))!=center_biome):
				valid=false
				break
			var h:=plan_house(home_center,turn(BASE_FACING[i],rot),(variety+i)%3,height,wet,sloped)
			if h.is_empty():
				valid=false
				break
			for p:Vector2i in h.columns:
				if occupied.has(p):
					valid=false
					break
				occupied[p]=true
			if not valid:break
			if sloped:
				for p:Vector2i in h.roof:
					if roof_claimed.has(p):
						valid=false
						break
					roof_claimed[p]=true
			if not valid:break
			houses.append(h)
		if not valid:continue
		var path_plan:=plan_paths(center,rot,houses,occupied,height,wet)
		if path_plan.is_empty():continue
		var blocks:Dictionary={}
		var turns:Dictionary={}
		for h in houses:
			if sloped:emit_sloped_house(h,blocks,turns)
			else:emit_house(h,blocks)
		for p:Vector2i in path_plan.heights:
			var top:=int(path_plan.heights[p])
			for y in range(int(path_plan.terrain[p]),top+1):blocks[cell(p,y)]=STONE
			occupied[p]=true
		# Retain exactly the existing campsite's one workbench/mission interaction.
		# No NPC, chest, door state, new item or loot table.
		var bench_house:Dictionary=houses[0]
		var bench_column:Vector2i=bench_house.center-bench_house.facing
		var bench:=cell(bench_column,int(bench_house.floor)+1)
		blocks[bench]=WORKBENCH
		var by_sector:Dictionary={}
		for p:Vector3i in blocks:
			var key:=sector_at(p)
			if not by_sector.has(key):by_sector[key]={}
			by_sector[key][p]=blocks[p]
		# Reserve a two-block halo to exclude existing tree canopies; no loaded
		# tree history, no player edits and no extra nodes.
		var reserved:Dictionary={}
		var reservations:=occupied.duplicate()
		if sloped:reservations.merge(roof_claimed,true)
		for p:Vector2i in reservations:
			for dx in range(-2,3):
				for dz in range(-2,3):reserved[p+Vector2i(dx,dz)]=true
		var plan:Dictionary={"region":region,"center":center,"biome":center_biome,"houses":houses,"paths":path_plan.heights,"path_terrain":path_plan.terrain,"exits":path_plan.exits,"blocks":blocks,"sectors":by_sector,"reserved":reserved,"bench":bench}
		if sloped:plan["roof_turns"]=turns
		return plan
	return {}

static func sector_blocks(plan:Dictionary,key:Vector2i)->Dictionary:
	return plan.get("sectors",{}).get(key,{})

static func reserves_tree(plan:Dictionary,p:Vector2i)->bool:
	return plan.get("reserved",{}).has(p)
