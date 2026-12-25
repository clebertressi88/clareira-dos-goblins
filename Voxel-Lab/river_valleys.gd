extends RefCounted
# Immutable profile 6 only. Profiles 1–5 keep original terrain.
const OLD=preload("res://biome_water.gd")
const LAND=preload("res://biome_transition_prototype.gd")
const SEARCH_WIDTH:=12
const DIRECTIONS:=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
static func raw_height(p:Vector2i,seed:int,cache:Dictionary)->int:
	if not cache.has(p):cache[p]=LAND.smooth_height(p.x,p.y,seed)
	return int(cache[p])

# Continuous low-cost route between lakes, at most one sideways step per x.
static func route(seed:int,offset:Vector2i,cache:Dictionary)->Dictionary:
	var costs:Dictionary={OLD.river_z(OLD.RIVER_START)+offset.y:0.0}
	var parents:Dictionary={}
	for x in range(OLD.RIVER_START+1,OLD.RIVER_END+1):
		var nominal:=OLD.river_z(x)+offset.y
		var next:Dictionary={}
		var row:Dictionary={}
		var lo:=nominal-SEARCH_WIDTH
		var hi:=nominal+SEARCH_WIDTH
		if x==OLD.RIVER_END:lo=nominal;hi=nominal
		for z in range(lo,hi+1):
			var p:=Vector2i(x+offset.x,z)
			var tc:=float(raw_height(p,seed,cache))*.75+float(raw_height(p+Vector2i.UP,seed,cache)+raw_height(p+Vector2i.DOWN,seed,cache))*.125
			var best:=INF
			var chosen:=z
			for dz in [-1,0,1]:
				var previous:int=z+dz
				if not costs.has(previous):continue
				var c:=float(costs[previous])+tc+absf(float(z-nominal))*.055+absf(float(dz))*.12
				if c<best:best=c;chosen=previous
			if is_finite(best):next[z]=best;row[z]=chosen
		costs=next
		parents[x]=row
	var result:Dictionary={}
	var z:=OLD.river_z(OLD.RIVER_END)+offset.y
	if not costs.has(z):
		for x in range(OLD.RIVER_START,OLD.RIVER_END+1):result[x+offset.x]=OLD.river_z(x)+offset.y
		return result
	for x in range(OLD.RIVER_END,OLD.RIVER_START-1,-1):
		result[x+offset.x]=z
		if x>OLD.RIVER_START:z=int(parents[x][z])
	return result

static func station(p:Vector2i,offset:Vector2i)->int:
	# End lakes flat; third lake disconnected.
	if p.x>OLD.RIVER_END+offset.x+OLD.LAKES[1].z:return 10000
	return clampi(p.x-offset.x,OLD.RIVER_START+OLD.LAKES[0].z,OLD.RIVER_END-OLD.LAKES[1].z)

static func prepare(seed:int)->Dictionary:
	var cache:Dictionary={}
	var offset:=OLD.offset_for_seed(seed)
	var wet:Dictionary={}
	for lake:Vector4i in OLD.LAKES:
		for z in range(lake.y-lake.w,lake.y+lake.w+1):
			for x in range(lake.x-lake.z,lake.x+lake.z+1):
				var dx:=float(x-lake.x)/float(lake.z)
				var dz:=float(z-lake.y)/float(lake.w)
				var radial:=dx*dx+dz*dz
				if radial<=1.0:wet[Vector2i(x,z)+offset]=2 if radial<=.45 else 1
	var centerline:=route(seed,offset,cache)
	for x:int in centerline:
		var width:=1 if posmod(x-offset.x,19)<7 else 2
		for dz in range(-width,width+1):
			var p:=Vector2i(x,int(centerline[x])+dz)
			wet[p]=maxi(int(wet.get(p,0)),2 if dz==0 else 1)
	# Ceiling from natural low points and dry banks: never raise terrain.
	var caps:Dictionary={}
	for p:Vector2i in wet:
		var st:=station(p,offset)
		var cap:=raw_height(p,seed,cache)
		for d:Vector2i in DIRECTIONS:
			if not wet.has(p+d):cap=mini(cap,raw_height(p+d,seed,cache))
		caps[st]=mini(int(caps.get(st,99)),cap)
	var stages:Array=caps.keys()
	stages.erase(10000)
	stages.sort()
	if int(caps[stages[0]])<int(caps[stages.back()]):stages.reverse()
	# Monotone downstream, at most one block per step.
	for i in range(1,stages.size()):caps[stages[i]]=mini(int(caps[stages[i]]),int(caps[stages[i-1]]))
	for i in range(stages.size()-2,-1,-1):caps[stages[i]]=mini(int(caps[stages[i]]),int(caps[stages[i+1]])+1)
	var levels:Dictionary={}
	var beds:Dictionary={}
	var required:Dictionary={}
	var regions:Dictionary={}
	for p:Vector2i in wet:
		var level:=int(caps[station(p,offset)])
		levels[p]=level
		beds[p]=mini(raw_height(p,seed,cache),level-int(wet[p]))
		for d:Vector2i in DIRECTIONS:
			var q:=p+d
			if not wet.has(q):required[q]=maxi(int(required.get(q,-12)),level)
		for dz in range(-OLD.FLOW_MARGIN,OLD.FLOW_MARGIN+1):
			for dx in range(-OLD.FLOW_MARGIN,OLD.FLOW_MARGIN+1):
				var q:=p+Vector2i(dx,dz)
				regions[q]=maxi(int(regions.get(q,-12)),level)
	# Do not let an upper reach flood above a lower reach's water level.
	for p:Vector2i in levels:regions[p]=levels[p]
	# Recess banks and taper towards unchanged natural ground; no walls added.
	var banks:Dictionary={}
	var queue:Array[Vector2i]=[]
	for q:Vector2i in required:
		var value:=int(required[q])
		if value<raw_height(q,seed,cache):banks[q]=value;queue.append(q)
	var i:=0
	while i<queue.size():
		var p:=queue[i]
		i+=1
		var level:=int(banks[p])
		for d:Vector2i in DIRECTIONS:
			var q:=p+d
			if wet.has(q):continue
			var cap:=maxi(level+1,int(required.get(q,-12)))
			if cap<raw_height(q,seed,cache) and cap<int(banks.get(q,99)):
				banks[q]=cap
				queue.append(q)
	return {"beds":beds,"levels":levels,"banks":banks,"regions":regions,"centerline":centerline,"stages":stages,"caps":caps}
