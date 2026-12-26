extends RefCounted
# Immutable profile 9 (unified-v5). A macroregion owns all its waters and
# a dry margin prevents seam disagreements. Only raw terrain is sampled;
# neither exploration order, edits nor loaded sectors affect a plan.
const LAND=preload("res://biome_transition_prototype.gd")
const SIZE:=160
const EDGE:=24
const CACHE_LIMIT:=64
const REMOVED_LIMIT:=4096
const FLOW_MARGIN:=2
const DIRS:Array[Vector2i]=[Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]
var seed:int
var cache:Dictionary={}
var order:Array[Vector2i]=[]
var generated:=0
func _init(world_seed:int=0)->void:seed=world_seed
static func key_for(p:Vector2i)->Vector2i:
	return Vector2i(floori(float(p.x)/SIZE),floori(float(p.y)/SIZE))
static func roll(key:Vector2i,world_seed:int,salt:int)->int:
	return posmod(hash(Vector3i(key.x*31+salt,key.y*37-salt,world_seed)),2147483647)
func geometry(key:Vector2i)->Dictionary:
	if cache.has(key):return cache[key]
	if order.size()>=CACHE_LIMIT:cache.erase(order.pop_front())
	var plan:=prepare(key,seed)
	cache[key]=plan
	order.append(key)
	generated+=1
	return plan
func bed(p:Vector2i,default_value:int=99)->int:return int(geometry(key_for(p))["beds"].get(p,default_value))
func level(p:Vector2i,default_value:int=-999)->int:return int(geometry(key_for(p))["levels"].get(p,default_value))
func bank(p:Vector2i,default_value:int=99)->int:return int(geometry(key_for(p))["banks"].get(p,default_value))
func region_level(p:Vector2i,default_value:int=-999)->int:return int(geometry(key_for(p))["regions"].get(p,default_value))
func natural_source(p:Vector3i)->bool:return level(Vector2i(p.x,p.z))==p.y

static func raw(p:Vector2i,world_seed:int,heights:Dictionary)->int:
	if not heights.has(p):heights[p]=LAND.smooth_height(p.x,p.y,world_seed)
	return int(heights[p])
static func point_ok(p:Vector2i,key:Vector2i,margin:int=EDGE)->bool:
	var local:=p-key*SIZE
	return local.x>=margin and local.y>=margin and local.x<SIZE-margin and local.y<SIZE-margin and p.length_squared()>=36*36 and absi(p.x)<99980 and absi(p.y)<99980

# Search local depressions deterministically around a jittered station. The
# ring score favors a lower center and higher surrounding natural ground.
static func basin(anchor:Vector2i,key:Vector2i,world_seed:int,heights:Dictionary,other:Vector2i=Vector2i(999999,999999))->Vector2i:
	var chosen:=Vector2i(999999,999999)
	var best:=INF
	for dz in range(-20,21,4):
		for dx in range(-20,21,4):
			var p:=anchor+Vector2i(dx,dz)
			if not point_ok(p,key,EDGE+8) or p.distance_squared_to(other)<42*42:continue
			var h:=raw(p,world_seed,heights)
			var ring:=0
			for d:Vector2i in DIRS:ring+=raw(p+d*7,world_seed,heights)
			var score:=float(h)*1.4-float(ring)*.13+float(dx*dx+dz*dz)*.004
			if score<best:best=score;chosen=p
	return chosen

static func lake(area:Dictionary,stations:Dictionary,center:Vector2i,rx:int,rz:int,station:int,key:Vector2i,world_seed:int)->void:
	for z in range(-rz,rz+1):
		for x in range(-rx,rx+1):
			var p:=center+Vector2i(x,z)
			var d:=pow(float(x)/rx,2)+pow(float(z)/rz,2)
			var irregular:=.08*sin(float(x)*.71+float(z)*.39+float(world_seed%47))
			if d<=1.0+irregular and point_ok(p,key,EDGE):
				area[p]=2 if d<=.42 else 1
				stations[p]=station

static func from_axis(a:int,b:int,swap:bool)->Vector2i:return Vector2i(b,a) if swap else Vector2i(a,b)
# A narrow dynamic-programming route favors raw low ground, not the
# straight segment. Every successive station is adjacent to its predecessor.
static func channel(start:Vector2i,finish:Vector2i,world_seed:int,heights:Dictionary,key:Vector2i)->Array[Vector2i]:
	var swap:=absi(finish.y-start.y)>absi(finish.x-start.x)
	var a:=start.y if swap else start.x
	var b:=finish.y if swap else finish.x
	var minor_a:=start.x if swap else start.y
	var minor_b:=finish.x if swap else finish.y
	if a>b:return channel(finish,start,world_seed,heights,key)
	var costs:Dictionary={minor_a:0.0}
	var parents:Dictionary={}
	for i in range(a+1,b+1):
		var nominal:=roundi(lerpf(float(minor_a),float(minor_b),float(i-a)/float(b-a)))
		var next:Dictionary={}
		var row:Dictionary={}
		var lo:=nominal-7 if i!=b else minor_b
		var hi:=nominal+7 if i!=b else minor_b
		for j in range(lo,hi+1):
			var p:=from_axis(i,j,swap)
			if not point_ok(p,key,EDGE+1):continue
			var h:=raw(p,world_seed,heights)
			var best:=INF
			var previous:=j
			for step in [-1,0,1]:
				var prior:int=j+step
				if not costs.has(prior):continue
				var s:=float(costs[prior])+float(h)*.8+absf(float(step))*.11+absf(float(j-nominal))*.045
				if s<best:best=s;previous=prior
			if is_finite(best):next[j]=best;row[j]=previous
		costs=next
		parents[i]=row
	var points:Array[Vector2i]=[]
	if not costs.has(minor_b):return points
	var j:=minor_b
	for i in range(b,a-1,-1):
		points.push_front(from_axis(i,j,swap))
		if i>a:j=int(parents[i][j])
	return points

