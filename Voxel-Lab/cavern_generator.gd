extends RefCounted
# Terrain generation v2. Everything is seeded from absolute spatial cell IDs:
# no repeated modulo template, random state, chunk origin, or player edits.
const MIN_AIR_Y: int=-11
const MAX_AIR_Y: int=-4
const STRIDE: int=32
const GENERATION: int=2
const DIRECTIONS:= [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]

static func tile_at(x: int,z: int) -> Vector2i:
	return Vector2i(floori(float(x)/float(STRIDE)),floori(float(z)/float(STRIDE)))

static func noise01(cell: Vector2i,salt: Vector2i,seed:int=0) -> float:
	var value:=hash(cell+salt) if seed==0 else hash(Vector3i(cell.x+salt.x,cell.y+salt.y,seed))
	return float(posmod(value,100003))/100002.0

static func forbidden(tile: Vector2i) -> bool:
	# Four cells straddle the untouched legacy spawn square [-32,32).
	return tile.x in [-1,0] and tile.y in [-1,0]

static func core_distance(tile: Vector2i) -> Vector2i:
	return Vector2i(maxi(0,maxi(-1-tile.x,tile.x)),maxi(0,maxi(-1-tile.y,tile.y)))

static func is_ring(tile: Vector2i) -> bool:
	var d:=core_distance(tile)
	return maxi(d.x,d.y)==1

static func parent_of(tile: Vector2i,seed:int=0) -> Vector2i:
	# Every outer cell has an edge toward the safe outer ring. The Manhattan
	# distance to the protected four cells decreases at every parent step, so
	# no isolated maze component can be generated.
	if forbidden(tile) or is_ring(tile): return tile
	var d:=core_distance(tile)
	var toward_x:=Vector2i(1 if tile.x<-1 else -1,0)
	var toward_z:=Vector2i(0,1 if tile.y<-1 else -1)
	if d.x==0: return tile+toward_z
	if d.y==0: return tile+toward_x
	return tile+(toward_x if noise01(tile,Vector2i(1147,-631),seed)<.5 else toward_z)

static func edge_enabled(a: Vector2i,b: Vector2i,seed:int=0) -> bool:
	var delta:=b-a
	if absi(delta.x)+absi(delta.y)!=1 or forbidden(a) or forbidden(b): return false
	# Connect the safe ring around spawn, then the radial branching tree.
	if is_ring(a) and is_ring(b): return true
	if parent_of(a,seed)==b or parent_of(b,seed)==a: return true
	# A few optional loops create alternate routes and irregular junctions;
	# most other potential edges remain solid rock.
	var first:=a if delta.x+delta.y>0 else b
	var axis:=0 if delta.x!=0 else 1
	return noise01(first,Vector2i(8761+axis*91,-2913-axis*103),seed)<.07

static func node_center(tile: Vector2i,seed:int=0) -> Vector2:
	# The node of each spatial cell is uniquely displaced by up to six blocks.
	# Neighbor spacing varies from 20 to 44, never a regular 32-block labyrinth.
	var jitter:=Vector2(roundf(12.0*noise01(tile,Vector2i(3173,-1821),seed)-6.0),roundf(12.0*noise01(tile,Vector2i(-7087,3389),seed)-6.0))
	return Vector2(tile*STRIDE+Vector2i(STRIDE/2,STRIDE/2))+jitter

static func edge_descriptor(a: Vector2i,b: Vector2i,seed:int=0) -> Dictionary:
	var d:=b-a
	var first:=a if d.x+d.y>0 else b
	var second:=b if d.x+d.y>0 else a
	var axis:=0 if d.x!=0 else 1
	var phase:=TAU*noise01(first,Vector2i(377+axis*109,9937-axis*281),seed)
	var bend: float=5.15+.50*noise01(first,Vector2i(2179+axis*31,-8831),seed)
	if noise01(first,Vector2i(-9359+axis*173,1267),seed)<.5: bend=-bend
	return {"a":node_center(first,seed),"b":node_center(second,seed),"axis":axis,"phase":phase,"bend":bend}

static func describe_tile(tile: Vector2i,seed:int=0) -> Dictionary:
	if forbidden(tile): return {"edges":[],"degree":0}
	var edges: Array[Dictionary]=[]
	for d: Vector2i in DIRECTIONS:
		var neighbor:=tile+d
		if edge_enabled(tile,neighbor,seed): edges.append(edge_descriptor(tile,neighbor,seed))
	var degree:=edges.size()
	var phase:=TAU*noise01(tile,Vector2i(-1837,18733),seed)
	# A leaf node is a compact blind pocket. Some bends have small alcoves;
	# multiple incoming paths can open slightly bigger, still bounded chambers.
	var base_radius:=3.1 if degree==1 else (3.65 if degree==2 else 4.65)
	var rx:=base_radius+noise01(tile,Vector2i(17431,331),seed)*2.0
	var rz:=base_radius+noise01(tile,Vector2i(821,-21413),seed)*1.9
	return {"center":node_center(tile,seed),"edges":edges,"degree":degree,"phase":phase,"rx":rx,"rz":rz}