static func prepare(key:Vector2i,world_seed:int)->Dictionary:
	var result:Dictionary={"beds":{},"levels":{},"banks":{},"regions":{},"lakes":[],"centerline":[]}
	var base:=key*SIZE
	var jitter:=Vector2i(roll(key,world_seed,101)%45-22,roll(key,world_seed,103)%45-22)
	var anchor:=base+Vector2i(SIZE/2,SIZE/2)+jitter
	var biome:=LAND.dominant(anchor.x,anchor.y,world_seed)
	# A dry region may neighbor a wet one. No mandatory lake per region/chunk.
	var chance:int=[73,88,58,18,48][biome]
	if roll(key,world_seed,107)%100>=chance:return result
	var wants_river:bool=roll(key,world_seed,109)%100<[42,52,35,12,26][biome]
	var heights:Dictionary={}
	var direction:=Vector2i.RIGHT if roll(key,world_seed,113)%2==0 else Vector2i.DOWN
	var first:=basin(anchor-direction*22 if wants_river else anchor,key,world_seed,heights)
	if first.x==999999:return result
	var second:=basin(anchor+direction*27,key,world_seed,heights,first) if wants_river else Vector2i(999999,999999)
	var points:Array[Vector2i]=[]
	if second.x!=999999:points=channel(first,second,world_seed,heights,key)
	if points.is_empty():second=Vector2i(999999,999999)
	if not points.is_empty() and points[0]!=first:
		var swap_point:=first
		first=second
		second=swap_point
	var wet:Dictionary={}
	var stations:Dictionary={}
	var end_station:=maxi(2,points.size()-1)
	lake(wet,stations,first,5+roll(key,world_seed,127)%5,5+roll(key,world_seed,131)%4,0,key,world_seed)
	result["lakes"].append(first)
	if second.x!=999999:
		lake(wet,stations,second,5+roll(key,world_seed,137)%5,4+roll(key,world_seed,139)%4,end_station,key,world_seed)
		result["lakes"].append(second)
		result["centerline"]=points
		for i in range(points.size()):
			var center:Vector2i=points[i]
			for d:Vector2i in [Vector2i.ZERO,Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var p:=center+d
				if not point_ok(p,key,EDGE):continue
				wet[p]=maxi(int(wet.get(p,0)),2 if d==Vector2i.ZERO else 1)
				if not stations.has(p):stations[p]=clampi(i,0,end_station)
	if wet.is_empty():return result
	# Every level is capped by original height and natural dry neighbors.
	# All lake columns share a level. Connecting reaches fall at most one.
	var caps:Dictionary={}
	for p:Vector2i in wet:
		var st:=int(stations[p])
		var cap:=raw(p,world_seed,heights)
		for d:Vector2i in DIRS:
			if not wet.has(p+d):cap=mini(cap,raw(p+d,world_seed,heights))
		caps[st]=mini(int(caps.get(st,99)),cap)
	var stages:Array=caps.keys()
	stages.sort()
	if int(caps[stages[0]])<int(caps[stages.back()]):stages.reverse()
	for i in range(1,stages.size()):caps[stages[i]]=mini(int(caps[stages[i]]),int(caps[stages[i-1]]))
	for i in range(stages.size()-2,-1,-1):caps[stages[i]]=mini(int(caps[stages[i]]),int(caps[stages[i+1]])+1)
	# Neighbors may reference non-consecutive stages where the route enters
	# a lake; relax the wet graph to keep the same one-block maximum.
	var lowered:=true
	while lowered:
		lowered=false
		for p:Vector2i in wet:
			for d:Vector2i in DIRS:
				if not wet.has(p+d):continue
				var a:=int(stations[p])
				var b:=int(stations[p+d])
				if int(caps[a])>int(caps[b])+1:
					caps[a]=int(caps[b])+1
					lowered=true
	var levels:Dictionary=result["levels"]
	var beds:Dictionary=result["beds"]
	var regions:Dictionary=result["regions"]
	var required:Dictionary={}
	for p:Vector2i in wet:
		var level_value:=int(caps[int(stations[p])])
		levels[p]=level_value
		beds[p]=mini(raw(p,world_seed,heights),level_value-int(wet[p]))
		for d:Vector2i in DIRS:
			var q:=p+d
			if not wet.has(q):required[q]=maxi(int(required.get(q,-12)),level_value)
		for dz in range(-FLOW_MARGIN,FLOW_MARGIN+1):
			for dx in range(-FLOW_MARGIN,FLOW_MARGIN+1):
				var q:=p+Vector2i(dx,dz)
				if key_for(q)==key:regions[q]=maxi(int(regions.get(q,-12)),level_value)
	for p:Vector2i in levels:regions[p]=levels[p]
	# Recess nearby banks and taper back toward the unmodified landscape.
	# Never raise dry land, never extend modifications across region edges.
	var banks:Dictionary=result["banks"]
	var queue:Array[Vector2i]=[]
	for q:Vector2i in required:
		var h:=int(required[q])
		if h<raw(q,world_seed,heights):banks[q]=h;queue.append(q)
	var index:=0
	while index<queue.size():
		var p:=queue[index]
		index+=1
		for d:Vector2i in DIRS:
			var q:=p+d
			if wet.has(q) or key_for(q)!=key or not point_ok(q,key,4):continue
			var cap:=maxi(int(banks[p])+1,int(required.get(q,-12)))
			if cap<raw(q,world_seed,heights) and cap<int(banks.get(q,99)):
				banks[q]=cap
				queue.append(q)
	return result