static func span_bits(bottom: int,ceiling: int,max_ceiling: int) -> int:
	var high:=mini(ceiling,max_ceiling)
	var low:=maxi(MIN_AIR_Y,mini(bottom,high-1))
	if high<low: return 0
	return ((1<<(high-low+1))-1)<<(low-MIN_AIR_Y)

static func floor_at(x: int,z: int,seed:int=0) -> int:
	# Shared smooth floor field across intersecting features. No >1-block cliff
	# at junctions, with irregular one-step terraces visible inside the cave.
	if seed!=0:
		x+=posmod(seed,257)
		z+=posmod(seed>>8,257)
	return -10+roundi(.70*sin(float(x)*.107+float(z)*.053)+.30*cos(float(x)*.074-float(z)*.19))

static func edge_mask(x: int,z: int,roof_limit: int,floor_y: int,edge: Dictionary) -> int:
	var a: Vector2=edge["a"]
	var b: Vector2=edge["b"]
	var axis:=int(edge["axis"])
	var along:=float(x if axis==0 else z)
	var across:=float(z if axis==0 else x)
	var lo:=a.x if axis==0 else a.y
	var hi:=b.x if axis==0 else b.y
	# Capped link between its actual endpoints, not an infinite strip.
	if along<lo or along>hi: return 0
	var t:=clampf((along-lo)/(hi-lo),0.0,1.0)
	var across_a:=a.y if axis==0 else a.x
	var across_b:=b.y if axis==0 else b.x
	var phase:=float(edge["phase"])
	# Opposite-direction bends conceal the next room instead of allowing
	# a wide straight sightline across several links. Endpoint jitter and phase
	# keep curves asymmetric rather than a repeated manufactured corridor.
	var center:=lerpf(across_a,across_b,t)+float(edge["bend"])*sin(TAU*t)+.31*sin(PI*t)*cos(phase)
	var distance:=absf(across-center)
	if distance>4.1: return 0
	var radius:=2.65+.63*sin(TAU*1.35*t+phase)+.41*cos(TAU*2.40*t-phase*.67)
	var rough:=.22*sin(along*.44+across*.61+phase)
	if distance>maxf(1.65,radius+rough): return 0
	var side:=clampf(distance/maxf(radius,1.0),0.0,1.0)
	var headroom:=clampi(roundi(4.3-2.1*side+1.05*sin(TAU*1.1*t+phase+across*.17)+.45*cos(along*.34-across*.49)),2,6)
	return span_bits(floor_y,floor_y+headroom-1,roof_limit)

static func chamber_mask(x: int,z: int,roof_limit: int,floor_y: int,tile: Dictionary) -> int:
	var center: Vector2=tile["center"]
	var rx:=float(tile["rx"])
	var rz:=float(tile["rz"])
	var offset:=Vector2(float(x),float(z))-center
	if absf(offset.x)>rx*1.14 or absf(offset.y)>rz*1.14: return 0
	var phase:=float(tile["phase"])
	var ellipse:=Vector2(offset.x/rx,offset.y/rz).length_squared()
	var rough:=.13*sin(float(x)*.39+float(z)*.31+phase)+.10*cos(float(x)*.53-float(z)*.49-phase)
	if ellipse>1.0+rough: return 0
	var edge:=sqrt(clampf(ellipse,0.0,1.0))
	var height:=4.5 if int(tile["degree"])==1 else 5.5
	var headroom:=clampi(roundi(height-2.5*edge+.8*sin(float(x)*.17+float(z)*.23+phase)),2,6)
	return span_bits(floor_y,floor_y+headroom-1,roof_limit)

static func column_mask_for_tile(x: int,z: int,top: int,tile: Dictionary,seed:int=0) -> int:
	if absi(x)<32 and absi(z)<32: return 0
	var roof_limit:=mini(MAX_AIR_Y,top-4)
	if roof_limit<MIN_AIR_Y+1 or int(tile["degree"])==0: return 0
	var floor_y:=floor_at(x,z,seed)
	var result:=chamber_mask(x,z,roof_limit,floor_y,tile)
	for edge: Dictionary in tile["edges"]: result|=edge_mask(x,z,roof_limit,floor_y,edge)
	return result

static func column_mask(x: int,z: int,top: int,seed:int=0) -> int:
	return column_mask_for_tile(x,z,top,describe_tile(tile_at(x,z),seed),seed)

static func contains(mask: int,y: int) -> bool:
	if y<MIN_AIR_Y or y>MAX_AIR_Y: return false
	return (mask&(1<<(y-MIN_AIR_Y)))!=0

static func keep_ore(seam: Vector3i,seed:int=0) -> bool:
	# One in five of the old mineral veins becomes ordinary stone. Gate the whole
	# vein, not individual ore blocks, and preserve coal/iron/biome thresholds.
	return posmod(hash(seam+Vector3i(13429,-7919,27631)) if seed==0 else hash(seam+Vector3i(posmod(seed,100003),posmod(seed>>8,100003),posmod(seed>>16,100003))),5)!=0
